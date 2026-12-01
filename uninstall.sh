#!/usr/bin/env bash
# Remove what install.sh set up: restores or deletes the css and user.js, and takes the theme's entries out of policies.json.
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
echo "done, restart firefox. prefs already saved in prefs.js stay until reset in about:config."
