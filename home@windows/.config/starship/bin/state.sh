#!/usr/bin/env bash
# state.sh — merged prompt state, fork-minimal warm path:
#   row1: [release] · [branches]
# Repo check and cache reads use pure bash builtins; heavy compute
# (git-segment.sh spawn, bun/df/git on refresh) only runs in background.

bin="$HOME/.config/starship/bin"
. "$bin/lib-cache.sh"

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

row1=""
add_part() { # text -> append with " · " separator
    [[ -n $1 ]] || return 0
    if [[ -n $row1 ]]; then row1+=" · "; fi
    row1+="$1"
}

if [[ $in_repo = 1 ]]; then
    cache_get "release-$(key_hash "$PWD")" 300 rel -- bash "$bin/release.sh"
    [[ -n $rel ]] && add_part "$(printf '\033[1;32m%s\033[0m' "$rel")"
    cache_get "branches-$(key_hash "$PWD")" 10 br -- bash "$bin/branches.sh"
    add_part "$br"
fi

printf '%s' "$row1"
