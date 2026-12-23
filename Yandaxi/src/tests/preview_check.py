"""Exercise the offline Luau -> HTML export without opening any application."""
import json
from pathlib import Path
import runpy

root = Path(__file__).resolve().parents[1]
preview = runpy.run_path(str(root / "project/experiments/preview.py"))
template = (root / "project/experiments/urgency-preview.html").read_text("utf-8")
before, after = template.split(preview["MARKER"])
html, count = preview["render"]()
assert html.startswith(before) and html.endswith(after) and preview["MARKER"] not in html
rows = json.loads(html[len(before):len(html)-len(after)])["rows"]
assert len(rows) == count == 324

for row in rows:
    limit = {600: 75000, 4000: 415000}[row["meters"]]
    assert row["limitMs"] == limit and row["elapsedMs"] == limit + row["offset"]
    if row["mode"] == "accept":
        assert row["outcome"] == ("late" if row["offset"] > 0 else "success")
    else:
        assert row["outcome"] == {"decline": "declined", "ordinary": "ordinary"}[row["mode"]]
    tips = (row["multiply"], row["guarantee"])
    if not row["telemetry"]:
        assert tips == (0, 0)
    elif row["outcome"] == "success":
        assert tips == (row["tip"] * row["multiplier"], 5 * row["multiplier"])
    else:
        assert tips == (row["tip"], row["tip"])
print("PASS", count, "embedded Luau results, deadlines and bonus alternatives")
