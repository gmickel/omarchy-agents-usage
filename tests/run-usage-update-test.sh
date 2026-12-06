#!/usr/bin/env bash
set -euo pipefail

root=$(cd "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
agents="$tmp/config/omarchy/agents"
usage="$tmp/state/omarchy/agents-usage/usage"
legacy="$tmp/state/omarchy/agents/usage"
packaged="$tmp/omarchy/bin"
ran="$tmp/ran"
mkdir -p "$agents" "$legacy" "$packaged" "$ran" "$tmp/profiles/one" "$tmp/profiles/two"

cat >"$agents/omarchy-agent-usage-claude" <<'EOF'
#!/usr/bin/env python3
import json, os, sys
print(json.dumps({
    "id": "claude",
    "name": "Claude",
    "ready": True,
    "profile": os.environ["CLAUDE_CONFIG_DIR"],
    "flags": sys.argv[1:],
    "limits": [],
}))
EOF
chmod +x "$agents/omarchy-agent-usage-claude"

cat >"$agents/omarchy-agent-usage-grok" <<'EOF'
#!/usr/bin/env python3
import json
print(json.dumps({"id":"grok","name":"Grok","ready":True,"limits":[]}))
EOF
chmod +x "$agents/omarchy-agent-usage-grok"

cat >"$agents/omarchy-agent-usage-shell" <<'EOF'
#!/usr/bin/env bash
jq -n '{id:"shell",name:"Shell collector",ready:true,limits:[]}'
EOF
chmod +x "$agents/omarchy-agent-usage-shell"

cat >"$agents/accounts.json" <<EOF
{
  "schemaVersion": 1,
  "accounts": {
    "claude-one": {"provider":"claude","name":"Claude one","configDir":"$tmp/profiles/one"},
    "claude-two": {"provider":"claude","name":"Claude two","configDir":"$tmp/profiles/two"}
  }
}
EOF

# Packaged collectors note that they ran and print a record named after
# themselves. The packaged aggregate updater must never be called: it can only
# write to Omarchy's own usage directory.
for id in claude grok shell packaged nonexec broken string; do
  cat >"$packaged/omarchy-agent-usage-$id" <<EOF
#!/usr/bin/env bash
: >>"\$RAN_DIR/$id"
printf '%s\n' "\$*" >"\$RAN_DIR/$id.args"
jq -n '{id:"$id",name:"Packaged $id",packaged:true,ready:true,limits:[]}'
EOF
  chmod +x "$packaged/omarchy-agent-usage-$id"
done
cat >"$packaged/omarchy-agent-usage-update" <<'EOF'
#!/usr/bin/env bash
: >>"$RAN_DIR/update"
EOF
chmod +x "$packaged/omarchy-agent-usage-update"

run=(env HOME="$tmp" XDG_CONFIG_HOME="$tmp/config" XDG_STATE_HOME="$tmp/state" OMARCHY_PATH="$tmp/omarchy" RAN_DIR="$ran" bash "$root/collectors/run-usage-update")
reset_ran() { rm -f "$ran"/*; }

# 0.1.x left account records in Omarchy's usage directory. They go once;
# Omarchy's own provider records there stay untouched.
printf '%s\n' '{"id":"claude-one"}' >"$legacy/claude-one.json"
printf '%s\n' '{"id":"cursor"}' >"$legacy/cursor.json"
printf '%s\n' '{"id":"claude"}' >"$legacy/claude.json"

"${run[@]}" --limits-only
jq -e --arg profile "$tmp/profiles/one" '.id == "claude-one" and .profile == $profile and .flags == ["--limits-only"]' "$usage/claude-one.json" >/dev/null
jq -e --arg profile "$tmp/profiles/two" '.id == "claude-two" and .profile == $profile' "$usage/claude-two.json" >/dev/null
jq -e '.id == "grok" and (.packaged | not)' "$usage/grok.json" >/dev/null
jq -e '.id == "shell" and (.packaged | not)' "$usage/shell.json" >/dev/null
jq -e '.id == "packaged" and .packaged' "$usage/packaged.json" >/dev/null
[[ $(<"$ran/packaged.args") == "--limits-only" ]]
[[ ! -e $usage/claude.json ]]
# Profiles that succeed replace the packaged aggregate; user collectors
# override packaged ones; the packaged updater is never run.
[[ ! -e $ran/claude && ! -e $ran/grok && ! -e $ran/shell && ! -e $ran/update ]]
# Nothing is written to Omarchy's usage directory.
[[ ! -e $legacy/grok.json && ! -e $legacy/packaged.json ]]
[[ ! -e $legacy/claude-one.json ]]
[[ -f $legacy/cursor.json && -f $legacy/claude.json ]]
# The cleanup is one-time: a later record there is left alone.
printf '%s\n' '{"id":"claude-one"}' >"$legacy/claude-one.json"
"${run[@]}" claude-one
[[ -f $legacy/claude-one.json ]]

cat >"$agents/omarchy-agent-usage-nonexec" <<'EOF'
#!/usr/bin/env bash
jq -n '{id:"nonexec",ready:true,limits:[]}'
EOF
reset_ran
set +e
"${run[@]}" nonexec >/dev/null 2>"$tmp/nonexec.stderr"
rc=$?
set -e
[[ $rc -eq 1 ]]
grep -q "ignoring non-executable collector" "$tmp/nonexec.stderr"
# A non-executable user collector still claims its id from the packaged one.
[[ ! -e $ran/nonexec ]]

cat >"$agents/omarchy-agent-usage-broken" <<'EOF'
#!/usr/bin/env bash
exit 9
EOF
chmod +x "$agents/omarchy-agent-usage-broken"
reset_ran
set +e
"${run[@]}" broken >/dev/null 2>"$tmp/broken.stderr"
rc=$?
set -e
[[ $rc -eq 1 ]]
grep -q "broken collector failed" "$tmp/broken.stderr"
# A failed user collector falls back to the packaged one, and only the
# requested id runs.
[[ -e $ran/broken && ! -e $ran/packaged ]]
jq -e '.id == "broken" and .packaged' "$usage/broken.json" >/dev/null

cat >"$agents/omarchy-agent-usage-wrong" <<'EOF'
#!/usr/bin/env bash
jq -n '{id:"grok",name:"Wrong id",ready:true,limits:[]}'
EOF
chmod +x "$agents/omarchy-agent-usage-wrong"
"${run[@]}" wrong
jq -e '.id == "wrong" and .name == "Wrong id"' "$usage/wrong.json" >/dev/null

cat >"$agents/omarchy-agent-usage-string" <<'EOF'
#!/usr/bin/env bash
printf '%s\n' '"ok"'
EOF
chmod +x "$agents/omarchy-agent-usage-string"
reset_ran
set +e
"${run[@]}" string >/dev/null 2>"$tmp/string.stderr"
rc=$?
set -e
[[ $rc -eq 1 ]]
grep -q "string collector failed" "$tmp/string.stderr"
jq -e '.id == "string" and .packaged' "$usage/string.json" >/dev/null

# A failing packaged collector fails the run and writes nothing.
cat >"$packaged/omarchy-agent-usage-failing" <<'EOF'
#!/usr/bin/env bash
exit 3
EOF
chmod +x "$packaged/omarchy-agent-usage-failing"
set +e
"${run[@]}" failing >/dev/null 2>"$tmp/failing.stderr"
rc=$?
set -e
[[ $rc -eq 1 ]]
[[ ! -f $usage/failing.json ]]
grep -q "failing collector failed" "$tmp/failing.stderr"
rm "$packaged/omarchy-agent-usage-failing"

mv "$agents/omarchy-agent-usage-broken" "$tmp/broken.disabled"
mv "$agents/omarchy-agent-usage-nonexec" "$tmp/nonexec.disabled"
mv "$agents/omarchy-agent-usage-wrong" "$tmp/wrong.disabled"
mv "$agents/omarchy-agent-usage-string" "$tmp/string.disabled"

mv "$tmp/profiles/one" "$tmp/profile-one.disabled"
mv "$tmp/profiles/two" "$tmp/profile-two.disabled"
reset_ran
set +e
"${run[@]}" >/dev/null 2>"$tmp/profile-failure.stderr"
rc=$?
set -e
[[ $rc -eq 1 ]]
[[ ! -f $usage/claude-one.json ]]
[[ ! -f $usage/claude-two.json ]]
# With every profile failing, the user claude collector is the fallback.
jq -e '.id == "claude"' "$usage/claude.json" >/dev/null
mv "$tmp/profile-one.disabled" "$tmp/profiles/one"
mv "$tmp/profile-two.disabled" "$tmp/profiles/two"
set +e
"${run[@]}" >/dev/null 2>"$tmp/profile-restored.stderr"
set -e
[[ ! -e $usage/claude.json ]]

mv "$usage/claude-one.json" "$tmp/claude-one.before"
mv "$usage/claude-two.json" "$tmp/claude-two.before"
"${run[@]}" claude-one
[[ -f $usage/claude-one.json ]]
[[ ! -f $usage/claude-two.json ]]

mv "$usage/claude-one.json" "$tmp/claude-one.selected"
reset_ran
"${run[@]}" claude
[[ -f $usage/claude-one.json ]]
[[ -f $usage/claude-two.json ]]
[[ ! -e $ran/claude && ! -e $ran/packaged ]]

mv "$usage/claude-one.json" "$tmp/claude-one.provider"
mv "$usage/claude-two.json" "$tmp/claude-two.provider"
reset_ran
"${run[@]}" --except claude
[[ -f $usage/claude-one.json ]]
[[ -f $usage/claude-two.json ]]
[[ -e $ran/packaged ]]

reset_ran
"${run[@]}" --except packaged
[[ ! -e $ran/packaged ]]

cp "$agents/accounts.json" "$tmp/accounts.good.json"
cat >"$agents/accounts.json" <<'EOF'
{"schemaVersion":1,"accounts":{"broken":"not an object"}}
EOF
mv "$usage/grok.json" "$tmp/grok.before-bad-config"
set +e
"${run[@]}" >/dev/null 2>"$tmp/bad-config.stderr"
rc=$?
set -e
[[ $rc -eq 1 ]]
[[ -f $usage/grok.json ]]
grep -q "account profile configuration failed" "$tmp/bad-config.stderr"
mv "$tmp/accounts.good.json" "$agents/accounts.json"

set +e
"${run[@]}" --forc >/dev/null 2>"$tmp/unknown.stderr"
rc=$?
set -e
[[ $rc -eq 2 ]]
grep -qx "run-usage-update: unknown option: --forc" "$tmp/unknown.stderr"

set +e
"${run[@]}" --except >/dev/null 2>"$tmp/except.stderr"
rc=$?
set -e
[[ $rc -eq 2 ]]
grep -qx "run-usage-update: --except needs an id" "$tmp/except.stderr"

echo "run usage update: pass"
