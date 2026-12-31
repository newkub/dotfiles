#!/usr/bin/env bash
# sys-info.sh — one-line CPU/RAM/disk summary for the prompt (icon format).
#   sys-info.sh --prompt  -> cache-backed (TTL 15s, background refresh)
#   sys-info.sh           -> fresh compute
# Output: " 12%  2.2G free/12G (81%)  C:0 D:1.6G"
# Empty output => starship hides the module.

if [ "${1:-}" = "--prompt" ]; then
    . "$HOME/.config/starship/bin/lib-cache.sh"
    cache_get sysinfo 15 -- bash "$0"
    exit 0
fi

bin="$HOME/.config/starship/bin"

ram=$(bun -e 'const os=require("os");const t=os.totalmem(),f=os.freemem();console.log(`${(f/1073741824).toFixed(1)}G free/${(t/1073741824).toFixed(0)}G (${Math.round((1-f/t)*100)}%)`)' 2>/dev/null)

# CPU load % via Windows CIM (slow ~300ms, but only runs on cache refresh)
cpu=$(powershell -NoProfile -Command "(Get-CimInstance Win32_Processor | Measure-Object -Property LoadPercentage -Average).Average" 2>/dev/null | tr -d ' \r\n')
case "$cpu" in ''|*[!0-9.]*) cpu="?" ;; esac

disk=$(bash "$bin/disk-info.sh" 2>/dev/null)

printf 'cpu %s%%  ram %s  disk %s' "$cpu" "$ram" "$disk"
