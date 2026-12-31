#!/usr/bin/env bash
# git-info.sh — remote URL + unpushed commit list.
#   git-info.sh --prompt  -> cache-backed (TTL 3s, background refresh)
#   git-info.sh           -> fresh compute
# Empty output => starship hides the module.

if [ "${1:-}" = "--prompt" ]; then
    git rev-parse --is-inside-work-tree >/dev/null 2>&1 || exit 0
    . "$HOME/.config/starship/bin/lib-cache.sh"
    key="gitinfo-$(pwd -P | md5sum | cut -c1-10)"
    cache_get "$key" 3 -- bash "$0"
    exit 0
fi

out=""

remote=$(git remote get-url origin 2>/dev/null)
if [ -n "$remote" ]; then
    r=$(printf '%s' "$remote" | sed -E 's#^git@([^:]+):#\1/#; s#^https?://##; s#\.git$##')
    out="origin $r"
fi

unpushed=$(git log --format='%h %s' --max-count=10 '@{u}..HEAD' 2>/dev/null \
    | awk 'BEGIN{ORS=""} NR>1{print " | "} {print}')
if [ -n "$unpushed" ]; then
    if [ -n "$out" ]; then out="$out · "; fi
    out="${out}unpushed $unpushed"
fi

[ -n "$out" ] && printf '%s' "$out"
