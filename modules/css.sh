#!/usr/bin/env bash
# sourced by install.sh and uninstall.sh, defines install_css and uninstall_css for the profile's chrome folder

css_files=(userChrome.css userContent.css tst.css)

install_css() {
  local f dst
  mkdir -p "$profile/chrome"
  for f in "${css_files[@]}"; do
    dst=$profile/chrome/$f
    [[ $src/$f -ef $dst ]] && continue
    # keep only the first backup, so a rerun can't replace the original with the theme
    [[ -f $dst && ! -f $dst.bak ]] && cp "$dst" "$dst.bak"
    cp "$src/$f" "$dst"
  done
}

uninstall_css() {
  local f
  for f in "${css_files[@]}"; do restore "$profile/chrome/$f"; done
}
