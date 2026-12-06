#!/usr/bin/env python3
from __future__ import annotations

from datetime import datetime, timedelta, timezone
import importlib.util
import json
from pathlib import Path
import tempfile


ROOT = Path(__file__).resolve().parent.parent
SPEC = importlib.util.spec_from_file_location("agents_history", ROOT / "history.py")
assert SPEC is not None and SPEC.loader is not None
history = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(history)

now = datetime(2026, 9, 1, 12, 0, tzinfo=timezone.utc)
weekly_start = history.iso(now - timedelta(days=2))
weekly_reset = history.iso(now + timedelta(days=5))

series = history.series_from_record(
    {
        "limits": [
            {
                "title": "Weekly",
                "percent": 0.25,
                "startsAt": weekly_start,
                "resetsAt": weekly_reset,
            },
            {
                "title": "Session",
                "percent": 0.5,
                "startsAt": history.iso(now - timedelta(hours=1)),
                "resetsAt": history.iso(now + timedelta(hours=4)),
            },
        ]
    }
)
assert len(series) == 1
assert series[0]["id"] == "weekly"
assert series[0]["remaining"] == 0.75

points: list[dict[str, object]] = []
first = history.iso(now)
second = history.iso(now + timedelta(minutes=15))
points = history.merge_sample(points, series[0], first)
points = history.merge_sample(points, series[0], second)
assert len(points) == 1
assert points[0]["t"] == first
assert points[0]["until"] == second

out_of_order = history.iso(now - timedelta(minutes=10))
before = list(points)
assert history.merge_sample(points, series[0], out_of_order) == before

changed = dict(series[0])
changed["remaining"] = 0.5
changed["percent"] = 0.5
points = history.merge_sample(points, changed, history.iso(now + timedelta(minutes=30)))
assert len(points) == 2

old = {
    "t": history.iso(now - timedelta(days=history.MAX_AGE_DAYS + 1)),
    "remaining": 1.0,
}
trimmed = history.trim_points([old, *points], now + timedelta(minutes=31))
assert old not in trimmed

many = [
    {"t": history.iso(now + timedelta(minutes=index)), "remaining": 1.0}
    for index in range(history.MAX_POINTS + 10)
]
assert len(history.trim_points(many, now + timedelta(days=1))) == history.MAX_POINTS

with tempfile.TemporaryDirectory() as temp_dir:
    root = Path(temp_dir)
    usage_path = root / "usage.json"
    history_path = root / "history.json"
    usage_path.write_text(
        json.dumps(
            {
                "id": "grok",
                "updatedAt": history.iso(now),
                "limits": [
                    {
                        "title": "Weekly",
                        "percent": 0.25,
                        "startsAt": weekly_start,
                        "resetsAt": weekly_reset,
                    }
                ],
            }
        ),
        encoding="utf-8",
    )
    history.update_agent(usage_path, history_path)
    assert history_path.stat().st_mode & 0o777 == 0o600

# 0.1.x history moves out of Omarchy's own agents directory into the plugin's,
# file by file, and never over a newer file already there.
import os

with tempfile.TemporaryDirectory() as state:
    os.environ["XDG_STATE_HOME"] = state
    legacy = Path(state) / "omarchy/agents/history"
    legacy.mkdir(parents=True)
    (legacy / "grok.json").write_text('{"id":"grok","old":true}\n', encoding="utf-8")
    (legacy / "codex.json").write_text('{"id":"codex","old":true}\n', encoding="utf-8")
    (legacy / ".lock").write_text("", encoding="utf-8")
    new = history.state_dir() / "history"
    assert history.state_dir() == Path(state) / "omarchy/agents-usage"
    new.mkdir(parents=True)
    (new / "codex.json").write_text('{"id":"codex","old":false}\n', encoding="utf-8")
    history.migrate_legacy_history(new)
    assert json.loads((new / "grok.json").read_text(encoding="utf-8"))["old"] is True
    assert json.loads((new / "codex.json").read_text(encoding="utf-8"))["old"] is False
    assert not (legacy / "grok.json").exists()
    assert (legacy / "codex.json").exists() and not (legacy / ".lock").exists()
    (legacy / "codex.json").unlink()
    history.migrate_legacy_history(new)
    assert not legacy.exists()
    del os.environ["XDG_STATE_HOME"]

print("history: pass")
