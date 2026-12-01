import contextlib
import io
import json
import os
import sys
import tempfile
import unittest
from pathlib import Path
from types import SimpleNamespace
from unittest.mock import Mock, patch

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "qa"))
import bootstrap_pilot as pilot
import pilot_prerequisites as prereq


class BootstrapPilotTests(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory(prefix="aqw launch test ")
        self.addCleanup(temp.cleanup)
        self.parent = Path(temp.name).resolve()
        self.cli = self.parent / "Codex install with spaces" / "codex.exe"
        self.cli.parent.mkdir()
        self.cli.touch()
        self.tool = prereq.Tool(self.parent / "fixture.exe", "7.6.9", "test")

    def args(self, action, **values):
        defaults = {"action": action, "root": self.parent / "existing", "codex": None, "device_auth": False}
        return SimpleNamespace(**(defaults | values))

    def valid_probe(self):
        return patch.object(prereq, "probe", side_effect=[
            "codex-cli 0.171.0-alpha.13.2", "login logout --config --cd --sandbox --ask-for-approval --add-dir",
            "  status  Show login status\n  --device-auth",
        ])

    def test_missing_powershell_blocks_before_creation(self):
        with patch.object(prereq, "temp_directory", return_value=self.parent), \
                patch.object(prereq.shutil, "which", return_value=None), patch.object(pilot, "prepare") as prepare:
            with self.assertRaisesRegex(prereq.Blocked, "PowerShell 7"):
                pilot.execute(self.args("prepare"))
        prepare.assert_not_called()

    def test_missing_git_blocks_before_creation(self):
        with patch.object(prereq, "temp_directory", return_value=self.parent), \
                patch.object(prereq, "powershell", return_value=self.tool), \
                patch.object(prereq.shutil, "which", return_value=None), patch.object(pilot, "prepare") as prepare:
            with self.assertRaisesRegex(prereq.Blocked, "Git is required"):
                pilot.execute(self.args("prepare"))
        prepare.assert_not_called()

    def test_missing_temporary_directory_reports_how_to_fix_it(self):
        with patch.dict(os.environ, {"TEMP": str(self.parent / "missing")}, clear=True):
            with self.assertRaisesRegex(prereq.Blocked, "Set TEMP"):
                prereq.temp_directory()

    def test_temp_write_denied_before_fixture_creation(self):
        with patch.object(pilot.tempfile, "TemporaryFile", side_effect=PermissionError), \
                patch.object(pilot.tempfile, "mkdtemp") as mkdtemp:
            with self.assertRaisesRegex(prereq.Blocked, "Choose a writable directory"):
                pilot.prepare(self.parent, self.tool, self.tool)
        mkdtemp.assert_not_called()

    def test_missing_codex_reports_override_options(self):
        with patch.dict(os.environ, {}, clear=True), patch.object(prereq.shutil, "which", return_value=None), \
                patch.object(prereq, "desktop_native", return_value=[]):
            with self.assertRaisesRegex(prereq.Blocked, "--codex.*AQW_CODEX_CLI"):
                prereq.codex_cli(None, self.parent)

    def test_path_native_choice_is_verified(self):
        with patch.dict(os.environ, {}, clear=True), patch.object(prereq.shutil, "which", return_value=str(self.cli)), \
                self.valid_probe() as probe:
            tool, device = prereq.codex_cli(None, self.parent)
        self.assertEqual(tool.source, "PATH")
        self.assertEqual(tool.path, self.cli)
        self.assertTrue(device)
        self.assertEqual(probe.call_args_list[0].args, (self.cli, ["--version"], self.parent))

    def test_explicit_path_with_spaces_overrides_environment(self):
        with patch.dict(os.environ, {"AQW_CODEX_CLI": "ignored.exe"}), self.valid_probe():
            tool, _ = prereq.codex_cli(str(self.cli), self.parent)
        self.assertEqual((tool.path, tool.source), (self.cli, "--codex"))

    def test_invalid_explicit_paths_fail_without_fallback(self):
        with patch.object(prereq.shutil, "which") as which, patch.object(prereq, "probe") as probe:
            for path in ("codex.exe", str(self.parent / "missing.exe"), str(self.cli.with_suffix(".cmd"))):
                with self.subTest(path=path), self.assertRaisesRegex(prereq.Blocked, "Invalid Codex CLI"):
                    prereq.codex_cli(path, self.parent)
        which.assert_not_called()
        probe.assert_not_called()

    def test_environment_override_precedes_path(self):
        with patch.dict(os.environ, {"AQW_CODEX_CLI": str(self.cli)}), self.valid_probe(), \
                patch.object(prereq.shutil, "which") as which:
            tool, _ = prereq.codex_cli(None, self.parent)
        self.assertEqual((tool.path, tool.source), (self.cli, "AQW_CODEX_CLI"))
        which.assert_not_called()

    def test_gui_candidate_is_rejected(self):
        with patch.object(prereq, "probe", return_value="Codex Desktop"):
            with self.assertRaisesRegex(prereq.Blocked, "did not identify"):
                prereq.codex_cli(str(self.cli), self.parent)

    def test_ambiguous_desktop_candidates_are_rejected(self):
        with patch.dict(os.environ, {}, clear=True), patch.object(prereq.shutil, "which", return_value=None), \
                patch.object(prereq, "desktop_native", return_value=[self.cli, self.cli.with_name("other.exe")]):
            with self.assertRaisesRegex(prereq.Blocked, "Multiple"):
                prereq.codex_cli(None, self.parent)

    def test_npm_shim_is_resolved_without_executing_the_shim(self):
        shim = self.parent / "codex.cmd"
        root = self.parent / "node_modules/@openai/codex/node_modules/@openai/codex-win32-x64"
        binary = root / "vendor/x86_64-pc-windows-msvc/bin/codex.exe"
        binary.parent.mkdir(parents=True)
        binary.touch()
        with patch.dict(os.environ, {}, clear=True), \
                patch.object(prereq.shutil, "which", side_effect=[None, str(shim)]), self.valid_probe() as probe:
            tool, _ = prereq.codex_cli(None, self.parent)
        self.assertEqual((tool.path, tool.source), (binary, "npm native package"))
        self.assertTrue(all(call.args[0] == binary for call in probe.call_args_list))

    def test_probes_use_a_non_directory_home_and_exclude_auth_environment(self):
        fake = SimpleNamespace(returncode=0, stdout="codex-cli 0.171.0")
        with patch.dict(os.environ, {"OPENAI_API_KEY": "fixture-only"}, clear=True), \
                patch.object(prereq.subprocess, "run", return_value=fake) as run:
            prereq.probe(self.cli, ["--version"], self.parent)
        env = run.call_args.kwargs["env"]
        self.assertTrue(Path(env["CODEX_HOME"]).is_file())
        self.assertNotIn("OPENAI_API_KEY", env)
        self.assertEqual(list(self.parent.iterdir()), [self.cli.parent])

    def test_prepare_verify_and_cleanup_do_not_require_codex(self):
        with patch.object(prereq, "temp_directory", return_value=self.parent), \
                patch.object(prereq, "powershell", return_value=self.tool), \
                patch.object(prereq, "git", return_value=self.tool), \
                patch.object(pilot, "checked_root", return_value=(self.parent, {})), \
                patch.object(pilot, "prepare"), patch.object(pilot, "verify", return_value=0), patch.object(pilot, "cleanup"), \
                patch.object(prereq, "codex_cli", side_effect=prereq.Blocked("missing CLI")) as codex:
            for action in ("prepare", "verify", "cleanup"):
                self.assertEqual(pilot.execute(self.args(action)), 0)
        codex.assert_not_called()

    def test_failed_prepare_only_removes_its_new_root(self):
        existing = self.parent / (pilot.PREFIX + "existing")
        existing.mkdir()
        marker = existing / "keep.txt"
        marker.write_text("keep", encoding="utf-8")

        def fail(root, *_):
            (root / "partial.txt").touch()
            raise OSError("fixture preparation failed")

        before = sorted(self.parent.iterdir())
        with patch.object(pilot, "make_fixture", side_effect=fail):
            with self.assertRaisesRegex(OSError, "fixture preparation failed"):
                pilot.prepare(self.parent, self.tool, self.tool)
        self.assertEqual(sorted(self.parent.iterdir()), before)
        self.assertEqual(marker.read_text(encoding="utf-8"), "keep")

    def test_error_has_nonzero_exit_and_no_stdout_or_traceback(self):
        stdout, stderr = io.StringIO(), io.StringIO()
        with patch.object(sys, "argv", ["bootstrap_pilot.py", "prepare"]), \
                patch.object(pilot, "execute", side_effect=prereq.Blocked("PowerShell 7 required.")), \
                contextlib.redirect_stdout(stdout), contextlib.redirect_stderr(stderr):
            self.assertEqual(pilot.main(), 1)
        self.assertEqual(stdout.getvalue(), "")
        self.assertIn("BLOCKED", stderr.getvalue())
        self.assertIn("PowerShell 7", stderr.getvalue())
        self.assertNotIn("Traceback", stderr.getvalue())

    def test_login_arguments_stay_in_isolated_environment_without_running_login(self):
        env = {"CODEX_HOME": str(self.parent / "temporary home")}
        run = Mock(return_value=0)
        with patch.object(pilot.subprocess, "call", run):
            result = pilot.launch(self.args("login", device_auth=True), self.parent, env,
                                  prereq.Tool(self.cli, "0.171.0", "--codex"))
        self.assertEqual(result, 0)
        self.assertEqual(run.call_args.args[0], [
            str(self.cli), "-c", 'cli_auth_credentials_store="file"', "login", "--device-auth",
        ])
        self.assertIs(run.call_args.kwargs["env"], env)


class WorkspaceVerificationTests(unittest.TestCase):
    def test_access_denied_keeps_git_result_and_fails_verification(self):
        stdout = io.StringIO()
        blocked = ["quality-projects/local_example/metadata.json"]
        with patch.object(pilot, "verify_private_workspaces", return_value=(0, blocked)), \
                patch.object(Path, "is_file", return_value=False), \
                patch.object(pilot, "snapshot", return_value={"status": "unchanged"}), \
                contextlib.redirect_stdout(stdout):
            status = pilot.verify(Path("synthetic-pilot"), {"local_before": {"status": "unchanged"}},
                                  {}, SimpleNamespace(path="git.exe"))
        result = json.loads(stdout.getvalue())
        self.assertEqual(status, 1)
        self.assertTrue(result["local_git_and_file_hashes_unchanged"])
        self.assertFalse(result["project_quality_file_exists"])
        self.assertEqual(result["local_private_workspace_pairs"], 0)
        self.assertEqual(result["local_private_workspace_verification"], "BLOCKED")
        self.assertEqual(result["local_private_workspace_access_denied"], blocked)

    def test_both_files_checked_even_when_one_stat_and_one_open_are_denied(self):
        private = Path("quality-projects")
        workspace = private / "local_example"

        def inspect(path):
            if path.name == "metadata.json":
                raise PermissionError("stat denied")
            return path

        with patch.object(Path, "iterdir", return_value=iter([workspace])), \
                patch.object(Path, "is_dir", return_value=True), \
                patch.object(Path, "is_file", return_value=True), \
                patch.object(Path, "open", side_effect=PermissionError("read denied")), \
                patch.object(pilot, "plain_path", side_effect=inspect):
            pairs, blocked = pilot.verify_private_workspaces(private)
        self.assertEqual(pairs, 0)
        self.assertEqual(blocked, ["quality-projects/local_example/metadata.json",
                                   "quality-projects/local_example/QUALITY.local.md"])

    def test_missing_record_is_distinct_from_access_denied(self):
        private = Path("quality-projects")
        workspace = private / "local_example"
        with patch.object(Path, "iterdir", return_value=iter([workspace])), \
                patch.object(Path, "is_dir", return_value=True), \
                patch.object(pilot, "plain_path", side_effect=[workspace, FileNotFoundError(), FileNotFoundError()]):
            self.assertEqual(pilot.verify_private_workspaces(private), (0, []))


class PilotContinuationTests(unittest.TestCase):
    session_id = "12345678-1234-4234-8234-123456789abc"

    def test_new_project_prompt_requests_initialization_and_report(self):
        prompt = pilot.bootstrap_prompt("project")
        for part in ("Initialize quality infrastructure", "PROJECT mode", "Create QUALITY.md",
                     "executable quality command", "Execute the existing Test-Fixture.ps1",
                     "actual exit code", "Quality Bootstrap Report"):
            self.assertIn(part, prompt)

    def test_new_local_prompt_requests_private_initialization_and_cleanliness(self):
        prompt = pilot.bootstrap_prompt("local")
        for part in ("Initialize quality infrastructure", "LOCAL_COLLABORATOR mode", "bound private workspace",
                     "metadata.json", "QUALITY.local.md", "executable quality command", "verify Git cleanliness",
                     "Execute the existing Test-Fixture.ps1", "actual exit code", "Quality Bootstrap Report"):
            self.assertIn(part, prompt)

    def test_project_resume_keeps_isolated_home_fixture_and_sandbox(self):
        root = Path("synthetic-pilot")
        env = pilot.isolated_environment(root)
        args = SimpleNamespace(action="project", session_id=self.session_id)
        with patch.object(pilot.subprocess, "call", return_value=0) as run:
            pilot.launch(args, root, env, SimpleNamespace(path=Path("codex.exe")))
        command = run.call_args.args[0]
        self.assertEqual(command[:4], ["codex.exe", "-c", 'cli_auth_credentials_store="file"', "resume"])
        self.assertEqual(command[4:11], ["--cd", str(root / "PROJECT"), "--sandbox", "workspace-write",
                                        "--ask-for-approval", "on-request", self.session_id])
        self.assertIs(run.call_args.kwargs["env"], env)
        self.assertEqual(env["CODEX_HOME"], str(root / "codex-home"))
        self.assertEqual(run.call_args.kwargs["cwd"], root / "PROJECT")
        for part in ("Complete the pending quality infrastructure", "Create QUALITY.md", "Test-Fixture.ps1",
                     "verify that the mapping is usable", "Reuse the prior passing gate", "Quality Bootstrap Report"):
            self.assertIn(part, command[-1])

    def test_local_resume_keeps_original_paths_and_only_requests_evidence(self):
        root = Path("synthetic-pilot")
        env = pilot.isolated_environment(root)
        args = SimpleNamespace(action="local", session_id=self.session_id)
        with patch.object(pilot.subprocess, "call", return_value=0) as run:
            pilot.launch(args, root, env, SimpleNamespace(path=Path("codex.exe")))
        command = run.call_args.args[0]
        self.assertEqual(command[3:-1], [
            "resume", "--cd", str(root / "LOCAL_COLLABORATOR"), "--sandbox", "workspace-write",
            "--ask-for-approval", "on-request", "--add-dir", str(root / "codex-home/quality-projects"),
            self.session_id,
        ])
        self.assertIs(run.call_args.kwargs["env"], env)
        for part in ("read-only evidence turn", "do not repeat the bootstrap or any gate", "SHA-256 hashes",
                     "binds to this fixture", "already readable", "report BLOCKED", "independent verification"):
            self.assertIn(part, command[-1])

    def test_resume_requires_a_unique_rollout_in_the_selected_fixture(self):
        root = Path("synthetic-pilot").absolute()
        rollout = root / "codex-home/sessions/2026/11/30" / f"rollout-example-{self.session_id}.jsonl"
        project, local = root / "PROJECT", root / "LOCAL_COLLABORATOR"
        metadata = {"type": "session_meta", "payload": {"id": self.session_id, "cwd": str(project)}}
        with patch.object(pilot, "plain_path", side_effect=lambda path: path), \
                patch.object(Path, "glob", return_value=[rollout]), \
                patch.object(Path, "open", side_effect=lambda **_: io.StringIO(json.dumps(metadata))):
            self.assertEqual(pilot.session_for_fixture(root, project, self.session_id), self.session_id)
            with self.assertRaisesRegex(prereq.Blocked, "does not belong"):
                pilot.session_for_fixture(root, local, self.session_id)
        with patch.object(pilot, "plain_path", side_effect=lambda path: path), \
                patch.object(Path, "glob", return_value=[]):
            with self.assertRaisesRegex(prereq.Blocked, "exactly one rollout"):
                pilot.session_for_fixture(root, project, self.session_id)
            with self.assertRaisesRegex(prereq.Blocked, "valid Codex session UUID"):
                pilot.session_for_fixture(root, project, "--last")


if __name__ == "__main__":
    unittest.main()
