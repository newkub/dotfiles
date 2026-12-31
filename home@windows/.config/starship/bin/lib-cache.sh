#!/usr/bin/env bash
# lib-cache.sh — TTL cache with background refresh for prompt modules.
# Fork-free on the warm path (pure bash builtins only).
#
#   cache_get KEY TTL -- CMD [ARGS...]        -> prints cached text
#   cache_get KEY TTL VAR -- CMD [ARGS...]    -> stores into $VAR instead
#
# Prints/serves the cached text instantly. When stale it serves the previous
# value and refreshes in the background (prompt never blocks on bun/df/git).
# With no cache at all it emits nothing and computes in the background, so a
# cold prompt never blocks either; the next prompt serves the value.
# Cache file: ${XDG_CACHE_HOME:-~/.cache}/starship-prompt/state/KEY
#   line 1 = epoch seconds, remaining lines = output

cache_emit() { # text [var]
    if [[ -n ${2:-} ]]; then printf -v "$2" '%s' "$1"; else printf '%s' "$1"; fi
}

cache_get() {
    local key=$1 ttl=$2 var=""; shift 2
    if [[ ${1:-} != -- ]]; then var=$1; shift; fi
    [ "${1:-}" = "--" ] && shift
    local dir="${XDG_CACHE_HOME:-$HOME/.cache}/starship-prompt/state"
    local f="$dir/$key" now stamp text lock lstamp line
    now=${EPOCHSECONDS:-$(date +%s)}
    [[ -d $dir ]] || mkdir -p "$dir" 2>/dev/null
    stamp=0; text=""
    if [[ -f $f ]]; then
        {
            IFS= read -r stamp || stamp=0
            text=""
            while IFS= read -r line; do text+="$line"$'\n'; done
        } < "$f" 2>/dev/null
        text=${text%$'\n'}
        case "$stamp" in ''|*[!0-9]*) stamp=0 ;; esac
    fi
    # fresh enough -> serve instantly
    if [[ -n $text && $((now - stamp)) -lt $ttl ]]; then
        cache_emit "$text" "$var"; return 0
    fi
    # clear stale locks (>60s)
    lock="$f.lock"
    if [[ -e $lock ]]; then
        IFS= read -r lstamp < "$lock" 2>/dev/null || lstamp=0
        case "$lstamp" in ''|*[!0-9]*) lstamp=0 ;; esac
        (( now - lstamp > 60 )) && rm -f "$lock" 2>/dev/null
    fi
    # stale or missing -> serve old (may be empty), refresh in background
    if (set -o noclobber; printf '%s' "$now" > "$lock") 2>/dev/null; then
        (
            out=$("$@" 2>/dev/null)
            if [[ -n $out ]]; then
                { echo "${EPOCHSECONDS:-$(date +%s)}"; printf '%s\n' "$out"; } > "$f"
            fi
            rm -f "$lock"
        ) >/dev/null 2>&1 &
    fi
    cache_emit "$text" "$var"
}

# key_hash STR -> 8-hex-char FNV-1a (pure bash, no forks)
key_hash() {
    local s=${1,,} h=2166136261 i c
    for ((i = 0; i < ${#s}; i++)); do
        printf -v c '%d' "'${s:i:1}"
        h=$(((h ^ c) * 16777619 & 0xffffffff))
    done
    printf '%08x' "$h"
}
