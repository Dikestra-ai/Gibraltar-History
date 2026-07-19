claude_search() {
    [[ $# -eq 0 ]] && echo "Usage: claude_search <term1> [term2] [...]" && return 1

    local query_display=$(printf "'%s' " "$@" | sed 's/ $//')
    echo "Searching for ALL: $query_display"
    echo ""

    # Find files containing ALL search terms (AND logic)
    local files=$(grep -rl "$1" ~/.claude/projects --include="*.jsonl")
    shift
    for term in "$@"; do
        files=$(echo "$files" | xargs grep -l "$term" 2>/dev/null)
    done

    # Track seen sessions to avoid duplicates
    local -A seen_sessions

    # Use process substitution instead of pipe to avoid subshell
    while read -r file; do
        [[ -z "$file" ]] && continue

        # Extract SessionID and skip if already seen
        local session_id=$(grep '"sessionId"' "$file" | head -1 | jq -r '.sessionId' 2>/dev/null)
        [[ -z "$session_id" ]] && session_id=$(basename "$file" .jsonl)
        [[ -n "${seen_sessions[$session_id]}" ]] && continue
        seen_sessions[$session_id]=1

        echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

        # Get session name (prefer summary, fallback to first user message)
        local name=$(grep '"type":"summary"' "$file" | jq -r '.summary' 2>/dev/null | head -1)
        if [[ -z "$name" || "$name" == "null" ]]; then
            name=$(grep '"role":"user"' "$file" | head -1 | jq -r '.content[0].text' 2>/dev/null | cut -c1-60)
            [[ -z "$name" || "$name" == "null" ]] && name="(unnamed session)"
        fi
        echo "Name:      $name"

        # Get session metadata
        local metadata=$(grep '"sessionId"' "$file" | head -1 | jq -r '"SessionID: \(.sessionId)\nCWD:       \(.cwd)\nBranch:    \(.gitBranch // "")\nTimestamp: \(.timestamp)"' 2>/dev/null)
        [[ -n "$metadata" ]] && echo "$metadata" || echo "SessionID: $session_id"

        echo "File:      $file"
        echo ""
    done < <(echo "$files")
}