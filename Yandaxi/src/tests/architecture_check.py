"""Check the QA runner itself, without launching a game or invoking Zig."""
import contextlib
import hashlib
import io
import json
import re
import runpy
from pathlib import Path
import sys
import tempfile
import unittest
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "project"))
import check
import live
import geo
import live_check


def relative_imports(path, prefix="./lib/"):
    # luau-ast columns are byte offsets, including after non-ASCII text.
    data = path.read_bytes().replace(b"\r\n", b"\n")
    for module, start, end in reversed(check.imports(path)):
        replacement = module if module in ("game_ui", "phone_app") else f'require("{prefix}{module}")'
        data = data[:start] + replacement.encode() + data[end:]
    return data.decode("utf8")


class Architecture(unittest.TestCase):
    def test_passenger_sources(self):
        catalog = runpy.run_path(str(check.ROOT / "tools/passenger_models.py"))
        rows = catalog["civilian_rows"]("""
            {"a_m_x_aa_hiphop_casual_mixed_mid_00", 5u, 0x0000000000000001ULL}
            {"s_f_x_aa_officeworkermid_00", 7u, 0x0000000000000002ULL}
            {"a_f_x_aa_genpop_swim_mixed_mid_00", 6u, 0x0000000000000003ULL}
            {"s_m_x_aa_prisoner_00", 7u, 0x0000000000000004ULL}
            {"a_m_x_aa_genpop_casual_mixed_mid_00", 7u, 0x0000000000000005ULL}
            {"a_f_x_aa_hiphop_casual_mixed_mid_00", 1u, 0x0000000000000006ULL}
        """)
        self.assertEqual(set(rows), {"a_m_x_aa_hiphop_casual_mixed_mid_00", "s_f_x_aa_officeworkermid_00"})
        # Pin the original 24 model/outfit pairs independently of the generator.
        data = (check.ROOT / "scripts/lib/yandaxi_models.luau").read_text(encoding="utf-8")
        pairs = re.findall(r'model="0x[0-9A-F]+", outfit=0x[0-9A-F]+', data)
        digest = hashlib.sha256("".join(sorted(pairs)).encode()).hexdigest()
        self.assertEqual(digest, "5d9757a5fe831d27f976ea8c9b43b7edfdb62bafa575076907be14505b79a14f")

    def test_imports_independent_of_package_list(self):
        manifest = check.manifest()
        files = set(manifest["FILES"])
        check.dependencies(files)
        files.remove("scripts/lib/yandaxi_city.luau")
        with self.assertRaisesRegex(ValueError, "yandaxi.luau -> .*yandaxi_city.luau"):
            check.dependencies(files)

    def test_nested_and_computed_imports(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            (root / "scripts/lib").mkdir(parents=True)
            (root / "scripts/yandaxi.luau").write_text('require("yandaxi_game")')
            game = root / "scripts/lib/yandaxi_game.luau"
            files = {"scripts/yandaxi.luau", "scripts/lib/yandaxi_game.luau"}
            game.write_text('require("yandaxi_child")')
            with self.assertRaisesRegex(ValueError, "game.luau -> .*child.luau"):
                check.dependencies(files, root)
            game.write_text("require(name)")
            with self.assertRaisesRegex(ValueError, "literal"):
                check.dependencies(files, root)

            game.write_text('local msg="-- require"; require("yandaxi_child")')
            with self.assertRaisesRegex(ValueError, "child.luau"):
                check.dependencies(files, root)
            game.write_text('--[=[\nrequire("missing")\n]=]\nreturn "require"')
            self.assertEqual(check.dependencies(files, root), 2)
            game.write_text('require("yandaxi_game")')
            with self.assertRaisesRegex(ValueError, "cycle"):
                check.dependencies(files, root)

    def test_entry_boots_with_only_shipped_modules(self):
        # Use the real entry for registration. Capture its assembled dependencies
        # at the install boundary for the deterministic phone simulator.
        with tempfile.TemporaryDirectory(dir=check.ROOT) as tmp:
            root = Path(tmp)
            (root / "scripts/lib").mkdir(parents=True)
            for name in check.manifest()["FILES"]:
                if not name.endswith(".luau"):
                    continue
                entry = name == "scripts/yandaxi.luau"
                source = relative_imports(check.ROOT / name, "./lib/" if entry else "./")
                if name == "scripts/lib/yandaxi_game.luau":
                    # Assert real assignments, not matching text in comments.
                    checks = [f'assert(parts.{part} == require("./yandaxi_{part}"))'
                              for part in live.GAME_PARTS]
                    binding = "return function(parts)"
                    self.assertIn(binding, source)
                    source = source.replace(binding, "\n".join([binding, *checks]), 1)
                if entry:
                    source = source.replace("if vise then", """if vise then
    local actual = install
    local function install(host, deps)
        for _, name in {"phone","ui","game","dispatch","ride","city","display","atlas","controls","profile"} do
            assert(deps[name], "missing dependency " .. name)
        end
        captured = {install=actual, deps=deps}
        return actual(host, deps)
    end""", 1)
                    source = ("local captured\nrequire('../../tests/boot')(function(vise, game_ui, phone_app)\n"
                              + source + "\nend)\nrequire('../../tests/phone')(captured)\n")
                (root / name).write_text(source, "utf8")
            output = check.command(check.tool("luau"), root / "scripts/yandaxi.luau")
            self.assertIn("PASS registration", output)
            self.assertIn("PASS packaged ride", output)
            path = root / "scripts/yandaxi.luau"
            original = path.read_text("utf8")
            for binding, wrong in (("gameUI=game_ui", "gameUI=phone_app"),
                                   ('models=require("./lib/yandaxi_models")', "models=nil"),
                                   ('require("./lib/yandaxi_quality")', "nil")):
                with self.subTest(binding=binding), contextlib.redirect_stdout(io.StringIO()):
                    self.assertIn(binding, original)
                    path.write_text(original.replace(binding, wrong), "utf8")
                    with self.assertRaises(ValueError):
                        check.command(check.tool("luau"), path)

    def test_staged_entries(self):
        fixture = live_check.Staging()
        fixture.setUp()
        self.addCleanup(fixture.doCleanups)
        for name, stage in (("live", live.stage), ("geo", geo.stage)):
            with self.subTest(name=name), tempfile.TemporaryDirectory(dir=check.ROOT) as tmp:
                stage(fixture.source, Path(tmp))
                entry = Path(tmp) / "scripts/yandaxi_live.luau"
                source = relative_imports(entry)
                entry.write_text(f'require("../../tests/{name}_check")(function(vise)\n{source}\nend)', "utf8")
                self.assertIn("PASS staged", check.command(check.tool("luau"), entry))

    def test_invalid_registration_stops_before_offline_suites(self):
        for names in (("live",), ("geo", "geo")):
            with patch.object(check, "PYTHON", names), patch.object(check, "suite") as suite, \
                    patch.object(check, "command", return_value="OK"), patch.object(sys, "argv", ["check.py"]), \
                    contextlib.redirect_stdout(io.StringIO()):
                self.assertEqual(check.main(), 1)
                suite.assert_not_called()

    def test_failed_luau_result_survives_sprite_check(self):
        def simulate(name):
            if name == "city_ui":
                raise ValueError("fixture failure")
            return "1 group"

        with tempfile.TemporaryDirectory() as tmp, patch.object(check, "ROOT", Path(tmp)), \
                patch.object(check, "suite", simulate), patch.object(check, "command", return_value="OK"), \
                patch.object(check, "validate_sources", return_value="OK"), \
                patch.object(check, "LUAU", ("city_ui", "city_ui")), \
                patch.object(sys, "argv", ["check.py", "--record"]), contextlib.redirect_stdout(io.StringIO()):
            self.assertEqual(check.main(), 1)
            results = json.loads((Path(tmp) / "local-only/checks.jsonl").read_text("utf8"))["checks"]
            self.assertEqual(results["city_ui"]["status"], "FAIL")
            self.assertEqual(results["city_ui.sprites"]["status"], "PASS")
            self.assertEqual(results["city_ui.duplicate"]["status"], "FAIL")


if __name__ == "__main__":
    unittest.main()
