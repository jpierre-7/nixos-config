# Stop hook: a desktop notification when Claude ends its turn waiting on you (a
# question, a choice, a command to run and report back), and none when it's
# simply done. Jev (TypeSafe) reads the last message; only "yes" (>= YES)
# notifies, so an unsure answer or a failed call stays quiet.
#
# Runs async (settings.json), so Claude never waits on it. Sends the last
# message to api.typesafe.ai. Each decision (with the message's first line) is
# logged to $XDG_STATE_HOME/claude-needs-you.jsonl.
# NEEDS_YOU_ANSWER=<0..1> skips the API (used by the needs-you check in flake.nix).

YES=0.7

input=$(cat)
message=$(jq -r '.last_assistant_message // ""' <<<"$input")
[ -n "$message" ] || exit 0

if [ -n "${NEEDS_YOU_ANSWER:-}" ]; then
  p=$NEEDS_YOU_ANSWER
else
  key=${TYPESAFE_API_KEY:-}
  if [ -z "$key" ] && [ -r /run/agenix/typesafe-api-key ]; then
    key=$(cat /run/agenix/typesafe-api-key)
  fi
  [ -n "$key" ] || exit 0
  # shortcut: only the last 4000 characters are sent; the ask is at the end of a
  # reply. Revisit if long replies bury their question earlier.
  request=$(jq -n --arg m "$(tail -c 4000 <<<"$message")" '{model: "jev-1.14.0", state: {claude_last_message: $m},
    questions: {waiting: {type: "noul",
      instructions: "Is Claude waiting for the user before it can go on?",
      criteria: {true: "The message asks the user a question, asks them to choose, approve or confirm something, or asks them to run something and report back, and the work stops until they do.",
                 false: "The work is finished or reported. Any next step it mentions is optional: the user can take it later or ignore it."}}}}')
  # Key and message go through a pipe and stdin, not curl's arguments, which any local process can read.
  if ! reply=$(curl -sS --fail-with-body --max-time 8 https://api.typesafe.ai/v1/systemone \
    -H @<(printf 'Authorization: Bearer %s\n' "$key") -H 'Content-Type: application/json' \
    --data-binary @- <<<"$request" 2>&1) ||
    ! p=$(jq -e '.answers.waiting.noul' <<<"$reply" 2>/dev/null); then
    echo "needs-you: Jev call failed, no notification: ${reply:0:200}" >&2
    exit 0
  fi
fi

waiting=$(jq -n --argjson p "$p" --argjson y "$YES" '$p >= $y')
dir=$(basename "$(jq -r '.cwd // "."' <<<"$input")")
first=$(grep -m1 . <<<"$message" | cut -c1-200)

log=${XDG_STATE_HOME:-$HOME/.local/state}/claude-needs-you.jsonl
mkdir -p "$(dirname "$log")"
jq -nc --arg d "$dir" --arg f "$first" --argjson p "$p" --argjson w "$waiting" \
  '{time: (now | todate), dir: $d, waiting: $p, notified: $w, first_line: $f}' >>"$log" || true

[ "$waiting" = true ] || exit 0
notify-send -a "Claude Code" -u critical "Claude needs you: $dir" "$(tail -c 300 <<<"$message")"
