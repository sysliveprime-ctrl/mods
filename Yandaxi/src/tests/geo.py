"""GEO-01. Stage a synthetic fixture by default. Only --run starts a disposable game."""
import argparse
import json
import math
from pathlib import Path
import shutil
import tempfile

import live


HERE = Path(__file__).resolve().parent
PLACES = HERE.parent / "scripts/lib/yandaxi_places.luau"
ENTRY = (live.GAME_ENTRY + 'local geo = require("geo")\n'
         'geo.start(vise,Game,require("yandaxi_places"),"VISE",%s)\n')


def _number(value):
    return type(value) in (float, int) and 0 <= value < math.inf


def _valid_leg(leg, pickup):
    if not isinstance(leg, dict) or not _number(leg.get("direct")):
        return False
    metric, attempts = leg.get("metric"), leg.get("attempts")
    if not isinstance(metric, dict) or metric.get("unit") != "world" or not _number(metric.get("value")):
        return False
    if metric.get("source") == "radius":
        # VISE serializes an empty Luau table as {}.
        return (pickup and leg["direct"] <= 16 and attempts in ([], {}) and metric["value"] == 0
                and metric.get("estimate") is False)
    if not isinstance(attempts, list) or not attempts or not all(isinstance(p, dict) for p in attempts):
        return False
    p = attempts[-1]
    return (metric.get("source") == "curve48" and metric.get("estimate") is True
            and metric["value"] > 0 and p.get("status") == "measured" and p.get("deleted") is True
            and p.get("orientation") in ("forward", "reverse") and _number(p.get("maxGap"))
            and p["maxGap"] <= 50 and _number(p.get("sum48")) and p["sum48"] == metric["value"])


def read_report(path, allow_mission):
    state = live._read_state(path)
    if not state or state.get("source") != "VISE" or state.get("allowMission") is not allow_mission:
        return None
    if state["status"] != "PASS":
        return state
    rows = state.get("rows")
    names = ("short", "port", "far", "airfield")
    if (type(state.get("failures")) is not int or state["failures"] != 0 or state.get("cleanupFailed")
            or not (state.get("mission") is False or (allow_mission and state.get("mission") is True))
            or not isinstance(rows, list) or len(rows) != len(names)):
        return None
    for row, name in zip(rows, names):
        if (not isinstance(row, dict) or row.get("name") != name
                or not _valid_leg(row.get("pickup"), True) or not _valid_leg(row.get("trip"), False)):
            return None
    return state


def stage(source, runtime, allow_mission=False):
    if any(runtime.iterdir()):
        raise ValueError("GEO requires a new empty runtime")
    live.stage(source, runtime, allow_mission)
    scripts = runtime / "scripts"
    entry = scripts / "yandaxi_live.luau"
    if list(scripts.glob("*.luau")) != [entry] or entry.resolve() != entry:
        raise ValueError("unexpected live entry point")
    # Keep the runner's storage stem. This replaces only the generated entry
    # inside mkdtemp before launch. The boarding and Ride modules stay inert.
    shutil.copy2(HERE / "geo.luau", scripts / "lib")
    shutil.copy2(PLACES, scripts / "lib")
    entry.write_text(ENTRY % json.dumps(allow_mission is True), encoding="ascii")


def check_stage():
    with tempfile.TemporaryDirectory(prefix="geo-fixture-") as tmp:
        source, runtime = Path(tmp).resolve() / "source", Path(tmp).resolve() / "runtime"
        runtime.mkdir()
        for folder in ("plugins", "D3D12", "profiles", "shader-replace", "data", "scripts"):
            (source / folder).mkdir(parents=True)
        for name in ("vodka.exe", "SDL3.dll", "xinput1_4.dll", "vise_core.dll", "bindings.ini",
                     "plugins/vise-luau.asi", "data/profile", "scripts/foreign.luau"):
            (source / name).write_bytes(b"fixture")
        stage(source, runtime)
        scripts = runtime / "scripts"
        assert (scripts / "yandaxi_live.luau").read_text("ascii") == ENTRY % "false"
        second = Path(tmp).resolve() / "opt-in"
        second.mkdir()
        stage(source, second, True)
        assert (second / "scripts/yandaxi_live.luau").read_text("ascii") == ENTRY % "true"
        assert not (scripts / "foreign.luau").exists()
        assert not (runtime / "data/profile").samefile(source / "data/profile")
        for original in (HERE / "geo.luau", PLACES, PLACES.with_name("yandaxi_game.luau")):
            assert (scripts / "lib" / original.name).read_bytes() == original.read_bytes()
        print("PASS GEO fixture staging without game launch")


def show_report(path):
    result = json.loads(path.read_bytes())["result"]
    print(f"GEO-01 {result['source']} {result['status']} mission={result.get('mission')} "
          f"allowMission={result.get('allowMission')} {result.get('message', '')}")
    print("| Case | Leg | Attempt | State | Direct | Direction | Max gap | ETA raw | Sum12 | Sum48 |")
    print("|---|---|---:|---|---:|---|---:|---:|---:|---:|")
    for row in result["rows"]:
        for key in ("pickup", "trip"):
            leg = row[key]
            for index, probe in enumerate(leg["attempts"] or [{}], 1):
                state = probe.get("status", leg.get("metric", {}).get("source", "-"))
                cells = [row["name"], key, index if probe else "-", state, leg["direct"]]
                cells.extend(probe.get(k, "-") for k in ("orientation", "maxGap", "etaRaw", "sum12", "sum48"))
                print("| " + " | ".join(f"{v:.2f}" if isinstance(v, float) else str(v) for v in cells) + " |")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    action = parser.add_mutually_exclusive_group()
    action.add_argument("--run", type=Path, metavar="SOURCE", help="explicit VODKA source directory")
    action.add_argument("--report", type=Path, help="print a GEO report from the disposable copy")
    parser.add_argument("--allow-mission", action="store_true", help="permit passive GEO probes during a mission")
    parser.add_argument("--timeout", type=int, default=1200)
    args = parser.parse_args()
    if args.report:
        show_report(args.report)
    elif args.run is None:
        check_stage()
    else:
        # live.run owns the disposable profile, launch environment and timeout.
        raise SystemExit(live.run(args.run.resolve(strict=True), args.timeout, args.allow_mission,
                                  prepare=stage, read_report=read_report))
