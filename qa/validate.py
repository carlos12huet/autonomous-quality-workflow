"""Validate AQW's distribution contract and source documentation."""

import hashlib
import json
import re
import stat
import subprocess
from pathlib import Path
from urllib.parse import unquote, urlsplit

import yaml

ROOT = Path(__file__).resolve().parents[1]
PROFILES = {"dotnet", "java-spring", "php-laravel", "python-fastapi", "react-vite", "typescript-next", "_template"}
EXPECTED = {
    "quality/README.md", "quality/templates/QUALITY.md", "AGENTS.md",
    "skills/quality-bootstrap/SKILL.md", "skills/quality-bootstrap/agents/openai.yaml",
    *(f"quality/profiles/{n}.md" for n in PROFILES),
    *(f"quality/policies/{n}.md" for n in ("base-quality-policy", "execution-policy", "risk-levels")),
    *(f"skills/quality-bootstrap/references/{n}.md" for n in (
        "execution-infrastructure", "local-collaborator", "project-mode", "project-to-local")),
}


def require(condition, message):
    if not condition:
        raise ValueError(message)


def unique_object(pairs):
    result = {}
    names = set()
    for name, value in pairs:
        require(name.casefold() not in names, f"Duplicate mapping key: {name}")
        result[name] = value
        names.add(name.casefold())
    return result


class StrictYaml(yaml.BaseLoader):
    def construct_mapping(self, node, deep=False):
        return unique_object(self.construct_pairs(node, deep=deep))


def parse_yaml(text):
    return yaml.load(text, Loader=StrictYaml)


def package_path(relative):
    segments = relative.split("/")
    require(re.fullmatch(r"[\w.-]+(?:/[\w.-]+)*", relative, re.ASCII)
            and not any(part.endswith(".") for part in segments), f"Invalid package path: {relative}")
    candidate = ROOT
    for part in segments:
        candidate /= part
        info = candidate.lstat()
        require(not candidate.is_symlink()
                and not getattr(info, "st_file_attributes", 0) & stat.FILE_ATTRIBUTE_REPARSE_POINT,
                f"Linked or redirected payload: {relative}")
    require(candidate.is_file(), f"Missing payload file: {relative}")
    return candidate


def git(*args):
    return subprocess.check_output(["git", "-C", str(ROOT), *args], timeout=20)


def repository_files():
    names = git("ls-files", "-z", "--cached", "--others", "--exclude-standard").decode("utf-8").split("\0")
    return sorted({ROOT / name for name in names if name})


def validate_package():
    manifest = json.loads(package_path("install-manifest.json").read_bytes(), object_pairs_hook=unique_object)
    version = package_path("VERSION").read_text(encoding="utf-8").strip()
    require(re.fullmatch(r"(?:0|[1-9]\d*)(?:\.(?:0|[1-9]\d*)){2}", version), "Invalid VERSION")
    require((manifest["project"], manifest["version"], manifest["destination_root"])
            == ("autonomous-quality-workflow", version, "$" + "{CODEX_HOME}"), "Invalid package identity")
    entries = manifest["files"]
    require(len(entries) == len(EXPECTED) and {e["destination"] for e in entries} == EXPECTED,
            "Unexpected distribution contract")
    require(len({e["destination"].casefold() for e in entries}) == len(entries), "Destination collision")
    for entry in entries:
        destination, source = entry["destination"], entry["source"]
        payload = package_path(source)
        if destination == "AGENTS.md":
            require(entry["action"] == "merge-section" and source == "instructions/AGENTS.aqw.md"
                    and entry["section_heading"] == "Autonomous Quality Workflow (AQW)"
                    and entry["legacy_section_heading"] == "Autonomous Quality Workflow (Global)"
                    and payload.read_text(encoding="utf-8").splitlines()[0] == "# " + entry["section_heading"],
                    "Invalid AGENTS merge")
        else:
            require(entry["action"] == "copy" and source == destination, f"Invalid copy: {source}")
        require(hashlib.sha256(payload.read_bytes()).hexdigest() == entry["sha256"], f"Invalid hash: {source}")
        attr = git("check-attr", "text", "--", source).decode().strip()
        require(attr.endswith("text: unset"), f"Git must preserve payload bytes: {source}")
    skill = package_path("skills/quality-bootstrap/SKILL.md").read_text(encoding="utf-8-sig")
    require(skill.startswith("---\n") and skill.count("---\n") >= 2, "Missing skill frontmatter")
    header = parse_yaml(skill.split("---\n", 2)[1])
    require(header["name"] == "quality-bootstrap" and bool(header["description"].strip()), "Invalid skill metadata")
    meta = parse_yaml(package_path("skills/quality-bootstrap/agents/openai.yaml").read_text(encoding="utf-8"))
    require(all(meta["interface"][k].strip() for k in ("display_name", "short_description")), "Invalid agent metadata")
    require({p.stem for p in (ROOT / "quality/profiles").glob("*.md")} == PROFILES, "Unexpected profiles")
    return entries


FENCE = re.compile(r"^[ ]{0,3}(\x60{3,}|~{3,})")
LINK = re.compile(r"!?\[[^\]\n]+\]\(([^)\s]+)\)")


def markdown_lines(text):
    fence = ""
    for line in text.splitlines():
        delimiter = FENCE.match(line)
        if delimiter:
            token = delimiter[1]
            if not fence:
                fence = token
            elif token[0] == fence[0] and len(token) >= len(fence) and not line[delimiter.end():].strip():
                fence = ""
        elif not fence:
            yield line
    require(not fence, "Unclosed Markdown fence")


def heading_ids(lines):
    return {
        re.sub(r"[^\w\- ]", "", heading.lower().strip()).replace(" ", "-")
        for line in lines
        if (heading := re.sub(r"^#{1,6}\s+", "", line)) != line
    }


def validate_markdown(files):
    count = 0
    for source in (f for f in files if f.suffix.lower() == ".md"):
        text = source.read_text(encoding="utf-8-sig")
        require("\0" not in text and not re.search(r"^(?:<<<<<<< |>>>>>>> )", text, re.M),
                f"Malformed Markdown: {source.name}")
        for line in markdown_lines(text):
            for raw in LINK.findall(line):
                ref = urlsplit(raw)
                if ref.scheme or ref.netloc:
                    continue
                target = (source.parent / unquote(ref.path)).resolve() if ref.path else source
                require(target.is_relative_to(ROOT) and target.exists(), f"Broken link in {source.relative_to(ROOT)}: {raw}")
                if ref.fragment:
                    ids = heading_ids(markdown_lines(target.read_text(encoding="utf-8-sig")))
                    require(unquote(ref.fragment) in ids, f"Broken heading reference in {source.relative_to(ROOT)}: {raw}")
                count += 1
    return count


def validate_policy():
    checks = {
        "quality/policies/base-quality-policy.md": (
            "| Required tests | 100% pass |", "| Changed-line coverage | >= 90% |",
            "| Changed-branch coverage | >= 85% |", "| Mutation score (MSI) | >= 80% |",
            "| Covered mutation score (Covered MSI) | >= 90% |", "| Lint errors | 0 |",
            "| New static-analysis errors | 0 |", "| Build | Pass |",
            "| Critical security vulnerabilities | 0 unresolved |", "| High security vulnerabilities | 0 unresolved |",
            "| Architecture violations | 0 new/unapproved |", "| Critical E2E scenarios | 100% pass |",
        ),
        "quality/policies/execution-policy.md": (
            "30 min cumulative", "45 min cumulative", "two corrective retries per gate",
            "MUTATION PILOT", "TARGETED CHANGED CRITICAL LOGIC ONLY", "NO NEW EVIDENCE = STOP ANALYSIS LOOP",
        ),
        "skills/quality-bootstrap/SKILL.md": (
            "PROJECT", "LOCAL_COLLABORATOR", "profiles/_template.md", "react-vite", "Electron",
        ),
        "skills/quality-bootstrap/references/local-collaborator.md": ("Git cleanliness", "QUALITY.local.md", "metadata.json"),
        "skills/quality-bootstrap/references/project-to-local.md": (
            "Prepare and verify private operation first", "Directed cleanup only after verification",
        ),
    }
    for path, strings in checks.items():
        text = package_path(path).read_text(encoding="utf-8")
        for fragment in strings:
            require(fragment in text, f"Missing policy invariant: {path} ({fragment})")
    return sum(map(len, checks.values()))


def validate_codex_home_references(entries):
    paths = [
        entry["source"] for entry in entries
        if entry["source"].endswith(".md")
    ]
    default_descendant = re.compile(r"(?<![\w.-])\.codex\s*[/\\]\s*[\w.<]", re.IGNORECASE)
    for path in paths:
        text = package_path(path).read_text(encoding="utf-8-sig")
        for number, line in enumerate(text.splitlines(), 1):
            require(
                not default_descendant.search(line),
                f"{path}:{number}: reference the effective Codex home for files below .codex",
            )
    instructions = package_path("instructions/AGENTS.aqw.md").read_text(encoding="utf-8-sig")
    require("<Codex home>/quality/README.md" in instructions,
            "Installed instructions must resolve quality/README.md from the effective Codex home")
    return len(paths)


def validate_workflow():
    workflow = parse_yaml((ROOT / ".github/workflows/quality.yml").read_text(encoding="utf-8"))
    require(workflow["permissions"] == {"contents": "read"}, "Unexpected workflow permissions")
    require(set(workflow["on"]) == {"push", "pull_request", "workflow_dispatch"}, "Unexpected CI triggers")
    for job in workflow["jobs"].values():
        require(job["runs-on"].startswith("windows-"), "Unvalidated runner platform")
        require(0 < int(job["timeout-minutes"]) <= 20 and "permissions" not in job, "Unsafe job limits")
        for step in job["steps"]:
            if "uses" in step:
                require(re.fullmatch(r"actions/[\w-]+@[0-9a-f]{40}", step["uses"]), "Unpinned action")


def main():
    entries = validate_package()
    report = {
        "kind": "STATIC VALIDATION",
        "distribution_entries": len(EXPECTED),
        "internal_links": validate_markdown(repository_files()),
        "policy_invariants_checked": validate_policy(),
        "technology_profiles": len(PROFILES) - 1,
        "codex_home_documents_checked": validate_codex_home_references(entries),
    }
    validate_workflow()
    print(json.dumps(report, sort_keys=True))


if __name__ == "__main__":
    main()
