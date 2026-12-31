#!/usr/bin/env bash
# disk-info.sh — free space per fixed drive, e.g. "C:86M D:2.2G"
# Empty output => starship hides the module.

df -h 2>/dev/null | awk '
    NR > 1 {
        m = $6
        if (m == "/") d = "C"
        else if (m ~ /^\/[a-zA-Z]$/) d = toupper(substr(m, 2, 1))
        else next
        printf "%s:%s ", d, $4
    }
' | sed 's/ $//'
