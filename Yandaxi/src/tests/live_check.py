"""Offline tests for live.py. All profiles are fixtures and Popen is mocked."""
import json
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import unittest
from unittest.mock import Mock, patch
import zipfile

import live

sys.path.insert(0, str(live.ROOT / "tools"))
import release

RECEIPT = dict(status="PASS", phase="receipt", payments=1, paidOutside=True,
               seat=0, amount=34, mission=False, trace=["pickup", "board", "drive", "exit", "receipt"])


def files(root):
    return {p.relative_to(root).as_posix(): p.read_bytes() for p in root.rglob("*") if p.is_file()}


class Staging(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.root = Path(temp.name).resolve()
        self.source = self.root / "Test source"
        self.runtime = self.root / "Test copy"
        self.runtime.mkdir()
        for name in (
            "vodka.exe", "SDL3.dll", "xinput1_4.dll", "vise_core.dll", "bindings.ini",
            "plugins/vise-luau.asi", "plugins/other.asi", "profiles/build.json",
            "D3D12/library.dll", "shader-replace/shader.bin", "data/user/save.dat",
            "data/user/save.bak", "data/temp/cache", "data/user/debug.log", "data/.owner",
            "vise.ini", "scripts/other.luau", "scripts/.data/yandaxi.json",
            "scripts/.data/yandaxi_live.json", "scripts/media/yandaxi/order.wav",
        ):
            target = self.source / name
            target.parent.mkdir(parents=True, exist_ok=True)
            target.write_bytes(name.encode())
        game = self.root / "Game/game_scarlett_master.exe"
        game.parent.mkdir()
        game.touch()

    def test_qa_preset_only(self):
        for seed, roll in ((0, None), (None, 1), (False, 1), (3, 0), (3, 101), (3, True), (2147483647, 1)):
            with self.assertRaises(ValueError):
                live.stage(self.source, self.runtime, seed=seed, tip_roll=roll)
        self.assertEqual(files(self.runtime), {})
        live.stage(self.source, self.runtime, seed=130, tip_roll=100)
        staged = files(self.runtime)
        self.assertIn(b'false,require("scenario"),130,100)', staged["scripts/yandaxi_live.luau"])
        self.assertEqual(staged["scripts/lib/scenario.luau"], (live.ROOT / "tests/scenario.luau").read_bytes())

    @patch("live.run")
    def test_removed_option_cannot_start_game(self, run):
        with patch("sys.stderr"):
            self.assertEqual(live.main(["--seed", "130", "--passenger", "regular"]), 2)
        run.assert_not_called()

    @patch("live.run")
    def test_main_reports_errors_without_a_verdict(self, run):
        for error in (OSError("missing file"), ValueError("invalid runtime")):
            run.side_effect = error
            with patch("sys.stderr") as stderr:
                self.assertEqual(live.main([]), 2)
                stderr.write.assert_any_call(f"No verdict: {error}")

    def test_isolated_copy(self):
        before = files(self.source)
        live.stage(self.source, self.runtime)
        staged = files(self.runtime)
        self.assertEqual({name for name in staged if name.startswith(("plugins/", "data/", "scripts/"))}, {
            "plugins/vise-luau.asi", "data/user/save.dat", "scripts/yandaxi_live.luau",
            "scripts/lib/yandaxi_game.luau", "scripts/lib/yandaxi_ride.luau", "scripts/lib/yandaxi_quality.luau",
            "scripts/lib/live_scenario.luau",
            *(f"scripts/lib/yandaxi_{part}.luau" for part in live.GAME_PARTS),
        })
        self.assertIn(b"enable_overlay = false", staged["vise.ini"])
        self.assertIn(b',false)', staged["scripts/yandaxi_live.luau"])
        self.assertEqual(staged["scripts/lib/live_scenario.luau"], (live.ROOT / "tests/live.luau").read_bytes())
        for module in ("game", "ride", "quality", *live.GAME_PARTS):
            path = f"scripts/lib/yandaxi_{module}.luau"
            self.assertEqual(staged[path], (live.ROOT / path).read_bytes())
        for name in ("data/user/save.dat", "profiles/build.json", "bindings.ini", "shader-replace/shader.bin"):
            self.assertEqual(staged[name], before[name])
            (self.runtime / name).write_bytes(b"modified")
        self.assertEqual(files(self.source), before)

    def test_stage_creates_new_directory(self):
        target = self.root / "new"
        live.stage(self.source, target, True)
        self.assertIn(",true)", (target / "scripts/yandaxi_live.luau").read_text("ascii"))

    def test_refuse_overlapping_or_reused_runtime(self):
        nested = self.source / "data/empty"
        nested.mkdir()
        (self.runtime / "vise.ini").write_bytes(b"keep")
        before = files(self.source)
        for path in (self.source, nested, self.runtime, nested / "new"):
            with self.subTest(path=path), self.assertRaises(ValueError):
                live.stage(self.source, path)
        self.assertFalse((nested / "new").exists())
        self.assertEqual((self.runtime / "vise.ini").read_bytes(), b"keep")
        self.assertEqual(files(self.source), before)

    def link_directory(self, link, target):
        if os.name == "nt":
            subprocess.run(["cmd.exe", "/d", "/c", "mklink", "/J", link, target],
                           capture_output=True, check=True)
            self.addCleanup(link.rmdir)
        else:
            link.symlink_to(target, target_is_directory=True)

    def test_linked_save_directory(self):
        self.link_directory(self.source / "data/linked", self.source / "scripts")
        with self.assertRaisesRegex(ValueError, "linked path"):
            live.stage(self.source, self.runtime)
        self.assertFalse((self.runtime / "data/linked").exists())

    def test_redirected_cache_does_not_write_to_source(self):
        self.link_directory(self.root / "Yandaxi", self.source / "data")
        with (patch("live.subprocess.Popen") as launch,
              patch("live.tempfile.gettempdir", return_value=str(self.root)),
              self.assertRaises(ValueError)):
            live.run(self.source, 5, False)
        launch.assert_not_called()
        self.assertFalse((self.source / "data/test-cache").exists())

    def test_direct_host_access_rejected(self):
        shutil.copytree(live.ROOT / "scripts/lib", self.root / "scripts/lib")
        for name in ("game", "ride", "quality", *live.GAME_PARTS):
            module = self.root / f"scripts/lib/yandaxi_{name}.luau"
            original = module.read_bytes()
            module.write_bytes(b'local rawCall = vise.native.call\n' + original)
            with self.subTest(name=name), patch.object(live, "ROOT", self.root), \
                    self.assertRaisesRegex(ValueError, "injected host"):
                live.stage(self.source, self.runtime)
            self.assertFalse(any(self.runtime.iterdir()))
            module.write_bytes(original)

    @patch("live.subprocess.Popen")
    def test_launch_environment_and_mission_opt_in(self, launch):
        report = "scripts/.data/yandaxi_live.json"
        (self.source / report).write_text('{"result":{"status":"FAIL"}}', encoding="utf-8")

        def finish(*args, cwd, **kwargs):
            target = cwd / report
            target.parent.mkdir()
            target.write_text(json.dumps({"result": RECEIPT | dict(mission=True)}), encoding="utf-8")
            return Mock(pid=1, poll=Mock(return_value=0))

        launch.side_effect = finish
        before = files(self.source)
        with patch("live.tempfile.gettempdir", return_value=str(self.root)), patch.dict(
                os.environ, LARP_DATA_DIR=str(self.source / "data"), LARP_OTHER="do not inherit"):
            self.assertEqual(live.main(["--source", str(self.source), "--timeout", "5", "--allow-mission"]), 0)
        launch.assert_called_once()
        runtime = launch.call_args.kwargs["cwd"]
        env = launch.call_args.kwargs["env"]
        self.assertEqual(launch.call_args.args[0][0], runtime / "vodka.exe")
        self.assertEqual(runtime.parent, self.root)
        self.assertNotIn("LARP_OTHER", env)
        self.assertEqual(Path(env["LARP_DATA_DIR"]), runtime / "data")
        self.assertEqual(Path(env["LARP_MNK_BINDINGS"]), runtime / "bindings.ini")
        self.assertEqual(Path(env["LARP_SHADER_REPLACE"]), runtime / "shader-replace")
        self.assertEqual(Path(env["LARP_CACHE_DIR"]), self.root / "Yandaxi/test-cache")
        self.assertIn(",true)", (runtime / "scripts/yandaxi_live.luau").read_text("ascii"))
        self.assertEqual(files(self.source), before)

    @patch("live.subprocess.Popen")
    def test_bad_inputs_do_not_launch(self, launch):
        self.assertEqual(live.run(self.source, 0, False), 2)
        with self.assertRaisesRegex(ValueError, "boolean"):
            live.stage(self.source, self.runtime, "false")
        with patch("live.tempfile.gettempdir", return_value=str(self.source / "data")):
            with self.assertRaises(ValueError):
                live.run(self.source, 5, False)
        (self.source / "plugins/vise-luau.asi").unlink()
        with patch("live.tempfile.gettempdir", return_value=str(self.root)):
            with self.assertRaises(FileNotFoundError):
                live.run(self.source, 5, False)
        launch.assert_not_called()


class Monitor(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.report = Path(temp.name) / "result.json"
        self.process = Mock()
        self.process.poll.return_value = None

    def write(self, **fields):
        self.report.write_text(json.dumps({"result": fields}), encoding="utf-8")

    def test_poll_retries_partial_json_and_transient_read_errors(self):
        report = Mock()
        report.read_bytes.side_effect = [
            FileNotFoundError(), PermissionError(), b'{"result":', b'\xff', b'[]',
            b'{"result":null}', b'{"result":{"status":"RUNNING"}}',
            json.dumps({"result": RECEIPT}).encode(),
        ]
        with patch("live.time.sleep") as sleep:
            self.assertEqual(live._monitor(self.process, report, 10, False), 0)
        self.assertEqual(sleep.call_count, 7)

    def test_exit_with_and_without_verdict(self):
        self.process.poll.return_value = 0
        self.assertEqual(live._monitor(self.process, self.report, 1, False), 2)
        self.write(status="FAIL", message="timeout: model")
        self.assertEqual(live._monitor(self.process, self.report, 1, False), 1)
        self.write(**RECEIPT)
        self.assertEqual(live._monitor(self.process, self.report, 1, False), 0)

    def test_no_false_pass(self):
        self.process.poll.return_value = 0
        for change in (dict(status="DONE"), dict(trace=["receipt"]), dict(phase="board"),
                       dict(payments=True), dict(payments=2),
                       dict(paidOutside=False), dict(amount=0), dict(seat=-1), dict(mission=True)):
            with self.subTest(change=change):
                self.write(**(RECEIPT | change))
                self.assertEqual(live._monitor(self.process, self.report, 1, False), 2)
        self.write(**(RECEIPT | dict(mission=True)))
        self.assertEqual(live._monitor(self.process, self.report, 1, True), 0)
        self.write(status="PASS")
        self.assertEqual(live._monitor(self.process, self.report, 1, True), 2)

    @patch("live.time.sleep", side_effect=AssertionError("unexpected retry"))
    @patch("live.run")
    def test_main_checks_the_exact_preset_without_waiting(self, run, _sleep):
        def monitor(source, timeout, allow, *, prepare, read_report):
            return live._monitor(self.process, self.report, timeout, allow, read_report)

        def check(argv, result, code):
            self.write(**result)
            with self.subTest(argv=argv, result=result), patch("builtins.print") as output:
                self.assertEqual(live.main(argv), code)
                if code == 1:
                    verdict = output.call_args.args[0]
                    self.assertEqual(verdict["status"], "FAIL")
                    self.assertIn("mismatch", verdict["message"])

        run.side_effect = monitor
        base = dict(seed=130, pickup=1, destination=2)
        check([], RECEIPT, 0)
        check(["--seed", "130"], RECEIPT | dict(preset=base), 0)
        check(["--seed", "130"], RECEIPT | dict(preset=base | dict(tipRoll=1)), 1)
        argv = ["--seed", "130", "--tip-roll", "1"]
        preset = base | dict(tipRoll=1)
        result = RECEIPT | dict(preset=preset)
        check(argv, result, 0)
        check(argv, RECEIPT, 1)
        for change in (dict(seed=131), dict(tipRoll=2), dict(tipRoll=True), dict(pickup=2),
                       dict(destination=3)):
            check(argv, result | dict(preset=preset | change), 1)

    def test_timeout_does_not_stop_process_or_accept_late_pass(self):
        self.write(status="RUNNING", phase="waiting for free roam")
        with patch("live.time.monotonic", side_effect=[0, 0, 0, 0.5]), patch("live.time.sleep") as sleep:
            self.assertEqual(live._monitor(self.process, self.report, 0.5, False), 2)
        sleep.assert_called_once_with(0.5)
        self.write(**RECEIPT)
        with patch("live.time.monotonic", side_effect=[0, 0, 1]):
            self.assertEqual(live._monitor(self.process, self.report, 1, False), 2)
        self.process.kill.assert_not_called()
        self.process.terminate.assert_not_called()


class Package(unittest.TestCase):
    def test_no_qa_in_archive_or_installer(self):
        # Exercise the actual packager in a temporary tree. Only Zig is stubbed.
        with tempfile.TemporaryDirectory() as temp:
            root = Path(temp)
            for name in [*release.FILES, "tools/Install.cmd", "tools/Install.ps1", "CONTRIBUTING.md"]:
                (root / name).parent.mkdir(parents=True, exist_ok=True)
                shutil.copyfile(live.ROOT / name, root / name)
            shutil.copytree(live.ROOT / "tests", root / "tests", ignore=shutil.ignore_patterns("__pycache__"))
            with patch.object(release, "ROOT", root), patch.object(release, "build_locale_plugin", return_value=b"stub"):
                release.build(None, None)
            with zipfile.ZipFile(root / "dist" / release.NAME) as archive:
                self.assertEqual(
                    {name for name in archive.namelist() if "/reaction_" in name or "/caption_" in name},
                    {f"scripts/media/yandaxi/{folder}reaction_{key}.png" for folder in ("","en/")
                     for key in ("stop", "damage", "speed", "turn")},
                )
                paths = "\n".join(archive.namelist()) + "\n" + archive.read("Install.ps1").decode("utf-8-sig")
                self.assertNotRegex(paths.lower(), r"tests[/\\]|contributing\.md|live[_\.]|yandaxi_live|[/\\]\.data[/\\]")


if __name__ == "__main__":
    unittest.main(buffer=True)
