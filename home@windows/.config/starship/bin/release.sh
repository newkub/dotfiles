#!/usr/bin/env bash
# release.sh — latest GitHub release tag for the origin repo.
#   release.sh --prompt  -> cache-backed (TTL 300s, background refresh)
#   release.sh           -> fresh compute
# Output: "release v1.2.3"  (empty => starship hides the module)

if [ "${1:-}" = "--prompt" ]; then
    git rev-parse --is-inside-work-tree >/dev/null 2>&1 || exit 0
    . "$HOME/.config/starship/bin/lib-cache.sh"
    cache_get "release-$(key_hash "$PWD")" 300 -- bash "$0"
    exit 0
fi

remote=$(git remote get-url origin 2>/dev/null) || exit 0
or=$(printf '%s' "$remote" | sed -E 's#.*github\.com[:/]##; s#\.git$##')
[ -n "$or" ] || exit 0

tag=$(gh release view -R "$or" --json tagName --jq '.tagName' 2>/dev/null)
if [ -z "$tag" ]; then
    tag=$(curl -fsSL --max-time 5 "https://api.github.com/repos/$or/releases/latest" 2>/dev/null \
        | jq -r '.tag_name // empty' 2>/dev/null)
fi

[ -n "$tag" ] && printf 'release %s' "$tag"
