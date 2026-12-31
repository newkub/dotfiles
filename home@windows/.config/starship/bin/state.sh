#!/usr/bin/env bash
# state.sh — merged prompt state, fork-minimal warm path:
#   [git segment] [origin+unpushed] [cpu/ram/disk icons]
# Repo check and cache reads use pure bash builtins; heavy compute
# (git-segment.sh spawn, bun/df/git on refresh) only runs in background.

bin="$HOME/.config/starship/bin"
. "$bin/lib-cache.sh"
out=""

# walk-up .git check — pure bash, no git spawn
# NOTE: starship spawns bash with a Windows-style PWD (C:/...) — normalize first
root=$PWD
root=${root//\\//}
if [[ $root == ?:/* ]]; then root="/${root:0:1,,}${root:2}"; fi
in_repo=0
while [[ $root != "/" ]]; do
    if [[ -e $root/.git ]]; then in_repo=1; break; fi
    new=${root%/*}
    [[ -z $new || $new == "$root" ]] && break
    root=$new
done
[[ -e $root/.git ]] && in_repo=1

if [[ $in_repo = 1 ]]; then
    seg=$(bash "$bin/git-segment.sh" 2>/dev/null)
    [[ -n $seg ]] && out="${seg} "
    key="gitinfo-$(key_hash "$PWD")"
    cache_get "$key" 3 g -- bash "$bin/git-info.sh"
    [[ -n $g ]] && out+="$(printf '\033[1;33m%s\033[0m ' "$g")"
fi

cache_get sysinfo 15 s -- bash "$bin/sys-info.sh"
[[ -n $s ]] && out+="$(printf '\033[1;37m%s\033[0m ' "$s")"

printf '%s' "$out"
