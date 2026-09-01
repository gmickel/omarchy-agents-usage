#!/usr/bin/env bash
set -euo pipefail

root=$(cd "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
agents="$tmp/config/omarchy/agents"
usage="$tmp/state/omarchy/agents/usage"
packaged="$tmp/omarchy/bin"
mkdir -p "$agents" "$usage" "$packaged" "$tmp/profiles/one" "$tmp/profiles/two"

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

cat >"$packaged/omarchy-agent-usage-update" <<'EOF'
#!/usr/bin/env bash
printf '%s\n' "$@" >"$PACKAGED_ARGS_FILE"
EOF
chmod +x "$packaged/omarchy-agent-usage-update"

run=(env HOME="$tmp" XDG_CONFIG_HOME="$tmp/config" XDG_STATE_HOME="$tmp/state" OMARCHY_PATH="$tmp/omarchy" PACKAGED_ARGS_FILE="$tmp/packaged.args" bash "$root/collectors/run-usage-update")

printf '%s\n' '{"id":"claude","ready":true}' >"$usage/claude.json"
"${run[@]}" --limits-only
jq -e --arg profile "$tmp/profiles/one" '.id == "claude-one" and .profile == $profile and .flags == ["--limits-only"]' "$usage/claude-one.json" >/dev/null
jq -e --arg profile "$tmp/profiles/two" '.id == "claude-two" and .profile == $profile' "$usage/claude-two.json" >/dev/null
jq -e '.id == "grok"' "$usage/grok.json" >/dev/null
jq -e '.id == "shell"' "$usage/shell.json" >/dev/null
[[ ! -e $usage/claude.json ]]
grep -qx -- "--except" "$tmp/packaged.args"
grep -qx "claude" "$tmp/packaged.args"
grep -qx "claude-one" "$tmp/packaged.args"
grep -qx "claude-two" "$tmp/packaged.args"
grep -qx "grok" "$tmp/packaged.args"
grep -qx "shell" "$tmp/packaged.args"

cat >"$agents/omarchy-agent-usage-nonexec" <<'EOF'
#!/usr/bin/env bash
jq -n '{id:"nonexec",ready:true,limits:[]}'
EOF
set +e
"${run[@]}" nonexec >/dev/null 2>"$tmp/nonexec.stderr"
rc=$?
set -e
[[ $rc -eq 1 ]]
grep -q "ignoring non-executable collector" "$tmp/nonexec.stderr"
awk 'previous == "--except" && $0 == "nonexec" { found=1 } { previous=$0 } END { exit !found }' "$tmp/packaged.args"

cat >"$agents/omarchy-agent-usage-broken" <<'EOF'
#!/usr/bin/env bash
exit 9
EOF
chmod +x "$agents/omarchy-agent-usage-broken"
set +e
"${run[@]}" broken >/dev/null 2>"$tmp/broken.stderr"
rc=$?
set -e
[[ $rc -eq 1 ]]
grep -q "broken collector failed" "$tmp/broken.stderr"
grep -qx "broken" "$tmp/packaged.args"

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
set +e
"${run[@]}" string >/dev/null 2>"$tmp/string.stderr"
rc=$?
set -e
[[ $rc -eq 1 ]]
[[ ! -f $usage/string.json ]]
grep -q "string collector failed" "$tmp/string.stderr"
grep -qx "string" "$tmp/packaged.args"

mv "$agents/omarchy-agent-usage-broken" "$tmp/broken.disabled"
mv "$agents/omarchy-agent-usage-nonexec" "$tmp/nonexec.disabled"
mv "$agents/omarchy-agent-usage-wrong" "$tmp/wrong.disabled"
mv "$agents/omarchy-agent-usage-string" "$tmp/string.disabled"

mv "$tmp/profiles/one" "$tmp/profile-one.disabled"
mv "$tmp/profiles/two" "$tmp/profile-two.disabled"
set +e
"${run[@]}" >/dev/null 2>"$tmp/profile-failure.stderr"
rc=$?
set -e
[[ $rc -eq 1 ]]
[[ ! -f $usage/claude-one.json ]]
[[ ! -f $usage/claude-two.json ]]
! grep -qx "claude" "$tmp/packaged.args"
mv "$tmp/profile-one.disabled" "$tmp/profiles/one"
mv "$tmp/profile-two.disabled" "$tmp/profiles/two"
set +e
"${run[@]}" >/dev/null 2>"$tmp/profile-restored.stderr"
set -e

mv "$usage/claude-one.json" "$tmp/claude-one.before"
mv "$usage/claude-two.json" "$tmp/claude-two.before"
"${run[@]}" claude-one
[[ -f $usage/claude-one.json ]]
[[ ! -f $usage/claude-two.json ]]

mv "$usage/claude-one.json" "$tmp/claude-one.selected"
"${run[@]}" claude
[[ -f $usage/claude-one.json ]]
[[ -f $usage/claude-two.json ]]
grep -qx "claude" "$tmp/packaged.args"

mv "$usage/claude-one.json" "$tmp/claude-one.provider"
mv "$usage/claude-two.json" "$tmp/claude-two.provider"
"${run[@]}" --except claude
[[ -f $usage/claude-one.json ]]
[[ -f $usage/claude-two.json ]]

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
