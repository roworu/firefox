#!/usr/bin/env bash
# sourced by install.sh and uninstall.sh, defines install_policies and uninstall_policies for firefox's policies.json

# sets $policies, they are per firefox install, not per profile, and need root
policies_path() {
  case $profile in
    "$HOME/Library/"*) policies=/Applications/Firefox.app/Contents/Resources/distribution/policies.json ;;
    # flatpak reads them from its systemconfig extension, mounted at /app/etc/firefox in the sandbox
    "$HOME/.var/app/"*) policies=/var/lib/flatpak/extension/org.mozilla.firefox.systemconfig/$(flatpak --default-arch)/stable/policies/policies.json ;;
    *) policies=/etc/firefox/policies/policies.json ;;
  esac
}

# the theme's policy files merged into one, in $tmp/base.json
build_base() {
  local base=("$src/policies.json")
  [[ -n $kde ]] && base+=("$src/policies-kde.json")
  jq -s 'reduce .[] as $p ({}; . * $p)' "${base[@]}" > "$tmp/base.json"
}

# writes policies.json with tst.css added to tst's settings, merged into firefox's policies
install_policies() {
  policies_path
  # tst stores its user style sheet base64 encoded, split into 6kb chunks over 8 slots, unused slots stay empty
  # on linux tst-linux.css is appended, the media query for it doesn't apply in tst's user styles
  local css=("$src/tst.css")
  [[ $profile != "$HOME/Library/"* ]] && css+=("$src/tst-linux.css")
  cat "${css[@]}" | base64 | tr -d '\n' | fold -w 6144 > "$tmp/chunks"
  [[ $(wc -l < "$tmp/chunks") -le 8 ]] || { echo "tst.css is too large for tree style tab" >&2; exit 1; }
  build_base
  jq --rawfile chunks "$tmp/chunks" '
    ($chunks | split("\n")) as $c
    | .policies["3rdparty"].Extensions["treestyletab@piro.sakura.ne.jp"]
        += (reduce range(8) as $i ({}; .["chunkedUserStyleRules\($i)"] = ($c[$i] // "")))' \
    "$tmp/base.json" > "$tmp/theme.json"

  if [[ -f $policies ]]; then
    # merge so other policies survive. each of our entries replaces its old one whole, a deep merge would keep
    # keys an earlier run wrote and this one dropped
    jq -s '.[1].policies as $t | .[0]
      | .policies += ($t | del(.ExtensionSettings, .["3rdparty"]))
      | .policies.ExtensionSettings += $t.ExtensionSettings
      | .policies["3rdparty"].Extensions += $t["3rdparty"].Extensions' \
      "$policies" "$tmp/theme.json" > "$tmp/policies.json"
  else
    cp "$tmp/theme.json" "$tmp/policies.json"
  fi
  echo "writing policies, extensions and their settings to $policies (needs sudo)"
  sudo mkdir -p "$(dirname "$policies")"
  [[ -f $policies && ! -f $policies.bak ]] && sudo cp "$policies" "$policies.bak"
  sudo cp "$tmp/policies.json" "$policies"
  sudo chmod 644 "$policies"
}

# puts the original policies.json back from the first backup, or deletes it if there was none
uninstall_policies() {
  policies_path
  echo "restoring $policies (needs sudo)"
  if [[ -f $policies.bak ]]; then sudo mv "$policies.bak" "$policies"; else sudo rm -f "$policies"; fi
}
