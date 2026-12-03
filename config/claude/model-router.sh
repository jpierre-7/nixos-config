# PreToolUse hook on Agent: picks a cheaper model for a subagent when the task
# is clearly easy. Jev (TypeSafe) answers three yes/no questions about the task;
# the table below turns them into a model. It only ever moves down from the
# parent's model, and leaves the call alone when any answer is unsure, when the
# call already names a model, or when the API can't be reached.
#
#   hard or risky (>= YES)                      -> unchanged (parent model)
#   not hard, not risky (< NO), lookup (>= YES) -> haiku
#   not hard, not risky (< NO)                  -> sonnet
#   anything else                               -> unchanged
#
# Sends the subagent's description and prompt to api.typesafe.ai. Each decision
# (without the prompt) is logged to $XDG_STATE_HOME/claude-model-router.jsonl.
# MODEL_ROUTER_ANSWERS='{"lookup":..,"hard":..,"risky":..}' skips the API
# (used by the model-router check in flake.nix).

YES=0.7
NO=0.3
# Built-in agents whose definitions don't pin a model. Plugin agents (pstack:*),
# forks (which ignore model) and the rest keep their own choice.
ROUTED='^(|general-purpose|claude|Explore|web-fetch)$'

input=$(cat)
type=$(jq -r '.tool_input.subagent_type // ""' <<<"$input")
if jq -e '.tool_input.model // empty' <<<"$input" >/dev/null || ! grep -qE "$ROUTED" <<<"$type"; then
  exit 0
fi

if [ -n "${MODEL_ROUTER_ANSWERS:-}" ]; then
  answers=$MODEL_ROUTER_ANSWERS
else
  key=${TYPESAFE_API_KEY:-}
  if [ -z "$key" ] && [ -r /run/agenix/typesafe-api-key ]; then
    key=$(cat /run/agenix/typesafe-api-key)
  fi
  [ -n "$key" ] || exit 0
  # shortcut: prompts are cut at 20k characters to stay under Jev's 32k-token
  # per-question limit; fine for subagent briefs, revisit if huge prompts appear.
  request=$(jq '{
    model: "jev-1.14.0",
    state: {task: {agent_type: (.tool_input.subagent_type // "general-purpose"),
                   description: .tool_input.description,
                   prompt: (.tool_input.prompt // "")[0:20000]}},
    questions: {
      lookup: {type: "noul",
        instructions: "Does this task only ask the agent to find, read or summarize information, without changing anything?",
        criteria: {true: "The agent searches, reads, lists, fetches a page or reports what it found. It writes no code and edits no files.",
                   false: "The agent must write, edit, build, run or commit something that changes files or state."}},
      hard: {type: "noul",
        instructions: "Does this task need careful reasoning to get right?",
        criteria: {true: "The agent must work out a design, find the cause of a bug, review code for subtle mistakes, or weigh trade-offs across several parts of a system.",
                   false: "The steps are spelled out or mechanical: a search, a lookup, a rename, a summary, or a small edit the prompt already describes."}},
      risky: {type: "noul",
        instructions: "Could a mistake in this task do damage that is hard to undo?",
        criteria: {true: "The agent handles secrets, deletes or migrates data, changes permissions, or pushes to a shared system.",
                   false: "A mistake stays local and is easy to see and undo, such as a wrong search result or a draft edit."}}
    }}' <<<"$input")
  # Key and prompt go through a pipe and stdin, not curl's arguments, which any local process can read.
  if ! reply=$(curl -sS --fail-with-body --max-time 8 https://api.typesafe.ai/v1/systemone \
    -H @<(printf 'Authorization: Bearer %s\n' "$key") -H 'Content-Type: application/json' \
    --data-binary @- <<<"$request" 2>&1) ||
    ! answers=$(jq -ce '.answers | {lookup: .lookup.noul, hard: .hard.noul, risky: .risky.noul}' <<<"$reply" 2>/dev/null); then
    # A failed call is not an answer: leave the model alone and say why.
    echo "model-router: Jev call failed, model unchanged: ${reply:0:200}" >&2
    exit 0
  fi
fi

model=$(jq -r --argjson y "$YES" --argjson n "$NO" '
  if .hard >= $y or .risky >= $y then ""
  elif .hard < $n and .risky < $n and .lookup >= $y then "haiku"
  elif .hard < $n and .risky < $n then "sonnet"
  else "" end' <<<"$answers")

log=${XDG_STATE_HOME:-$HOME/.local/state}/claude-model-router.jsonl
mkdir -p "$(dirname "$log")"
jq -nc --arg t "$type" --arg m "${model:-unchanged}" --argjson a "$answers" \
  --arg d "$(jq -r '.tool_input.description // ""' <<<"$input")" \
  '{time: (now | todate), type: $t, description: $d, answers: $a, model: $m}' >>"$log" || true

[ -n "$model" ] || exit 0
jq -n --argjson i "$input" --arg m "$model" --argjson a "$answers" '{hookSpecificOutput: {
  hookEventName: "PreToolUse",
  permissionDecision: "allow",
  permissionDecisionReason: "model-router: \($m) (lookup \($a.lookup * 100 | round)%, hard \($a.hard * 100 | round)%, risky \($a.risky * 100 | round)%)",
  updatedInput: ($i.tool_input + {model: $m})}}'
