"""Exercise the actual VISE monitor with a synthetic report and no game."""
import copy
import json
from pathlib import Path
import tempfile
import unittest
from unittest.mock import Mock, patch

import geo
import live


class Reports(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.path = Path(temp.name) / "report.json"
        radius = dict(direct=0, attempts={}, metric=dict(value=0, source="radius", unit="world", estimate=False))
        curve = dict(direct=19, attempts=[dict(status="measured", deleted=True, orientation="reverse",
                                               maxGap=2, sum48=32.5)],
                     metric=dict(value=32.5, source="curve48", unit="world", estimate=True))
        self.state = dict(source="VISE", status="PASS", mission=False, failures=0, allowMission=False,
                          rows=[dict(name=n, pickup=copy.deepcopy(radius if n == "short" else curve),
                                     trip=copy.deepcopy(curve)) for n in ("short", "port", "far", "airfield")])

    def read(self, **changes):
        self.path.write_text(json.dumps({"result": {**self.state, **changes}}), "utf-8")
        return geo.read_report(self.path, False)

    @patch("builtins.print")
    def test_isolated_verdict(self, output):
        self.assertEqual(self.read(), self.state)
        self.assertIsNone(live._read_report(self.path, False))
        process = Mock(returncode=0)
        process.poll.return_value = 0
        self.assertEqual(live._monitor(process, self.path, 10, False, geo.read_report), 0)
        self.assertEqual(self.read(status="FAIL", failures=1)["status"], "FAIL")
        self.assertEqual(live._monitor(process, self.path, 10, False, geo.read_report), 1)
        self.assertEqual([call.args[0]["status"] for call in output.call_args_list], ["PASS", "FAIL"])
        self.path.write_text('{"result":', "ascii")
        self.assertIsNone(geo.read_report(self.path, False))

    def test_invalid_pass(self):
        rows = self.state["rows"]
        for change in (dict(mission=True), dict(mission=0), dict(failures=False), dict(failures=1),
                       dict(source="fake"), dict(rows=rows[:3]), dict(rows=rows[::-1]),
                       dict(cleanupFailed=True), dict(allowMission=0)):
            self.assertIsNone(self.read(**change))
        self.assertIsNone(self.read(allowMission=True, mission=True))
        self.assertTrue(geo.read_report(self.path, True))
        for value in (0, True, None, float("inf"), float("nan"), -1, 33):
            rows[1]["trip"]["metric"]["value"] = value
            self.assertIsNone(self.read())

    def test_no_fake_geometry(self):
        rows = self.state["rows"]
        rows[0]["pickup"]["direct"] = 17
        self.assertIsNone(self.read())
        rows[0]["pickup"]["direct"] = 16
        self.assertTrue(self.read())
        for change in (dict(deleted=False), dict(status="invalid-endpoints"), dict(maxGap=51)):
            new = copy.deepcopy(rows)
            new[2]["pickup"]["attempts"][0].update(change)
            self.assertIsNone(self.read(rows=new))
        rows[2]["trip"] = rows[0]["pickup"]
        self.assertIsNone(self.read())


if __name__ == "__main__":
    unittest.main()
