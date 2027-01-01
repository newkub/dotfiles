#!/usr/bin/env bash
# sys-info.sh — one-line CPU/RAM/disk summary for the prompt (compact format).
#   sys-info.sh --prompt  -> cache-backed (TTL 15s, background refresh)
#   sys-info.sh           -> fresh compute
# Output: "cpu 26%  mem 1.6/12G 87%  C:0.8G D:5.3G"
# Empty output => starship hides the module.

if [ "${1:-}" = "--prompt" ]; then
    . "$HOME/.config/starship/bin/lib-cache.sh"
    cache_get sysinfo 15 -- bash "$0"
    exit 0
fi

bin="$HOME/.config/starship/bin"

# free_G total_G used% — space-separated for easy parsing
read -r ramfree ramtot ramused < <(bun -e 'const os=require("os");const t=os.totalmem(),f=os.freemem();console.log(`${(f/1073741824).toFixed(1)} ${(t/1073741824).toFixed(0)} ${Math.round((1-f/t)*100)}`)' 2>/dev/null)
ramfree=${ramfree:-?}; ramtot=${ramtot:-?}; ramused=${ramused:-?}

# CPU load % via Windows CIM (slow ~300ms, but only runs on cache refresh)
cpu=$(powershell -NoProfile -Command "(Get-CimInstance Win32_Processor | Measure-Object -Property LoadPercentage -Average).Average" 2>/dev/null | tr -d ' \r\n')
case "$cpu" in ''|*[!0-9.]*) cpu="?" ;; esac

disk=$(bash "$bin/disk-info.sh" 2>/dev/null)

printf 'cpu %s%%  mem %s/%sG %s%%  %s' "$cpu" "$ramfree" "$ramtot" "$ramused" "$disk"
