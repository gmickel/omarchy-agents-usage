#!/usr/bin/env python3
from __future__ import annotations

import importlib.util
from importlib.machinery import SourceFileLoader
import inspect
from pathlib import Path
import urllib.request


ROOT = Path(__file__).resolve().parent.parent
COLLECTOR = ROOT / "collectors" / "omarchy-agent-usage-grok"
SPEC = importlib.util.spec_from_loader(
    "grok_collector", SourceFileLoader("grok_collector", str(COLLECTOR))
)
assert SPEC is not None and SPEC.loader is not None
module = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(module)

request = urllib.request.Request(
    "https://cli-chat-proxy.grok.com/start", headers={"Authorization": "Bearer secret"}
)
assert module.NoRedirect().redirect_request(
    request, None, 302, "Found", {}, "https://example.com/"
) is None
assert "HTTP.open" in inspect.getsource(module.probe_billing)
assert "urlopen" not in inspect.getsource(module.probe_billing)
assert "HTTP.open" in inspect.getsource(module.fetch_tier_display)
assert "urlopen" not in inspect.getsource(module.fetch_tier_display)

print("grok collector: pass")
