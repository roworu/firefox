# firefox-theme

Firefox with Tree Style Tab (TST) in the sidebar instead of horizontal tabs.

![a web page](screenshots/page.png)
![the new tab page](screenshots/newtab.png)

```sh
./install.sh [profile-dir]
```

Without a profile it updates the existing install (the one with `chrome/tst.css`) or asks which profile.
Needs `curl`, `jq` and `sudo`. Restart Firefox afterwards.
On Windows, from PowerShell as administrator: `powershell -ExecutionPolicy Bypass -File install.ps1 [-ProfileDir <dir>]`.

## What goes where

| File | Installed to | Why |
| --- | --- | --- |
| `userChrome.css` | `<profile>/chrome/` | firefox ui |
| `userContent.css` | `<profile>/chrome/` | web and about: pages |
| `tst.css` | `<profile>/chrome/` and `policies.json` | firefox can't style extension pages, TST reads it from its policy settings; the profile copy marks an install |
| `user-overrides.js`, `layout.json`, on kde `user-overrides-kde.js` | `<profile>/user.js` | appended to Betterfox and Smoothfox scrolling; the layout becomes `browser.uiCustomization.state` |
| `policies.json`, on kde `policies-kde.json` | `/etc/firefox/policies/` (linux), `Firefox.app/Contents/Resources/distribution/` (macos), `C:\Program Files\Mozilla Firefox\distribution\` (windows), the flatpak `systemconfig` extension | policies are per install; they install extensions and configure them |

Existing files except `user.js` get a `.bak` copy once. `user.js` is rebuilt every run for the latest Betterfox.
An existing `policies.json` is merged with `jq`: our policies replace theirs whole, others stay.

## Overrides

### user.js

[Betterfox](https://github.com/yokoffing/Betterfox) plus Smoothfox's natural smooth scrolling, then
`user-overrides.js`:

| Pref | Value | Why |
| --- | --- | --- |
| `toolkit.legacyUserProfileCustomizations.stylesheets` | `true` | load `userChrome.css` and `userContent.css` |
| `browser.compactmode.show` | `true` | allow compact density |
| `browser.uidensity` | `1` | compact density |
| `sidebar.visibility` | `"hide-launcher"` | no sidebar launcher strip |
| `mousewheel.default.delta_multiplier_y` | `200` | scroll distance per wheel step |
| `general.autoScroll` | `true` | middle click scrolling, off by default on linux |
| `media.hardware-video-decoding.force-enabled` | `true` | hardware video decoding, off on some gpus (nvidia needs `libva-nvidia-driver`) |
| `browser.search.suggest.enabled` | `true` | search suggestions, Betterfox turns them off |
| `ui.key.menuAccessKeyFocuses` | `false` | alt doesn't show the menubar |
| `browser.startup.page` | `3` | restore the previous session |
| `browser.tabs.closeWindowWithLastTab` | `false` | closing the last tab keeps the window |
| `browser.tabs.loadBookmarksInTabs` | `true` | bookmarks open in a new tab |
| `media.autoplay.default` | `5` | block all autoplay, also muted |
| `browser.newtabpage.activity-stream.showSearch` | `false` | no search box on the new tab |
| `browser.newtabpage.activity-stream.feeds.section.highlights` | `false` | no recent activity on the new tab |
| `browser.newtabpage.activity-stream.showWeather` | `false` | no weather on the new tab |
| `browser.newtabpage.activity-stream.feeds.weatherfeed` | `false` | don't fetch weather |
| `browser.ml.enable` | `false` | no ai features |
| `browser.ml.chat.enabled` | `false` | no ai chatbot |
| `browser.download.autohideButton` | `true` | downloads button only when needed |
| `extensions.unifiedExtensions.button.always_visible` | `true` | extensions button always on the toolbar |
| `browser.uiCustomization.state` | toolbar layout | from `layout.json` |

### policies.json

| Policy | Value |
| --- | --- |
| `ExtensionSettings` | installs the extensions below from AMO, buttons in the extensions menu (TST on the toolbar, see `layout.json`) |
| `PasswordManagerEnabled` | `false`, Bitwarden instead |
| `OfferToSaveLogins` | `false` |
| `AutofillAddressEnabled` | `false`, Bitwarden fills forms |
| `AutofillCreditCardEnabled` | `false` |
| `GenerativeAI` | all off |
| `UserMessaging` | no recommendations, onboarding, "More from Mozilla" or Firefox Labs |
| `FirefoxHome` | no sponsored top sites or stories |
| `DontCheckDefaultBrowser` | `true` |
| `NoDefaultBookmarks` | `true` |
| `DisableTelemetry` | `true`, locks Betterfox's prefs |
| `DisableFirefoxStudies` | `true` |
| `DisableFeedbackCommands` | `true`, no "Report broken site" and similar |
| `DisableFirefoxAccounts` | `true`, floccus syncs bookmarks |
| `SearchEngines` | `Default`: Google |

Extensions, (private) also run in private windows:

- Tree Style Tab (private)
- Bitwarden (private)
- uBlock Origin (private)
- floccus
- SponsorBlock
- Violentmonkey
- I still don't care about cookies

### KDE

When `XDG_CURRENT_DESKTOP` contains `KDE`, `install.sh` also adds:

- `user-overrides-kde.js`: `widget.use-xdg-desktop-portal.file-picker` and `.mime-handler` `1`, KDE's dialogs
  instead of GTK's
- `policies-kde.json`: Plasma Integration (`plasma-browser-integration@kde.org`), its button in the extensions menu
  through `layout.json`

Run `install.sh` as yourself, not with `sudo`, or the desktop isn't detected.

### Tree Style Tab settings

Locked through `policies.json`:

| Setting | Value |
| --- | --- |
| `style` | `"nova"` |
| `animation` | `false` |
| `autoCollapseExpandSubtreeOnAttach` | `false` |
| `autoCollapseExpandSubtreeOnSelect` | `false` |
| `autoCollapseExpandSubtreeOnSelectExceptActiveTabRemove` | `false` |
| `unfocusableCollapsedTab` | `false` |
| `expandNativeTabGroupByMemberTreeExpansion` | `false` |
| `skipCollapsedTabsForTabSwitchingShortcuts` | `true` |
| `maxTreeLevel` | `3` |
| `insertNewChildAt` | `3`, next to the last related tab |
| `chunkedUserStyleRules0`-`7` | `tst.css` |

### uBlock Origin filter lists

Replaces the selection: user filters, uBlock filters (ads, badware, privacy, unbreak, quick fixes), EasyList,
EasyPrivacy, URLhaus, Peter Lowe's list, uBlock Annoyances, EasyList Annoyances, EasyList Cookie and uBlock's
EasyList Cookie companion.

### userChrome.css

- no horizontal tabs, window buttons on the nav-bar, its empty space drags the window
- no sidebar header, outline or shadow; opaque sidebar color
- TST sidebar shrinks to favicon width (32px), 1px splitter with a 7px grab area
- hide back/forward, tracking protection, star, reader mode, zoom, page actions, search mode switcher, go button
  and the context menu's navigation row
- no line between toolbox and content
- bookmarks bar above the content area beside the sidebar, roomier items, no slide animation

### userContent.css

- new tab and home page in neutral system colors, only the pinned sites, centered

### tst.css

- tab bar in the toolbar color, 8px rounded flat tabs, active tab a shade darker, solid hover color
- thin close x with a round hover circle, thin plus on the new tab button
- no background overlay
- closebox only on hover, doesn't squeeze the sound button
- no "open a new tab as..." arrow, a line above the new tab button

## Development

Everything is in plain files: the css, `user-overrides.js`, `layout.json`, `policies.json` and the `*-kde` files.
`install.sh` applies them with `modules/`, which only define functions: `common.sh` shared setup, `profile.sh`
`pick_profile`, `css.sh` `install_css`, `userjs.sh` `install_userjs`, `policies.sh` `install_policies`, each with an
`uninstall_*` for `uninstall.sh`.
Every change goes through `install.sh` and a Firefox restart. Edit the repo, not the installed copies. Keep the
lists above in sync.

### Adding things

- **Extension:** copy an entry in `ExtensionSettings` in `policies.json`. The install url ends in the AMO slug, the
  id is in `about:support` > Add-ons or `manifest.json` (`browser_specific_settings.gecko.id`).
  `"private_browsing": true` runs it in private windows. Add `<id>-browser-action` (id lowercased, anything outside
  `[a-z0-9_-]` as `_`) to `unified-extensions-area` and `seen` in `layout.json`.
- **Pref:** add a `user_pref(...)` line to `user-overrides.js`, it replaces Betterfox's line for that pref.
- **Firefox policy:** add it to `policies.json`, checked against the installed schema:
  `unzip -p /usr/lib/firefox/browser/omni.ja modules/policies/policies-schema.json | jq '.properties.<Name>'`
  (ignore unzip's warning).
- **TST setting:** add it under `3rdparty.Extensions["treestyletab@piro.sakura.ne.jp"]` in `policies.json`. Keys
  are in TST's `common/common.js` (`configs`), numeric constants in `common/constants.js`:
  `unzip -p <profile>/extensions/treestyletab@piro.sakura.ne.jp.xpi common/common.js | grep -n '<key>'`.
  Misspelled keys are ignored silently, check TST's settings after a restart.
- **uBlock Origin list:** add its token (a key of `assets/assets.json` in uBO's xpi) to `filterLists` in
  `policies.json`. The array replaces uBO's whole selection, keep the defaults.
- **Other extensions' settings:** only with managed storage (`storage.managed` / `managed_storage` in its source),
  next to uBO's under `3rdparty`.

### Finding css to override

- **Firefox ui:** Browser Toolbox (`Ctrl+Alt+Shift+I`, needs `devtools.chrome.enabled` and
  `devtools.debugger.remote-enabled`). Firefox's css is in `browser/omni.ja` under
  `chrome/browser/skin/classic/browser/`.
- **TST sidebar:** `about:debugging` > This Firefox > Tree Style Tab > Inspect, select the sidebar document. Styles
  are in its xpi under `sidebar/styles/` (`base.css`, `nova/nova.css`). Prefer its variables (`--tab-surface-active`,
  `--tabbar-bg`, ...), set on the same elements the style sets them. Overrides need `!important`.
- `tst.css` goes to TST base64 encoded in 8 slots of 6144 chars, under about 36kb; `install.sh` stops if it doesn't
  fit.

### Testing

- `bash -n install.sh modules/*.sh`, `jq . policies.json layout.json`.
- Dry run: stub `curl` and `sudo` first in `PATH`, `HOME` at a temp dir, then `install.sh <temp-profile>`. The stub
  `curl` writes a fake `user.js` and a `Smoothfox.js` with a `NATURAL SMOOTH SCROLLING` section, the stub `sudo`
  copies `policies.json` somewhere to inspect.
- After a real install and restart: `about:policies` (errors for wrong policies), `about:support` (profile,
  extensions), `about:config` (prefs from `user.js` show as modified), TST options (settings and `tst.css`), uBO
  dashboard > Filter lists.
- Check light and dark themes, the sidebar color in `userChrome.css` is the only color set here.
