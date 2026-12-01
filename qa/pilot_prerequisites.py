"""Windows prerequisite and native CLI discovery for the isolated AQW pilot."""

import json
import os
import platform
import re
import shutil
import subprocess
from dataclasses import dataclass
from pathlib import Path

from probe_codex import BASE_ENV

CODEX_OVERRIDE = "AQW_CODEX_CLI"


class Blocked(RuntimeError):
    """An actionable prerequisite or environment failure."""


@dataclass(frozen=True)
class Tool:
    path: Path
    version: str
    source: str


def python_version():
    if os.name != "nt":
        raise Blocked("Use Windows for the AQW bootstrap pilot.")
    if tuple(map(int, platform.python_version_tuple()[:2])) < (3, 11):
        raise Blocked("Python 3.11 or later is required. Run the helper with a compatible Python.")
    return platform.python_version()


def temp_directory():
    for key in ("TMPDIR", "TEMP", "TMP"):
        value = os.environ.get(key)
        if not value:
            continue
        path = Path(value)
        if path.is_absolute() and path.is_dir() and os.access(path, os.R_OK | os.W_OK):
            return path.resolve(strict=True)
    raise Blocked("No accessible temporary directory. Set TEMP to a writable absolute directory.")


def probe(path, arguments, temp):
    # An existing regular file cannot have configuration or helper binaries as children.
    # Version/help probes never use the personal or existing pilot Codex home.
    env = {key: value for key, value in os.environ.items() if key.casefold() in BASE_ENV}
    unavailable = str(Path(__file__).resolve(strict=True))
    env.update(CODEX_HOME=unavailable, USERPROFILE=unavailable, HOME=unavailable,
               APPDATA=unavailable, LOCALAPPDATA=unavailable, TEMP=str(temp), TMP=str(temp),
               POWERSHELL_TELEMETRY_OPTOUT="1")
    try:
        result = subprocess.run(
            [str(path), *arguments], cwd=temp, env=env, capture_output=True,
            text=True, encoding="utf-8", errors="replace", timeout=10, check=False,
        )
    except (OSError, subprocess.TimeoutExpired) as error:
        raise Blocked(f"Could not run a read-only probe for {path}. Check the executable and its permissions.") from error
    if result.returncode:
        raise Blocked(f"{path} returned exit {result.returncode} during its read-only probe.")
    return result.stdout.strip()


def path_tool(name, arguments, pattern, temp, missing):
    candidate = shutil.which(name)
    if not candidate:
        raise Blocked(missing)
    path = Path(candidate).absolute()
    version = probe(path, arguments, temp)
    if not re.fullmatch(pattern, version):
        raise Blocked(f"Incompatible executable at {path}. {missing}")
    return Tool(path, version, "PATH")


def powershell(temp):
    return path_tool(
        "pwsh.exe", ["-NoProfile", "-NonInteractive", "-Command", "$PSVersionTable.PSVersion.ToString()"],
        r"7\.\d+\.\d+(?:[-+][\w.+-]+)?", temp,
        "PowerShell 7 (pwsh) is required. Make its executable available in PATH.",
    )


def git(temp):
    return path_tool("git.exe", ["--version"], r"git version \d\S*", temp,
                     "Git is required. Make git.exe available in PATH.")


def npm_native(shim):
    """Look only in the official Windows layouts relative to a PATH npm shim."""
    scope = Path(shim).parent / "node_modules/@openai"
    candidates = []
    for arch, target in (("x64", "x86_64"), ("arm64", "aarch64")):
        suffix = Path("vendor") / f"{target}-pc-windows-msvc"
        name = f"codex-win32-{arch}"
        packages = (scope / name, scope / "codex/node_modules/@openai" / name, scope / "codex")
        for package in packages:
            for directory in ("bin", "codex"):
                binary = package / suffix / directory / "codex.exe"
                if binary.is_file():
                    candidates.append(binary)
    return candidates


def desktop_native(temp):
    system = Path(os.environ.get("SystemRoot", r"C:\Windows"))
    powershell_exe = system / "System32/WindowsPowerShell/v1.0/powershell.exe"
    if not powershell_exe.is_file():
        return []
    command = ("$ProgressPreference='SilentlyContinue'; "
               "@(Get-AppxPackage -Name OpenAI.Codex | Select-Object -ExpandProperty InstallLocation) "
               "| ConvertTo-Json -Compress")
    try:
        output = probe(powershell_exe, ["-NoProfile", "-NonInteractive", "-Command", command], temp)
        directories = json.loads(output) if output else []
    except (Blocked, ValueError):
        return []
    if isinstance(directories, str):
        directories = [directories]
    return [p for directory in directories if Path(directory).is_absolute()
            if (p := Path(directory) / "app/resources/codex.exe").is_file()]


def select_native(explicit, temp):
    override = os.environ.get(CODEX_OVERRIDE)
    if explicit is not None or override is not None:
        return Path(explicit if explicit is not None else override), "--codex" if explicit is not None else CODEX_OVERRIDE
    native = shutil.which("codex.exe")
    if native:
        return Path(native).absolute(), "PATH"
    shim = shutil.which("codex.cmd")
    for source, discover in (
        ("npm native package", lambda: npm_native(shim) if shim else []),
        ("Codex Desktop packaged CLI", lambda: desktop_native(temp)),
    ):
        matches = list(dict.fromkeys(discover()))
        if len(matches) > 1:
            raise Blocked(f"Multiple Codex CLI candidates from {source}. Choose the intended codex.exe with --codex.")
        if matches:
            return matches[0], source
    raise Blocked(f"Codex CLI was not found. Pass --codex with the absolute codex.exe path or set {CODEX_OVERRIDE}.")


def codex_cli(explicit, temp):
    path, source = select_native(explicit, temp)
    if not path.is_absolute() or path.suffix.lower() != ".exe" or not path.is_file():
        raise Blocked(f"Invalid Codex CLI from {source}. Supply the absolute path to the native codex.exe.")
    version = probe(path, ["--version"], temp)
    if not re.fullmatch(r"codex-cli \d+\.\d+\.\d+(?:[-+][\w.+-]+)?", version):
        raise Blocked(f"{path} did not identify itself as Codex CLI. Choose the native CLI, not the Desktop launcher.")
    help_text = probe(path, ["--help"], temp)
    login_help = probe(path, ["login", "--help"], temp)
    if (any(word not in help_text for word in
            ("login", "logout", "--config", "--cd", "--sandbox", "--ask-for-approval", "--add-dir"))
            or not re.search(r"(?m)^\s+status\s+", login_help)):
        raise Blocked(f"{version} at {path} lacks commands required by the AQW pilot.")
    return Tool(path, version.removeprefix("codex-cli "), source), "--device-auth" in login_help
