#!/usr/bin/env python3
from __future__ import annotations

from datetime import datetime, timedelta, timezone
import importlib.util
from importlib.machinery import SourceFileLoader
import inspect
from pathlib import Path
import urllib.request


ROOT = Path(__file__).resolve().parent.parent
COLLECTOR = ROOT / "collectors" / "omarchy-agent-usage-cursor"
SPEC = importlib.util.spec_from_loader(
    "cursor_collector", SourceFileLoader("cursor_collector", str(COLLECTOR))
)
assert SPEC is not None and SPEC.loader is not None
module = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(module)

now = datetime(2026, 9, 1, 12, 0, tzinfo=timezone.utc)
future = (now + timedelta(days=2)).isoformat()
past = (now - timedelta(days=2)).isoformat()

record = {
    "tierLabel": "Ultra",
    "limits": [
        {"title": "Current", "percent": 0.2, "resetsAt": future},
        {"title": "Expired", "percent": 0.9, "resetsAt": past},
        {"title": "Unknown", "percent": 0.5, "resetsAt": ""},
    ],
}
usable = module.usable_cached_record(record, now)
assert usable is not None
assert usable["tierLabel"] == "Ultra"
assert [entry["title"] for entry in usable["limits"]] == ["Current"]
assert module.usable_cached_record({"limits": [{"resetsAt": past}]}, now) is None
assert module.usable_cached_record({"limits": []}, now) is None
assert module.usable_cached_record(None, now) is None

request = urllib.request.Request("https://api2.cursor.sh/start", headers={"Authorization": "Bearer secret"})
assert module.NoRedirect().redirect_request(request, None, 302, "Found", {}, "https://example.com/") is None
assert "HTTP.open" in inspect.getsource(module.dashboard_post)
assert "urlopen" not in inspect.getsource(module.dashboard_post)

print("cursor collector: pass")
