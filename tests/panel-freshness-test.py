#!/usr/bin/env python3
"""Execute the actual panel functions with a fixed clock."""
from pathlib import Path
import subprocess
source = (Path(__file__).resolve().parents[1] / 'Panel.qml').read_text()
def function(name):
    start = source.index('  function ' + name + '(')
    end = source.index('\n  function ', start + 1)
    return source[start:end]
script = '''const assert = require('node:assert/strict');
const root = {nowMs: 10000000}; const usage = {refreshIntervalSec:900};
function formatDuration(ms) { return 'age'; }
function windowTitle(label) { return label; }
'''
script += '\n'.join(function(name) for name in ['limitWindow','limitWindows','providerHelpText'])
script += '''
const past = new Date(root.nowMs-1000).toISOString();
const future = new Date(root.nowMs+1000).toISOString();
const p = {updatedAt:new Date(0).toISOString(),limits:[{label:'expired',percent:.9,resetsAt:past},{label:'active',percent:.2,resetsAt:future}]};
assert.deepEqual(limitWindows(p).map(w=>w.title),['active']);
assert(providerHelpText(p).includes('stale'));
assert(providerHelpText(p).includes('reset'));
p.updatedAt = new Date(root.nowMs).toISOString(); p.limits.shift();
assert.equal(providerHelpText(p),'');
root.nowMs += 2000; assert.equal(limitWindows(p).length,0);
console.log('panel freshness: pass');
'''
subprocess.run(['node','-e',script],check=True)
