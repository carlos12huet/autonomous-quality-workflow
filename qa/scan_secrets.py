"""Scan only Git-visible files with the pinned Gitleaks CLI."""

import argparse
import os
import shutil
import subprocess
import tempfile
from pathlib import Path

from validate import ROOT, package_path, repository_files


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--gitleaks", type=Path, required=True)
    parser.add_argument("--report", type=Path, required=True)
    args = parser.parse_args()
    tool, report = args.gitleaks.resolve(strict=True), args.report.resolve()
    version = subprocess.check_output([str(tool), "version"], text=True, timeout=10).strip()
    if version.lstrip("v") != "8.24.3":
        raise SystemExit("Expected Gitleaks 8.24.3")
    report.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(prefix="aqw-secret-scan-") as folder:
        stage = Path(folder)
        for file in repository_files():
            relative = file.relative_to(ROOT)
            source = package_path(relative.as_posix())
            destination = stage / relative
            destination.parent.mkdir(parents=True, exist_ok=True)
            shutil.copyfile(source, destination)
        result = subprocess.run(
            [str(tool), "dir", "--redact=100", "--no-banner", "--report-format", "json",
             "--report-path", str(report), str(stage)],
            cwd=stage, timeout=90, check=False,
            env={k: v for k, v in os.environ.items() if not k.upper().startswith("GITLEAKS_")},
        )
    raise SystemExit(result.returncode)


if __name__ == "__main__":
    main()
