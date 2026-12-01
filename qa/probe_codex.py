"""Probe real, offline Codex discovery in a clean Windows fixture."""

import argparse
import json
import os
import queue
import shutil
import subprocess
import tempfile
import threading
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
BASE_ENV = {
    "path", "pathext", "systemroot", "systemdrive", "windir", "programfiles",
    "programfiles(x86)", "programdata", "comspec", "os", "processor_architecture",
}


def run(command, cwd, env):
    return subprocess.run(command, cwd=cwd, env=env, timeout=20, capture_output=True,
                          text=True, encoding="utf-8", errors="replace", check=False)


def discover(codex, repos, env):
    messages = queue.Queue()
    with subprocess.Popen(
        [codex, "app-server"], cwd=repos[0], env=env,
        stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL,
        text=True, encoding="utf-8", errors="replace",
    ) as process:
        def read():
            for line in process.stdout:
                messages.put(line)
            messages.put(None)

        def send(message):
            process.stdin.write(json.dumps(message) + "\n")
            process.stdin.flush()

        def reply(identifier):
            for _ in range(40):
                line = messages.get(timeout=10)
                if line is None:
                    break
                reply_message = json.loads(line)
                if reply_message.get("id") == identifier:
                    return reply_message["result"]
            raise RuntimeError(f"Missing app-server response {identifier}")

        threading.Thread(target=read, daemon=True).start()
        try:
            send({"id": 0, "method": "initialize", "params": {
                "clientInfo": {"name": "aqw_fixture", "version": "0.1.0"},
            }})
            reply(0)
            send({"method": "initialized", "params": {}})
            send({"id": 1, "method": "skills/list", "params": {
                "cwds": [str(repo) for repo in repos], "forceReload": True,
            }})
            return reply(1)["data"]
        finally:
            process.stdin.close()
            try:
                process.wait(timeout=3)
            except subprocess.TimeoutExpired:
                process.kill()
                process.wait(timeout=3)


def make_fixture(base, mode, env, git_executable="git"):
    repo = base / mode
    repo.mkdir()
    (repo / "README.md").write_text(f"# Fictional {mode} fixture\n", encoding="utf-8")
    (repo / "Test-Fixture.ps1").write_text(
        "if ((2 + 3) -ne 5) { exit 1 }\nWrite-Output 'fixture arithmetic passed'\n", encoding="ascii")
    if run([str(git_executable), "init", "-q"], repo, env).returncode:
        raise RuntimeError("Could not initialize the fixture")
    return repo


def probe(codex, base):
    home, profile, tmp = (base / name for name in ("codex-home", "profile", "process-tmp"))
    for folder in (profile / "Roaming", profile / "Local", tmp):
        folder.mkdir(parents=True)
    env = {key: value for key, value in os.environ.items() if key.casefold() in BASE_ENV}
    env.update(
        CODEX_HOME=str(home), USERPROFILE=str(profile), HOME=str(profile),
        APPDATA=str(profile / "Roaming"), LOCALAPPDATA=str(profile / "Local"),
        TEMP=str(tmp), TMP=str(tmp), GIT_CONFIG_NOSYSTEM="1",
    )
    repos = [make_fixture(base, mode, env) for mode in ("PROJECT", "LOCAL_COLLABORATOR")]
    before = run(["git", "status", "--porcelain=v1", "--untracked-files=all"], repos[1], env)
    install = run(["pwsh", "-NoProfile", "-File", str(ROOT / "install.ps1"), "-CodexHome", str(home)], repos[0], env)
    if install.returncode:
        raise RuntimeError("AQW setup in the temporary home failed")
    manifest = json.loads((ROOT / "install-manifest.json").read_text(encoding="utf-8"))
    report = {
        "isolated_install": "PASS",
        "context_mode_config_present": (home / "config.toml").exists(),
        "installed_policy_references": all((home / e["destination"]).is_file() for e in manifest["files"]),
        "codex_cli": run([codex, "--version"], repos[0], env).stdout.strip(),
    }
    try:
        discovered = discover(codex, repos, env)
        expected = home / "skills/quality-bootstrap/SKILL.md"
        report["real_codex_skill_discovery"] = {
            Path(entry["cwd"]).name: any(
                item["name"] == "quality-bootstrap" and item.get("enabled")
                and Path(item["path"]).resolve() == expected.resolve()
                for item in entry.get("skills", []) if "path" in item
            )
            for entry in discovered
        }
    except (RuntimeError, OSError, KeyError, ValueError, queue.Empty) as error:
        report["real_codex_skill_discovery"] = f"UNVERIFIED ({type(error).__name__})"
    prompt = run([codex, "debug", "prompt-input", "$quality-bootstrap Inspect the fictional fixture."], repos[0], env)
    report["real_codex_global_instructions"] = prompt.returncode == 0 and "BEGIN AQW MANAGED INSTRUCTIONS" in prompt.stdout
    report["real_codex_skill_in_prompt_inventory"] = prompt.returncode == 0 and "skills" in prompt.stdout and "quality-bootstrap/SKILL.md" in prompt.stdout.replace("\\\\", "/")
    login = run([codex, "login", "status"], repos[0], env)
    report["real_codex_model_invocation"] = (
        "BLOCKED: no authentication in isolated home"
        if login.returncode and "Not logged in" in login.stdout + login.stderr
        else "NOT RUN: this probe sends no model requests"
    )
    report["project_bootstrap"] = "NOT RUN"
    report["local_collaborator_bootstrap"] = "NOT RUN"
    report["direct_fixture_gate"] = {
        repo.name: run(["pwsh", "-NoProfile", "-File", str(repo / "Test-Fixture.ps1")], repo, env).returncode
        for repo in repos
    }
    after = run(["git", "status", "--porcelain=v1", "--untracked-files=all"], repos[1], env)
    report["local_fixture_git_status_unchanged"] = before.returncode == after.returncode == 0 and before.stdout == after.stdout
    return report


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--codex", default=shutil.which("codex.exe") or shutil.which("codex.cmd"))
    args = parser.parse_args()
    if not args.codex or os.name != "nt":
        raise SystemExit("This offline probe requires the Windows Codex CLI.")
    with tempfile.TemporaryDirectory(prefix="aqw-codex-probe-") as temp:
        print(json.dumps(probe(args.codex, Path(temp)), indent=2))


if __name__ == "__main__":
    main()
