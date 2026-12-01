#!/usr/bin/env bash
# Reset firefox to stock after install.sh: restores or deletes the css and policies.json, removes user.js and the prefs it set.
# usage: ./uninstall.sh [profile-dir], without one it updates an existing install or asks which profile
set -euo pipefail

for part in common profile css userjs policies; do
  # shellcheck source=/dev/null
  source "$(dirname "${BASH_SOURCE[0]}")/modules/$part.sh"
done

pick_profile "$@"
uninstall_css
uninstall_userjs
uninstall_policies

echo
echo "done, restart firefox. extensions the policy installed stay until you remove them in about:addons."
