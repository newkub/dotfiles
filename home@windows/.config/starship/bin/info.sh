#!/usr/bin/env bash
# info.sh — on-demand repo/package/system info for shell shortcuts.
# Usage: info.sh <log|unpushed|remote|release|pkgver|disk|mem|sys> [args]
set -u

die() { echo "info: $*" >&2; exit 1; }

repo_root() {
    git rev-parse --show-toplevel 2>/dev/null || die "not a git repository"
}

gh_owner_repo() {
    local url
    url=$(git remote get-url origin 2>/dev/null) || die "no 'origin' remote"
    printf '%s' "$url" | sed -E 's#.*github\.com[:/]##; s#\.git$##'
}

cmd_log() {
    local n=${1:-20}
    git log --oneline --graph --decorate -"$n"
}

cmd_unpushed() {
    git rev-list --count '@{u}..HEAD' >/dev/null 2>&1 || die "no upstream or not a repo"
    local n
    n=$(git rev-list --count '@{u}..HEAD')
    [ "$n" -eq 0 ] && { echo "nothing unpushed"; exit 0; }
    git log --oneline '@{u}..HEAD'
}

cmd_remote() {
    local url
    url=$(git remote get-url origin 2>/dev/null) || die "no 'origin' remote"
    printf '%s\n' "$url"
    printf '  -> %s\n' "$(printf '%s' "$url" | sed -E 's#^git@([^:]+):#\1/#; s#^https?://##; s#\.git$##')"
}

cmd_release() {
    repo_root >/dev/null
    local or
    or=$(gh_owner_repo) || die "origin is not a github.com remote"
    if gh release view -R "$or" --json tagName,name,publishedAt,url \
        --jq '"\(.tagName)  \(.name)\n  published: \(.publishedAt[:10])\n  \(.url)"' 2>/dev/null; then
        return 0
    fi
    local resp
    resp=$(curl -fsSL "https://api.github.com/repos/$or/releases/latest" 2>/dev/null) \
        || die "no releases found for $or (or repo is private — gh auth may be needed)"
    printf '%s' "$resp" | jq -r '"\(.tag_name)  \(.name // "")\n  published: \(.published_at[:10])\n  \(.html_url)"' \
        || die "could not parse release info for $or"
}

cmd_pkgver() {
    local root
    root=$(repo_root)
    cd "$root" || exit 1

    if [ -f package.json ]; then
        local name cur latest
        name=$(jq -r '.name // empty' package.json 2>/dev/null)
        [ -z "$name" ] && die "package.json has no name"
        cur=$(jq -r '.version // "?"' package.json)
        latest=$(npm view "$name" version 2>/dev/null) || die "npm lookup failed for $name"
        printf '%s: %s -> %s (npm)\n' "$name" "$cur" "$latest"
    elif [ -f Cargo.toml ]; then
        local name cur latest
        name=$(awk '/^\[package\]/{f=1;next} /^\[/{f=0} f&&/^name/{gsub(/"/,"",$3);print $3;exit}' Cargo.toml)
        [ -z "$name" ] && die "no [package] name in Cargo.toml"
        cur=$(awk '/^\[package\]/{f=1;next} /^\[/{f=0} f&&/^version/{gsub(/"/,"",$3);print $3;exit}' Cargo.toml)
        latest=$(curl -fsSL "https://crates.io/api/v1/crates/$name" 2>/dev/null \
            | jq -r '.crate.max_stable_version // .crate.max_version // empty')
        [ -z "$latest" ] && die "crates.io lookup failed for $name"
        printf '%s: %s -> %s (crates.io)\n' "$name" "${cur:-?}" "$latest"
    elif [ -f pubspec.yaml ]; then
        local name cur latest
        name=$(awk '/^name:/{gsub(/["'\'']/,"",$2);print $2;exit}' pubspec.yaml)
        cur=$(awk '/^version:/{gsub(/["'\'']/,"",$2);print $2;exit}' pubspec.yaml)
        [ -z "$name" ] && die "no name in pubspec.yaml"
        latest=$(curl -fsSL "https://pub.dev/api/packages/$name" 2>/dev/null | jq -r '.latest.version // empty')
        [ -z "$latest" ] && die "pub.dev lookup failed for $name"
        printf '%s: %s -> %s (pub.dev)\n' "$name" "${cur:-?}" "$latest"
    elif [ -f go.mod ]; then
        local mod latest enc
        mod=$(awk '/^module /{print $2;exit}' go.mod)
        [ -z "$mod" ] && die "no module line in go.mod"
        enc=$(printf '%s' "$mod" | sed -E 's/\([A-Z]\)/!\L\1/g')
        latest=$(curl -fsSL "https://proxy.golang.org/$enc/@latest" 2>/dev/null | jq -r '.Version // empty')
        [ -z "$latest" ] && die "proxy.golang.org lookup failed for $mod"
        printf '%s: -> %s (go)\n' "$mod" "$latest"
    elif [ -f pyproject.toml ] || [ -f setup.py ]; then
        local name cur latest
        name=$(awk -F'[= "]+' '/^name/{gsub(/"/,"",$3);print $3;exit}' pyproject.toml 2>/dev/null)
        [ -z "$name" ] && name=$(grep -oP 'name\s*=\s*["'\'']\K[^"'\'']+' setup.py 2>/dev/null | head -1)
        [ -z "$name" ] && die "could not detect python package name"
        cur=$(awk -F'[= "]+' '/^version/{gsub(/"/,"",$3);print $3;exit}' pyproject.toml 2>/dev/null)
        latest=$(curl -fsSL "https://pypi.org/pypi/$name/json" 2>/dev/null | jq -r '.info.version // empty')
        [ -z "$latest" ] && die "PyPI lookup failed for $name"
        printf '%s: %s -> %s (PyPI)\n' "$name" "${cur:-?}" "$latest"
    elif [ -f composer.json ]; then
        local name cur latest
        name=$(jq -r '.name // empty' composer.json 2>/dev/null)
        [ -z "$name" ] && die "composer.json has no name"
        cur=$(jq -r '.version // "?"' composer.json)
        latest=$(curl -fsSL "https://repo.packagist.org/p2/$name.json" 2>/dev/null \
            | jq -r --arg n "$name" '.packages[$n][0].version // empty')
        [ -z "$latest" ] && die "packagist lookup failed for $name"
        printf '%s: %s -> %s (packagist)\n' "$name" "$cur" "$latest"
    else
        die "no supported manifest found (package.json, Cargo.toml, pubspec.yaml, go.mod, pyproject.toml, composer.json)"
    fi
}

cmd_filehist() {
    repo_root >/dev/null
    local f=${1:-}
    [ -z "$f" ] && die "usage: info.sh filehist <file>"
    git log --oneline --graph --follow --decorate -20 -- "$f"
}

cmd_disk() {
    df -h 2>/dev/null | awk '
        NR > 1 {
            m = $6
            if (m == "/") d = "C"
            else if (m ~ /^\/[a-zA-Z]$/) d = toupper(substr(m, 2, 1))
            else next
            printf "%s: %s free / %s total (%s used)\n", d, $4, $2, $5
        }'
}

cmd_mem() {
    bun -e 'const os=require("os");const t=os.totalmem(),f=os.freemem();console.log(`RAM: ${(f/1073741824).toFixed(1)}G free / ${(t/1073741824).toFixed(0)}G total (${Math.round((1-f/t)*100)}% used)`)'
}

cmd_cpu() {
    local cpu
    cpu=$(powershell -NoProfile -Command "(Get-CimInstance Win32_Processor | Measure-Object -Property LoadPercentage -Average).Average" 2>/dev/null | tr -d ' \r\n')
    case "$cpu" in ''|*[!0-9.]*) cpu="?" ;; esac
    printf 'CPU: %s%%\n' "$cpu"
}

cmd_sys() {
    cmd_cpu
    cmd_mem
    cmd_disk
}

case "${1:-}" in
    log)      shift; cmd_log "$@" ;;
    unpushed) cmd_unpushed ;;
    remote)   cmd_remote ;;
    release)  cmd_release ;;
    pkgver)   cmd_pkgver ;;
    filehist) shift; cmd_filehist "$@" ;;
    disk)     cmd_disk ;;
    mem)      cmd_mem ;;
    cpu)      cmd_cpu ;;
    sys)      cmd_sys ;;
    *)        cat <<'USAGE'
info.sh — repo/package/system info

  glog [n]      git log graph (default 20)
  unpushed      commits not yet pushed
  remote        origin URL (raw + cleaned)
  rel           latest GitHub release
  pv            registry latest version (npm/crates/pub/go/pypi/packagist)
  fh <file>     file history (git log --follow)
  disk          free space per drive
  mem           RAM usage
  cpu           CPU load %
  sys           cpu + mem + disk

prompt shortcuts: ii (interactive picker), fh (pick file -> history)
USAGE
             ;;
esac
