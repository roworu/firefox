#!/usr/bin/env bash
# Install this theme into a firefox profile: copies the css, writes betterfox + user-overrides.js + layout.json
# to user.js, and policies.json (extensions, their settings and firefox policies) to firefox's policies.
# usage: ./install.sh [profile-dir], without one it updates an existing install or asks which profile
set -euo pipefail

for part in common profile css userjs policies; do
  # shellcheck source=/dev/null
  source "$(dirname "${BASH_SOURCE[0]}")/modules/$part.sh"
done

pick_profile "$@"
install_css
install_userjs
install_policies

echo
echo "done, restart firefox to load it."
