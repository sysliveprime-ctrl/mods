"""Launch a disposable, offline VISE session. Keep all test scripts out of the ZIP."""
import argparse
from functools import partial
import json
import os
from pathlib import Path
import re
import shutil
import stat
import subprocess
import sys
import tempfile
import time


ROOT = Path(__file__).resolve().parents[1]
DEFAULT = Path.home() / "Downloads/GTA.6.Recomp-InsaneRamZes/Vodka-v0.5.5"


# Only these modules can see the injected, cash-isolated host in a disposable game.
GAME_PARTS = ("dispatch", "vehicle", "payments", "routes", "passenger", "models")
GAME_ENTRY = 'local Game = require("yandaxi_game")({' + ",".join(
    f'{part}=require("yandaxi_{part}")' for part in GAME_PARTS
) + '})\n'


def _check_path(path):
    # is_symlink alone misses Windows junctions on Python 3.10.
    info = path.lstat()
    if stat.S_ISLNK(info.st_mode) or getattr(info, "st_file_attributes", 0) & stat.FILE_ATTRIBUTE_REPARSE_POINT:
        raise ValueError(f"Refusing linked path: {path}")


def _copy_tree(source, dest, *patterns):
    _check_path(source)
    ignore = shutil.ignore_patterns(*patterns)

    def checked(directory, names):
        skipped = ignore(directory, names)
        for name in set(names) - skipped:
            _check_path(Path(directory) / name)
        return skipped

    shutil.copytree(source, dest, ignore=checked)


def _validate_preset(seed, tip_roll):
    if seed is not None and (type(seed) is not int or not 1 <= seed <= 2147483646):
        raise ValueError("seed must be an integer from 1 to 2147483646")
    if tip_roll is not None and (seed is None or type(tip_roll) is not int or not 1 <= tip_roll <= 100):
        raise ValueError("tip roll requires a seed and an integer from 1 to 100")


def stage(source, runtime, allow_mission=False, *, seed=None, tip_roll=None):
    _validate_preset(seed, tip_roll)
    source = source.resolve(strict=True)
    if runtime.resolve().is_relative_to(source):
        raise ValueError("Use an empty runtime outside the source directory")
    if type(allow_mission) is not bool:
        raise ValueError("allow_mission must be a boolean")
    runtime.mkdir(exist_ok=True)
    _check_path(runtime)
    if any(runtime.iterdir()):
        raise ValueError("Use an empty runtime outside the source directory")

    # Validate exactly the bytes to be staged before copying any private data.
    # A direct reference to the global host would bypass the injected adapter.
    modules = {}
    for part in ("game", "ride", "quality", *GAME_PARTS):
        name = f"yandaxi_{part}.luau"
        module = (ROOT / "scripts/lib" / name).read_bytes()
        if re.search(rb"\b(vise|_G|getfenv|setfenv|require)\b", module.replace(b"-- vise-validate:", b"")):
            raise ValueError(f"{name} must use only the injected host")
        modules[name] = module

    _check_path(source / "plugins")
    for path in ("vodka.exe", "SDL3.dll", "xinput1_4.dll", "vise_core.dll",
                 "bindings.ini", "plugins/vise-luau.asi"):
        _check_path(source / path)
        dest = runtime / path
        dest.parent.mkdir(exist_ok=True)
        shutil.copy2(source / path, dest)
    for directory in ("D3D12", "profiles", "shader-replace"):
        _copy_tree(source / directory, runtime / directory)
    # Never point the test process at the real saves, script storage or other mods.
    _copy_tree(source / "data", runtime / "data", "*.log", "*.owner", "temp", "*.bak")
    (runtime / "vise.ini").write_text(
        "[vise]\nenable_luau_watch = true\nenable_overlay = false\n", encoding="ascii")
    lib = runtime / "scripts/lib"
    lib.mkdir(parents=True)
    for name, module in modules.items():
        (lib / name).write_bytes(module)
    shutil.copy2(ROOT / "tests/live.luau", lib / "live_scenario.luau")
    extra = ""
    if seed is not None:
        shutil.copy2(ROOT / "tests/scenario.luau", lib / "scenario.luau")
        extra = f',require("scenario"),{seed},{tip_roll if tip_roll is not None else "nil"}'
    (runtime / "scripts/yandaxi_live.luau").write_text(
        GAME_ENTRY + 'local start = require("live_scenario")\n'
        f'start(vise,Game,require("yandaxi_ride")(require("yandaxi_quality")),{json.dumps(allow_mission)}{extra})\n',
        encoding="ascii")


def _read_state(report):
    try:
        data = json.loads(report.read_bytes())
    except (OSError, ValueError, RecursionError):
        # The writer may still be replacing the report. Try again on the next poll.
        return None
    state = data.get("result") if isinstance(data, dict) else None
    if not isinstance(state, dict) or state.get("status") not in ("RUNNING", "FAIL", "PASS"):
        return None
    return state


def _read_report(report, allow_mission, *, preset=None):
    state = _read_state(report)
    if not state or state["status"] != "PASS":
        return state
    actual = state.get("preset")
    # Dict equality alone treats True and 1.0 as the integer 1.
    if actual != preset or (preset and any(type(actual[k]) is not type(v) for k, v in preset.items())):
        return state | dict(status="FAIL", message=f"Preset mismatch, expected {preset!r}")
    trace = state.get("trace")
    if not isinstance(trace, list) or trace[-4:] != ["board", "drive", "exit", "receipt"]:
        return None
    if not (state.get("phase") == "receipt" and state.get("paidOutside") is True
            and type(state.get("payments")) is int and state["payments"] == 1
            and type(state.get("seat")) is int and state["seat"] >= 0
            and type(state.get("amount")) is int and state["amount"] > 0
            and (state.get("mission") is False or (allow_mission and state.get("mission") is True))):
        return None
    return state


def _monitor(process, report, timeout, allow_mission, read_report=_read_report):
    deadline = time.monotonic() + timeout
    last = None
    while time.monotonic() < deadline:
        # Read once after observing exit too, in case the last tick wrote a verdict.
        exited = process.poll() is not None
        state = read_report(report, allow_mission)
        remaining = deadline - time.monotonic()
        if remaining <= 0:
            break
        if state and state != last:
            print({key: value for key, value in state.items() if key != "rows"}, flush=True)
            last = state
            if state["status"] in ("PASS", "FAIL"):
                return 0 if state["status"] == "PASS" else 1
        if exited:
            print(f"Game exited ({process.returncode}) before verdict. See runtime.log and vise.log.")
            return 2
        time.sleep(min(1, remaining))
    print("No valid verdict before timeout. The test game may still be running.")
    return 2


def run(source, timeout, allow_mission, *, prepare=None, read_report=_read_report):
    if timeout <= 0:
        print("Timeout must be positive.")
        return 2
    source = source.resolve()
    game = source.parent / "Game/game_scarlett_master.exe"
    if not game.is_file():
        raise FileNotFoundError(game)
    temp = Path(tempfile.gettempdir()).resolve()
    cache = temp / "Yandaxi" / "test-cache"
    if temp.is_relative_to(source) or cache.resolve().is_relative_to(source):
        raise ValueError("Temporary files must be outside the source directory")
    runtime = Path(tempfile.mkdtemp(prefix="Yandaxi-live-", dir=temp))
    print(f"Test runtime: {runtime}", flush=True)
    (prepare or stage)(source, runtime, allow_mission)
    env = {k: v for k, v in os.environ.items() if not k.upper().startswith("LARP_")}
    # Compiling a cold shader cache can take several minutes. Only test runs share it.
    cache.mkdir(parents=True, exist_ok=True)
    for key, path in dict(DATA_DIR=runtime / "data", CACHE_DIR=cache,
                          GAME_DIR=game.parent, DLSS_PATH=source / "dlss",
                          STREAMLINE_DIR=source / "streamline", MNK_BINDINGS=runtime / "bindings.ini",
                          SHADER_REPLACE=runtime / "shader-replace").items():
        env["LARP_" + key] = str(path)
    env.update(LARP_RESOLUTION="1280x720", LARP_FRAME_RATE="30", LARP_HDR="off",
               LARP_FRAME_GENERATION="off", LARP_LAZY_PIPELINES="1")
    with (runtime / "runtime.log").open("wb") as log:
        process = subprocess.Popen([runtime / "vodka.exe", "run", game, "--execute",
                                    "--console", "series-x"], cwd=runtime, env=env,
                                   stdout=log, stderr=subprocess.STDOUT)
    print(f"PID {process.pid}. Select Player at the title screen. Close the test game normally when finished.", flush=True)
    report = runtime / "scripts/.data/yandaxi_live.json"
    return _monitor(process, report, timeout, allow_mission, read_report)


class _Parser(argparse.ArgumentParser):
    def error(self, message):
        raise ValueError(message)


def main(argv=None):
    parser = _Parser(description=__doc__, allow_abbrev=False)
    parser.add_argument("--source", type=Path, default=DEFAULT)
    parser.add_argument("--timeout", type=int, default=1200)
    parser.add_argument("--seed", type=int, help="Local RNG for the first QA offer")
    parser.add_argument("--tip-roll", type=int, help="Fix the 1..100 tip roll for --seed")
    parser.add_argument("--allow-mission", action="store_true",
                        help="Exercise ride modules even if the copied save opens in a mission")
    try:
        args = parser.parse_args(argv)
        _validate_preset(args.seed, args.tip_roll)
        preset = None
        if args.seed is not None:
            preset = dict(seed=args.seed, pickup=1, destination=2)
            if args.tip_roll is not None:
                preset["tipRoll"] = args.tip_roll
        prepare = partial(stage, seed=args.seed, tip_roll=args.tip_roll)
        read_report = partial(_read_report, preset=preset)
        return run(args.source, args.timeout, args.allow_mission, prepare=prepare, read_report=read_report)
    except (OSError, ValueError) as error:
        print(f"No verdict: {error}", file=sys.stderr)
        return 2


if __name__ == "__main__":
    raise SystemExit(main())
