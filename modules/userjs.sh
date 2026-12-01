#!/usr/bin/env bash
# sourced by install.sh and uninstall.sh, defines install_userjs and uninstall_userjs for the profile's user.js

# writes betterfox, smoothfox, user-overrides(-kde).js and the toolbar layout to user.js
install_userjs() {
  # betterfox's user.js is the base and gets replaced on every run, so it stays at the latest version
  local bf=https://raw.githubusercontent.com/yokoffing/Betterfox/main
  curl -fsSL -o "$tmp/user.js" "$bf/user.js" || { echo "could not download betterfox user.js" >&2; exit 1; }
  curl -fsSL -o "$tmp/Smoothfox.js" "$bf/Smoothfox.js" || { echo "could not download Smoothfox.js" >&2; exit 1; }
  # smoothfox lists every scrolling option uncommented, so take just the natural one
  awk '/OPTION: NATURAL SMOOTH SCROLLING/ { on = 1; next } on && /^\/\*{4}/ { exit } on && /^user_pref/' \
    "$tmp/Smoothfox.js" > "$tmp/smooth.js"
  [[ -s $tmp/smooth.js ]] || { echo "natural smooth scrolling section not found in Smoothfox.js" >&2; exit 1; }

  # the layout pref is the json as one escaped string
  echo "user_pref(\"browser.uiCustomization.state\", $(jq -c . "$src/layout.json" | jq -R .));" > "$tmp/layout.js"

  local overrides=("$src/user-overrides.js")
  [[ -n $kde ]] && overrides+=("$src/user-overrides-kde.js")

  # drop earlier lines for the prefs the theme sets, so its values win
  grep -ho '^user_pref("[^"]*",' "${overrides[@]}" "$tmp/layout.js" > "$tmp/ours"

  local js=$profile/user.js
  {
    { cat "$tmp/user.js"; echo; echo "// smoothfox: natural smooth scrolling"; cat "$tmp/smooth.js"; } \
      | grep -Fv -f "$tmp/ours" || true
    echo
    cat "${overrides[@]}" "$tmp/layout.js"
  } > "$js"
}

# firefox copies every user.js pref that differs from its default into prefs.js, so removing user.js alone
# leaves them set. drop those lines from prefs.js, then delete user.js
uninstall_userjs() {
  local js=$profile/user.js prefs=$profile/prefs.js
  if [[ -f $js && -f $prefs ]]; then
    pgrep -xi firefox > /dev/null && { echo "close firefox first, it rewrites prefs.js on exit" >&2; exit 1; }
    grep -ho '^user_pref("[^"]*",' "$js" > "$tmp/ours"
    [[ -f $prefs.bak ]] || cp "$prefs" "$prefs.bak"
    grep -Fv -f "$tmp/ours" "$prefs" > "$tmp/prefs.js" || true
    cp "$tmp/prefs.js" "$prefs"
  fi
  rm -f "$js"
}
