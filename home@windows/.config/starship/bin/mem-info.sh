#!/usr/bin/env bash
# mem-info.sh — RAM usage summary, e.g. "RAM 3.3G free / 12G (28% used)"
# Empty output => starship hides the module.

bun -e 'const os=require("os");const t=os.totalmem(),f=os.freemem();console.log(`RAM ${(f/1073741824).toFixed(1)}G free / ${(t/1073741824).toFixed(0)}G (${Math.round((1-f/t)*100)}% used)`)' 2>/dev/null
