#!/usr/bin/env bash
# branches.sh — every local branch on one line; current branch highlighted.
#   branches.sh --prompt  -> cache-backed (TTL 10s, background refresh)
#   branches.sh           -> fresh compute
# Output: " main  dev  fix/x"  (active = bold green, rest = dim)
# Empty output => starship hides the module.

if [ "${1:-}" = "--prompt" ]; then
    git rev-parse --is-inside-work-tree >/dev/null 2>&1 || exit 0
    . "$HOME/.config/starship/bin/lib-cache.sh"
    cache_get "branches-$(key_hash "$PWD")" 10 -- bash "$0"
    exit 0
fi

git for-each-ref --format='%(refname:short)%09%(HEAD)' refs/heads 2>/dev/null | {
    out=""
    while IFS=$'\t' read -r name head; do
        [ -z "$name" ] && continue
        if [ "$head" = "*" ]; then
            out+="$(printf '\033[1;32m%s\033[0m ' "$name")"
        else
            out+="$(printf '\033[2m%s\033[0m ' "$name")"
        fi
    done
    printf '%s' "${out% }"
}
