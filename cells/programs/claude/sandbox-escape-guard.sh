# Claude Code Bash PreToolUse hook. Reads JSON on stdin; never runs the command.
input=$(cat)

ask() {
  jq -nc --arg reason "$1" \
    '{hookSpecificOutput: {hookEventName: "PreToolUse", permissionDecision: "ask", permissionDecisionReason: $reason}}'
}

if [[ $(jq -r '.tool_input.dangerouslyDisableSandbox // false' <<<"$input") == true ]]; then
  ask "Runs outside the sandbox as your user. Filesystem and network protections do not apply. Approve only this invocation if needed."
  exit 0
fi

cmd=$(jq -er '.tool_input.command // ""' <<<"$input")

# Match command text, including within compound commands and absolute paths.
# This is a prompt heuristic, not a shell parser or a sandbox boundary.
ssh_re='(^|[^[:alnum:]_.-])ssh($|[^[:alnum:]_./-])'
rm_re='(^|[^[:alnum:]_.-])rm[[:space:]]+(-([[:alpha:]]+|-[[:alpha:]-]+)[[:space:]]+)*(-[[:alpha:]]*[rR][[:alpha:]]*|--recursive)($|[[:space:];&|()<>])'

if [[ $cmd =~ $ssh_re ]]; then
  ask "SSH requires confirmation."
elif [[ $cmd =~ $rm_re ]]; then
  ask "Recursive removal requires confirmation."
fi
