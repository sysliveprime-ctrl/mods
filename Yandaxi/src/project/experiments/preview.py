"""Build the standalone urgency preview from the offline Luau simulation."""
from itertools import product
import json
from pathlib import Path
import runpy

HERE = Path(__file__).resolve().parent
PROJECT = HERE.parent
OUTPUT = PROJECT.parent / "dist/Yandaxi-urgency.html"
MARKER = "/*YANDAXI_DATA*/null"
FIELDS = "meters mode offset telemetry tip multiplier limitMs elapsedMs outcome multiply guarantee".split()


def render():
    checks = runpy.run_path(str(PROJECT / "check.py"))
    raw = checks["command"](checks["tool"]("luau"), "project/experiments/preview.luau")
    expected = set(product((600, 4000), ("accept", "decline", "ordinary"),
                           (-1000, 0, 1), (True, False), (0, 2, 10), (3, 6, 10)))
    rows = []
    for line in raw.splitlines():
        values = dict(zip(FIELDS, line.split("\t"), strict=True))
        if values["telemetry"] not in ("true", "false"):
            raise ValueError("invalid telemetry flag")
        for field in FIELDS:
            if field not in ("mode", "telemetry", "outcome"):
                values[field] = int(values[field])
        values["telemetry"] = values["telemetry"] == "true"
        key = tuple(values[field] for field in FIELDS[:6])
        if key not in expected:
            raise ValueError(f"duplicate or unexpected preview case {key}")
        expected.remove(key)
        if values["outcome"] not in ("success", "late", "declined", "ordinary"):
            raise ValueError(f"unexpected outcome for {key}")
        rows.append(values)
    if expected:
        raise ValueError(f"{len(expected)} preview cases missing")
    template = (HERE / "urgency-preview.html").read_text(encoding="utf-8")
    if template.count(MARKER) != 1:
        raise ValueError("preview template must have exactly one data marker")
    data = json.dumps({"rows": rows}, separators=(",", ":"))
    return template.replace(MARKER, data), len(rows)


if __name__ == "__main__":
    html, count = render()
    OUTPUT.parent.mkdir(exist_ok=True)
    OUTPUT.write_text(html, encoding="utf-8")
    print(f"Generated {count} cases in {OUTPUT.name}")
