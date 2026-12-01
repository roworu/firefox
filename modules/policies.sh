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
  base64 < "$src/tst.css" | tr -d '\n' | fold -w 6144 > "$tmp/chunks"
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

# drops only the entries install_policies wrote, other policies stay
uninstall_policies() {
  policies_path
  [[ -f $policies ]] || return 0
  build_base
  jq -s '.[0].policies as $t | .[1]
    | .policies |= (
        reduce ($t | del(.ExtensionSettings, .["3rdparty"]) | keys[]) as $k (.; del(.[$k]))
        | reduce (($t.ExtensionSettings // {}) | keys[]) as $k (.; del(.ExtensionSettings[$k]))
        | reduce (($t["3rdparty"].Extensions // {}) | keys[]) as $k (.; del(.["3rdparty"].Extensions[$k]))
        | if .ExtensionSettings == {} then del(.ExtensionSettings) else . end
        | if .["3rdparty"].Extensions == {} then del(.["3rdparty"].Extensions) else . end
        | if .["3rdparty"] == {} then del(.["3rdparty"]) else . end)' \
    "$tmp/base.json" "$policies" > "$tmp/policies.json"
  echo "removing the theme's policies from $policies (needs sudo)"
  if [[ $(jq '.policies == {}' "$tmp/policies.json") == true ]]; then
    sudo rm -f "$policies" "$policies.bak"
  else
    sudo cp "$tmp/policies.json" "$policies"
    sudo chmod 644 "$policies"
  fi
}
