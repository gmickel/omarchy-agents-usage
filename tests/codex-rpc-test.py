#!/usr/bin/env python3
"""A live but silent app-server must not turn a request deadline into a hang."""
import importlib.util
from importlib.machinery import SourceFileLoader
from pathlib import Path
import subprocess
import sys
import time
from unittest.mock import patch

path = Path(__file__).resolve().parents[1] / 'collectors/omarchy-agent-usage-codex'
spec = importlib.util.spec_from_loader('codex_usage', SourceFileLoader('codex_usage', str(path)))
mod = importlib.util.module_from_spec(spec)
spec.loader.exec_module(mod)

if '--probe' in sys.argv:
    popen = subprocess.Popen
    children = []
    def server(*args, **kwargs):
        child = popen([sys.executable, '-c', 'import time; time.sleep(30)'], **kwargs)
        children.append(child)
        return child
    with patch.object(mod, 'find_command', return_value='fake-codex'), patch.object(mod.subprocess, 'Popen', side_effect=server), patch.object(mod, 'rpc_request', side_effect=TimeoutError('initialize')):
        result = mod.fetch_codex_rpc()
        assert result['usageStatusText'] == 'Codex limits unavailable'
        assert all(child.poll() is not None for child in children)
    sys.exit(0)

subprocess.run([sys.executable, __file__, '--probe'], timeout=4, check=True)
for output in ['partial', 'batch']:
    code = 'import os,time; '
    code += ('os.write(1,b\'{"id":\'); time.sleep(30)' if output == 'partial' else
             'os.write(1,b\'{"method":"notice"}\\n{"id":1,"result":{}}\\n{"id":2,"result":{}}\\n\'); time.sleep(30)')
    child = subprocess.Popen([sys.executable, '-c', code], stdin=subprocess.PIPE, stdout=subprocess.PIPE, bufsize=0)
    try:
        started = time.monotonic()
        if output == 'partial':
            try: mod.rpc_request(child, 1, 'initialize', timeout=0.2)
            except TimeoutError: pass
            else: raise AssertionError('partial frame unexpectedly completed')
        else:
            assert mod.rpc_request(child, 1, 'initialize', timeout=0.5)['id'] == 1
            assert mod.rpc_request(child, 2, 'account/read', timeout=0.5)['id'] == 2
        assert time.monotonic() - started < 1.5
    finally:
        child.kill(); child.wait()
        child.stdin.close(); child.stdout.close()
print('Codex RPC deadlines and cleanup: pass')
