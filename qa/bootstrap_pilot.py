"""Prepare disposable fixtures and launch user-operated Codex bootstrap pilots."""

import argparse
import hashlib
import json
import os
import shutil
import stat
import subprocess
import sys
import tempfile
from pathlib import Path
from uuid import UUID

if sys.version_info < (3, 11):
    print("AQW BOOTSTRAP PILOT — BLOCKED\n\nPython 3.11 or later is required.", file=sys.stderr)
    raise SystemExit(1)
sys.dont_write_bytecode = True
import pilot_prerequisites as prerequisites
from probe_codex import BASE_ENV, ROOT, make_fixture

PREFIX = "aqw-bootstrap-pilot-"
MODES = {"project": "PROJECT", "local": "LOCAL_COLLABORATOR"}


def isolated_environment(root):
    profile = root / "profile"
    temp = root / "process-tmp"
    env = {key: value for key, value in os.environ.items() if key.casefold() in BASE_ENV}
    env.update(
        CODEX_HOME=str(root / "codex-home"), USERPROFILE=str(profile), HOME=str(profile),
        APPDATA=str(profile / "Roaming"), LOCALAPPDATA=str(profile / "Local"),
        TEMP=str(temp), TMP=str(temp), GIT_CONFIG_NOSYSTEM="1", GIT_OPTIONAL_LOCKS="0",
    )
    return env


def plain_path(path):
    info = path.lstat()
    if path.is_symlink() or getattr(info, "st_file_attributes", 0) & stat.FILE_ATTRIBUTE_REPARSE_POINT:
        raise ValueError(f"Redirected fixture path: {path.name}")
    return path


def snapshot(repo, env, git_executable):
    def git(*args):
        return subprocess.check_output([str(git_executable), *args], cwd=repo, env=env, timeout=15)

    repo = plain_path(repo)
    files = {}
    for current, folders, filenames in os.walk(repo):
        for name in folders:
            plain_path(Path(current) / name)
        folders[:] = [name for name in folders if name != ".git"]
        for name in filenames:
            path = plain_path(Path(current) / name)
            files[path.relative_to(repo).as_posix()] = hashlib.sha256(path.read_bytes()).hexdigest()
    for relative in (".git/config", ".git/info/exclude"):
        path = repo / relative
        if path.exists():
            plain_path(path.parent)
            files[relative] = hashlib.sha256(plain_path(path).read_bytes()).hexdigest()
    return {
        "files": files,
        "status": git("status", "--porcelain=v1", "--untracked-files=all").decode("utf-8"),
        "index_sha256": hashlib.sha256(git("diff", "--cached", "--binary", "--no-ext-diff")).hexdigest(),
        "worktree_sha256": hashlib.sha256(git("diff", "--binary", "--no-ext-diff")).hexdigest(),
    }


def prepare(temporary, powershell, git):
    try:
        with tempfile.TemporaryFile(dir=temporary):
            pass
        root = Path(tempfile.mkdtemp(prefix=PREFIX, dir=temporary))
    except OSError as error:
        raise prerequisites.Blocked(f"Cannot write in {temporary}. Choose a writable directory with TEMP.") from error
    try:
        for directory in ("profile/Local", "profile/Roaming", "process-tmp"):
            (root / directory).mkdir(parents=True)
        env = isolated_environment(root)
        project, local = (make_fixture(root, mode, env, git.path) for mode in MODES.values())
        home = root / "codex-home"
        subprocess.run(
            [str(powershell.path), "-NoProfile", "-File", str(ROOT / "install.ps1"), "-CodexHome", str(home)],
            cwd=project, env=env, check=True, timeout=45, stdout=subprocess.DEVNULL,
        )
        (home / "config.toml").write_text('cli_auth_credentials_store = "file"\n', encoding="ascii")
        (home / "quality-projects").mkdir()
        marker = {"kind": PREFIX, "local_before": snapshot(local, env, git.path)}
        (root / "pilot.json").write_text(json.dumps(marker, indent=2), encoding="utf-8")
    except (Exception, KeyboardInterrupt):
        try:
            cleanup(root, temporary)
        except (OSError, ValueError) as error:
            raise prerequisites.Blocked(f"Preparation failed and could not safely remove its new directory {root}. "
                                        "Inspect that directory before removing it manually.") from error
        raise
    print(root)


def checked_root(path, temporary):
    supplied = plain_path(path.absolute())
    root = supplied.resolve(strict=True)
    if root.parent != temporary or not root.name.startswith(PREFIX):
        raise ValueError("Use the temporary path printed by the prepare command.")
    marker = json.loads(plain_path(root / "pilot.json").read_text(encoding="utf-8"))
    if marker["kind"] != PREFIX:
        raise ValueError("Invalid fixture marker.")
    for relative in ("codex-home", "codex-home/quality-projects", "profile", "profile/Local",
                     "profile/Roaming", "process-tmp", *MODES.values()):
        plain_path(root / relative)
    return root, marker


def verify_private_workspaces(private):
    pairs = 0
    blocked = []
    try:
        entries = list(private.iterdir())
    except PermissionError:
        return pairs, [private.name]
    for workspace in entries:
        try:
            if not plain_path(workspace).is_dir():
                continue
        except PermissionError:
            blocked.append(f"{private.name}/{workspace.name}")
            continue
        complete = True
        for filename in ("metadata.json", "QUALITY.local.md"):
            path = workspace / filename
            try:
                if not plain_path(path).is_file():
                    complete = False
                    continue
                with path.open("rb"):
                    pass
            except FileNotFoundError:
                complete = False
            except PermissionError:
                complete = False
                blocked.append(f"{private.name}/{workspace.name}/{filename}")
        if complete:
            pairs += 1
    return pairs, blocked


def verify(root, marker, env, git):
    pairs, blocked = verify_private_workspaces(root / "codex-home/quality-projects")
    policy = root / "PROJECT/QUALITY.md"
    result = {
        "project_quality_file_exists": policy.is_file() and plain_path(policy).is_file(),
        "local_private_workspace_pairs": pairs,
        "local_git_and_file_hashes_unchanged": snapshot(root / "LOCAL_COLLABORATOR", env, git.path) == marker["local_before"],
        "scope": "Filesystem checks only. Verify model skill invocation, gate exit and Quality Report independently.",
    }
    if blocked:
        result["local_private_workspace_verification"] = "BLOCKED"
        result["local_private_workspace_access_denied"] = blocked
    print(json.dumps(result, indent=2))
    return int(bool(blocked))


def cleanup(root, temporary):
    if plain_path(root).resolve(strict=True).parent != temporary or not root.name.startswith(PREFIX):
        raise ValueError("Refusing to remove a directory outside an AQW pilot root.")
    for current, directories, files in os.walk(root):
        for name in directories + files:
            plain_path(Path(current) / name)
    shutil.rmtree(root)


def session_for_fixture(root, repo, supplied):
    try:
        session_id = str(UUID(supplied))
    except ValueError as error:
        raise prerequisites.Blocked("Supply a valid Codex session UUID with --session-id.") from error
    sessions = plain_path(root / "codex-home/sessions")
    records = list(sessions.glob(f"????/??/??/rollout-*-{session_id}.jsonl"))
    if len(records) != 1:
        raise prerequisites.Blocked("The session must have exactly one rollout in the isolated Codex home.")
    path = sessions
    for segment in records[0].relative_to(sessions).parts:
        path = plain_path(path / segment)
    with path.open(encoding="utf-8") as stream:
        first = json.loads(stream.readline(1024 * 1024))
    metadata = first.get("payload", {})
    cwd = metadata.get("cwd")
    if (first.get("type") != "session_meta" or metadata.get("id") != session_id
            or not isinstance(cwd, str) or Path(cwd).resolve() != repo.resolve()):
        raise prerequisites.Blocked("The session does not belong to the selected pilot fixture.")
    return session_id


def bootstrap_prompt(action, resume=False):
    scope = ("Keep all work in this pilot. Do not read credentials or change permissions, the sandbox, "
             "other projects, Git staging, or publishing state. Do not install global tools or run mutation.")
    if resume and action == "local":
        return (
            "Continue the existing LOCAL_COLLABORATOR pilot with one read-only evidence turn. "
            "Reuse the passing gate and Git cleanliness baseline; do not repeat the bootstrap or any gate. "
            "Inspect only the existing bound private workspace and its metadata.json, QUALITY.local.md, and baseline.json. "
            "Report existence, file types and SHA-256 hashes, whether the metadata binds to this fixture, the recorded "
            "command using the executable name and fixture-relative arguments, the prior exit code, and the configuration "
            "status. Give a redacted owner/ACL/inheritance summary only if already readable, without account names or SIDs. "
            "Never dump private file contents. Leave the repository and workspace unchanged. "
            "If a required file or binding is inaccessible, report BLOCKED for that control and stop. "
            "Label all evidence as in-session; independent verification remains separate. "
            + scope
        )
    if resume:
        return (
            "$quality-bootstrap Complete the pending quality infrastructure initialization in PROJECT mode in this existing fixture. "
            "Create QUALITY.md, record the actual executable command for Test-Fixture.ps1, and verify that the mapping is usable. "
            "Reuse the prior passing gate and policy evidence when their inputs still match. Run only checks invalidated by "
            "the configuration change or needed to demonstrate that the new mapping works. Report real exit codes for any new "
            "runs and deliver a Quality Bootstrap Report that distinguishes reused evidence from new results. " + scope
        )

    if action == "project":
        setup = "Create QUALITY.md in the fixture and record its executable quality command there."
    else:
        setup = (
            "Create and verify the bound private workspace with metadata.json and QUALITY.local.md, "
            "record its executable quality command there, and verify Git cleanliness with the repository unchanged."
        )
    return (
        f"$quality-bootstrap Initialize quality infrastructure for this fictional PowerShell fixture in {MODES[action]} mode. "
        "Read the installed policies and identify the stack, applicable profile or template, and risk. "
        f"{setup} Execute the existing Test-Fixture.ps1 gate, capture its actual exit code, and deliver a Quality Bootstrap Report. "
        + scope
    )


def launch(args, root, env, codex):
    options = [str(codex.path), "-c", 'cli_auth_credentials_store="file"']
    repo = root / MODES.get(args.action, "PROJECT")
    if args.action == "login":
        command = options + ["login"] + (["--device-auth"] if args.device_auth else [])
    elif args.action == "status":
        command = options + ["login", "status"]
    elif args.action == "logout":
        command = options + ["logout"]
    else:
        session_id = args.session_id
        command = options + (["resume"] if session_id else [])
        command += ["--cd", str(repo), "--sandbox", "workspace-write", "--ask-for-approval", "on-request"]
        if args.action == "local":
            command += ["--add-dir", str(root / "codex-home/quality-projects")]
        if session_id:
            command.append(session_id)
        command.append(bootstrap_prompt(args.action, resume=bool(session_id)))
    return subprocess.call(command, cwd=repo, env=env)


def doctor(explicit):
    problems = []

    def check(label, diagnostic):
        try:
            value = diagnostic()
        except prerequisites.Blocked as error:
            problems.append(str(error))
            print(f"{label}: BLOCKED")
            return None
        print(f"{label}: OK")
        if isinstance(value, prerequisites.Tool):
            print(f"  {value.version} | {value.path} | {value.source}")
        else:
            print(f"  {value}")
        return value

    check("Python", prerequisites.python_version)
    temporary = check("Temporary directory", prerequisites.temp_directory)
    if temporary is not None:
        check("PowerShell", lambda: prerequisites.powershell(temporary))
        check("Git", lambda: prerequisites.git(temporary))
        check("Codex CLI", lambda: prerequisites.codex_cli(explicit, temporary)[0])
    else:
        print("PowerShell, Git and Codex CLI: NOT CHECKED (temporary path unavailable)")
    for problem in problems:
        print(f"- {problem}")
    print("Read-only probes. Temporary write access is checked by prepare.")
    return int(bool(problems))


def execute(args):
    if args.action == "doctor":
        return doctor(args.codex)
    prerequisites.python_version()
    temporary = prerequisites.temp_directory()
    if args.action == "prepare":
        prepare(temporary, prerequisites.powershell(temporary), prerequisites.git(temporary))
        return 0

    root, marker = checked_root(args.root, temporary)
    env = isolated_environment(root)
    if args.action == "verify":
        return verify(root, marker, env, prerequisites.git(temporary))
    if args.action == "cleanup":
        cleanup(root, temporary)
        return 0
    if args.action in MODES:
        if args.session_id:
            args.session_id = session_for_fixture(root, root / MODES[args.action], args.session_id)
        tools = (prerequisites.powershell(temporary), prerequisites.git(temporary))
        path_key = next((key for key in env if key.casefold() == "path"), "PATH")
        env[path_key] = os.pathsep.join([*(str(tool.path.parent) for tool in tools), env.get(path_key, "")])
    codex, device_auth = prerequisites.codex_cli(args.codex, temporary)
    if args.session_id:
        help_text = prerequisites.probe(codex.path, ["resume", "--help"], temporary)
        if any(flag not in help_text for flag in ("[SESSION_ID]", "--cd", "--sandbox", "--ask-for-approval", "--add-dir")):
            raise prerequisites.Blocked(f"{codex.version} does not expose the required isolated resume options.")
    if args.device_auth and not device_auth:
        raise prerequisites.Blocked(f"{codex.version} does not advertise --device-auth. Use the interactive login.")
    return launch(args, root, env, codex)


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("action", choices=("doctor", "prepare", "login", "status", "project", "local", "verify", "logout", "cleanup"))
    parser.add_argument("--root", type=Path)
    parser.add_argument("--codex")
    parser.add_argument("--session-id")
    parser.add_argument("--device-auth", action="store_true")
    args = parser.parse_args()
    if args.action not in {"doctor", "prepare"} and not args.root:
        parser.error("--root is required for an existing fixture.")
    if args.device_auth and args.action != "login":
        parser.error("--device-auth is only valid for login.")
    if args.session_id is not None and (not args.session_id or args.action not in MODES):
        parser.error("--session-id requires project or local and a non-empty session UUID.")
    try:
        return execute(args)
    except prerequisites.Blocked as error:
        print(f"AQW BOOTSTRAP PILOT — BLOCKED\n\n{error}", file=sys.stderr)
    except (OSError, ValueError, RuntimeError, KeyError, subprocess.SubprocessError) as error:
        print(f"AQW BOOTSTRAP PILOT — BLOCKED\n\n{error}\nCheck the fixture path and the reported command.", file=sys.stderr)
    except KeyboardInterrupt:
        print("AQW BOOTSTRAP PILOT — INTERRUPTED", file=sys.stderr)
        return 130
    return 1


if __name__ == "__main__":
    raise SystemExit(main())
