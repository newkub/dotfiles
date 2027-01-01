#!/usr/bin/env bash
# git-row.sh — bottom-row git info: commit/push/dirty + change counts.
#   git-row.sh --prompt  -> cache-backed (TTL 5s, background refresh)
#   git-row.sh           -> fresh compute
# Output: "commit 35m ago · push 2h ago · dirty 1 · added 11 · modified 3 · ahead 2"
# Empty output => starship hides the module.

if [ "${1:-}" = "--prompt" ]; then
    git rev-parse --is-inside-work-tree >/dev/null 2>&1 || exit 0
    . "$HOME/.config/starship/bin/lib-cache.sh"
    cache_get "gitrow-$(key_hash "$PWD")" 5 -- bash "$0"
    exit 0
fi

bin="$HOME/.config/starship/bin"
parts=()

seg=$(bash "$bin/git-segment.sh" 2>/dev/null)
[[ -n $seg ]] && parts+=("$seg")

# porcelain v1: XY<space>path — count added(A/??) modified(M) deleted(D)
read -r added mod del <<< "$(git status --porcelain=v1 2>/dev/null | awk '
{
    l = substr($0, 1, 2)
    if (l == "??") { add++; next }
    x = substr(l, 1, 1); y = substr(l, 2, 1)
    if (x == "A" || y == "A") add++
    if (x == "M" || y == "M") mod++
    if (x == "D" || y == "D") del++
}
END { printf "%d %d %d", add+0, mod+0, del+0 }')"

esc=$'\033'
[ "${added:-0}" -gt 0 ] && parts+=("${esc}[1;32madded ${added}${esc}[0m")
[ "${mod:-0}" -gt 0 ]   && parts+=("${esc}[1;33mmodified ${mod}${esc}[0m")
[ "${del:-0}" -gt 0 ]   && parts+=("${esc}[1;31mdeleted ${del}${esc}[0m")

# ahead/behind vs upstream
ab=$(git rev-list --left-right --count '@{u}...HEAD' 2>/dev/null)
if [[ $ab =~ ^[0-9]+\ +[0-9]+$ ]]; then
    read -r behind ahead <<< "$ab"
    [ "$ahead" -gt 0 ]  && parts+=("${esc}[1;32mahead ${ahead}${esc}[0m")
    [ "$behind" -gt 0 ] && parts+=("${esc}[1;31mbehind ${behind}${esc}[0m")
fi

stash=$(git stash list 2>/dev/null | wc -l | tr -d ' ')
[ "${stash:-0}" -gt 0 ] && parts+=("${esc}[1;33mstashed ${stash}${esc}[0m")

(IFS=' · '; printf '%s' "${parts[*]}")
