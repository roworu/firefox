#!/usr/bin/env bash
# sourced first by install.sh and uninstall.sh, sets the shared variables and helpers

src=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
command -v jq > /dev/null || { echo "jq is needed" >&2; exit 1; }
# kde gets its own dialogs and plasma integration, from the *-kde files
[[ ${XDG_CURRENT_DESKTOP:-} == *KDE* ]] && kde=1 || kde=
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

# puts the original back from the first backup, or deletes the file if there was none
restore() {
  if [[ -f $1.bak ]]; then mv "$1.bak" "$1"; else rm -f "$1"; fi
}
