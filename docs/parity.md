# Parity with Serpantinum

Meander 2.7.4-1 against Serpantinum 2.7.4 (+76 commits, `d458d5e`), module by module. Run `meander upstream --log` to see what upstream has added since. The whole of upstream's UI is merged; what is left out is listed under "Not carried over".

- **Same**: upstream's code and UI, unchanged apart from the rename.
- **Omarchy**: same UI, backed by Omarchy instead of upstream's own service.
- **Shim**: same UI and the same command line, served by Meander's own small
  script where Omarchy has nothing (`meander-core`, `meander-gamma`,
  `meander-audio`).

## Shell modules (`src/quickshell/`)

| Module | Status | Notes |
|---|---|---|
| Bar (`bar/`, top or side, every face: all styles of workspaces, clock, media, info, weather, tray, keyboard, Wi-Fi, Bluetooth, volume, microphone, privacy, battery, system monitor, wellbeing, visualiser, focus, dock) | Same | Hidden by `omarchy toggle bar`; tells the host its edge and size. Tray icons are 22px (compact 20) with tighter side padding, so the pill keeps its width (upstream 16/15). The visualiser has an extra "Only while playing" toggle (`bar.visOnlyWhilePlaying`, default off): it hides the module and releases cava unless an MPRIS player is playing, after a 2.5 s grace period |
| Popouts (`Main.qml`: network, volume, settings, wallpaper, music, notifications, quick settings) | Same | Also opened by Omarchy's panel hotkeys (`summonBarWidget`). Network: Wi-Fi and Bluetooth share the popout, so its hotkeys (SUPER+CTRL+N/B) and bar buttons switch to the other tab instead of closing, and close only from their own tab (`isBarWidgetOpen` checks the tab; upstream compared with the tab it opened on, so after a tab change inside the popout the other button closed it). A tab asked for wins over the remembered one in `network/mode` |
| Settings app (`guide/`, every tab) | Same | Theme tab gains the "Omarchy" preset (default). Sidebar hover: only the item the pointer entered last shows the hover fill (`GuideSidebar.hotArea`); upstream keeps the fill on every clicked item until its group collapses, since Qt stops sending them hover-leave after a click |
| Theme presets, Matugen, fonts, opacity, blur, liquid glass | Same | + "Omarchy" preset from the live `colors.toml`, + "Material" preset (M3 scheme from the Omarchy accent, 9 variants, from Omacale), + Pure black background |
| App theming (`apptheme.py`, 50 apps) | Same, opt-in | Default list empty: Omarchy themes apps itself |
| Launcher (apps, files, emoji, calculator, converter, web search) | Same | Ranking and file search from `meander-core` + `:` lists the Omarchy menu (`omarchy/OmarchyMenu.qml`: Omarchy's own `MenuModel.js` from `$OMARCHY_PATH`, its menu files, catalog and guard batch); Enter runs a row, steps into a submenu (`:Setup › `), or opens Omarchy's menu for provider lists (fonts, kernels, languages). Row icons drawn in the icon font and centred on their ink (upstream used the text font, which put Nerd glyphs 1-3px off-centre once SF Pro was gone) |
| Clipboard | Omarchy | Omarchy's clipboard history; pins kept by Meander |
| Notifications (server, popups, centre, types, sounds) | Same, handed over | Runs once `omarchy.notifications` is off; answers Omarchy's `notifications` IPC (DND, dismiss, act, history; `dismissOne`/`dismissAll` close popups into the history, as Omarchy's do). The centre keeps closed notifications (upstream dropped one as it closed) and persists them in `~/.local/state/meander/notifications/history.json` with Omarchy's retention (100 rows, 24 h); Omarchy's own `history.json` is read in once, so notifications from before the handover show too. The icon slot follows Omarchy's toast (sender picture, theme icon, desktop entry, `omarchy-glyph`; symbolic icons tinted); upstream drew only the app icon |
| OSD (volume, mic, brightness, caps/num lock, airplane) | Same, handed over | Answers Omarchy's `osd show` (brightness keys); other Omarchy OSD messages become a short notification |
| Polkit agent | Same, handed over | Runs once `omarchy.polkit` is off |
| Lock screen + lock layout editor | Same, handed over | Reached through Omarchy's `lock` IPC; PAM service `omarchy-lock-password` / `omarchy-lock-fingerprint` |
| Idle (`idle/`) | Same, opt-in | Omarchy's idle service is in charge by default (upstream defaulted to on) |
| Dock + app picker + menus | Same, handed over | Default apps: your Omarchy terminal, browser, file manager |
| Desktop widgets + widget editor (clock, weather, music, usage, notes, GitHub, image, video, text, user, uptime, calendar, wellbeing, timer, battery, visualiser) | Same | |
| Wallpaper engine (images, video, transitions, carousel) + picker (classic, grid and gallery styles; local, favourites, history, colour filter, web search) | Omarchy-backed | Omarchy's background plugin draws the desktop (Meander's engine runs only if `omarchy.background` is handed over by hand); the picker applies with `omarchy-theme-bg-set` (all monitors, Omarchy's transition, so per-monitor picks and Meander's transition styles don't apply); Meander mirrors the current image for lock screen, blur and previews (keyed by path + inode/size/mtime, as Omarchy's own picker keys thumbnails: a theme switch puts a new copy at the same path, and many themes ship `omarchy.webp`); picker folder is the current theme's backgrounds, rescanned on every open and theme switch like `omarchy-theme-bg-switcher` (the user's `~/.config/omarchy/backgrounds/<theme>` that Omarchy's picker also lists is not shown) |
| Screenshot / recording overlay (region, window, screen, edit, OCR, QR, audio) | Same | |
| Floating quick actions (calculator, notes, timer, draw, system usage) | Same + keyboard open | Also opened from the keyboard: `meander quick toggle`, `open [tab]`, `close` (IPC `meander.floating open/toggle/close`, tab = number or draw/system/timer/notes/calculator) on the focused monitor, expanded, holding the keyboard (Exclusive) and skipping the pointer hide timer until Escape (Escape shrinks, a second closes; no peek left behind). Upstream opens it only from the screen edges (plus `showNotes`/`showSystemUsage`). `keybinds.lua`: SUPER+ALT+I. Expanded, a page has the keyboard cursor (KeyNav): arrows or h j k l move a ring over its controls, Enter/Space click, Ctrl+Tab switches tabs (Tab still does); typing anything else hides the ring. Upstream stepped tabs with the arrows while expanded too; here the arrows step tabs only in the small sidebar. A page that uses the arrows itself (Timer while idle) keeps them, and h j k l move the ring |
| Digital wellbeing (day/week/month, heatmap, limits, overlay) | Shim | `meander-core screentime` (SQLite, Hyprland events) |
| First launch intro + tutorial | Same | Starts from Omarchy's background; `meander open/close` now routed |
| Weather, calendar (bar-attached `calendar/Dashboard.qml`, `DashboardController`) | Same | Omarchy's clock, weather and elsewhen panel hotkeys open the dashboard; `isBarWidgetOpen` asks `DashboardController.isVisible`. Meander only: Settings -> General -> Calendar = "Classic popout" (`calendar.style: "classic"`, `DashboardController.classic`) opens the 2.4 popout instead (`calendar/ClassicCalendarPopup.qml`, `calendar-classic` in `WindowRegistry.js`), with the dashboard's Christmas decorations while they are on; both have the keyboard cursor |
| Weather and government warnings (`WeatherAlerts`, `GovAlerts`, illustrated cards) | Same + shim | Location is Omarchy's (`Location.qml`); sent with `meander-core notify` (`notify-send`) in place of `serpantinum-core notify` |
| Battery cards (`notifications/types/Battery.qml`) | Same + Omarchy | Omarchy's own low-battery warning (`omarchy-battery-low`, icon `battery-caution`) is shown as the `battery-kind-low` card (`NotificationManager`) |
| Location | Omarchy-backed | Omarchy's `omarchy-weather-location` (`~/.local/state/omarchy/settings/weather.json`, else `geo.omarchy.org`) instead of upstream's IP lookup; `general.location` is a cache of it, re-resolved when the file changes. Manual coordinates and "auto detect" in Settings write to Omarchy, so Omarchy's weather panel follows. Upstream's IP providers only as a fallback |
| Media (MPRIS, lyrics, art, visualiser) | Same | |
| Translations (every upstream language, Bangla included) | Same | |
| Settings presets, community presets | Same | Meander only: a built-in "Default" preset (`assets/presets/default.json`, `"reset": true`) that replaces the settings with what a first install writes (`meander-setup defaults`), clears the desktop widgets, resets the lock layout and goes back to the theme's background; language, avatar, location and screenshot folder stay. The store is Serpantinum's own (`serpantinum.dev`), so its presets install here; links open in Serpantinum if that is installed too |
| Bluetooth pairing prompts | Shim, off by default | `scripts/core/bluetooth_agent.py`; Omarchy runs its own pairing agent, turn this one on in Settings > General |
| What's New popup, update card | Same UI | Update checks and `meander update` in a terminal replace upstream's in-place self-updater |
| Theme picker (`themes` popout) | Meander only | Omarchy themes in the wallpaper picker's carousel (same cards, skew, motion, top bar); rows from `omarchy-theme-switcher --print-rows`, palettes from each `colors.toml` (`meander-core themes`), applied with `omarchy-theme-set` |
| Bar Menu button "Omarchy menu" (`left` face, `bar.menuItems` id `omarchy`) | Meander only | Omarchy logo (Omarchy's icon font) that toggles Omarchy's command menu (`omarchy-menu toggle`, the `omarchy.menu` plugin stays loaded under Meander); off unless added in Settings → Bar → Menu → Buttons |
| Third-party Omarchy bar widgets (`kind: bar-widget` plugins) | Meander only | Every enabled third-party widget in the host's bar widget registry becomes a bar module (`omarchy/PluginWidgets.qml`, id = plugin id in lower case) placed from Meander's `bar.modules` and listed in Settings -> Bar. `bar/faces/plugin/PluginFace.qml` builds it as the stock bar does: Omarchy's `PluginBarApi` as `bar`, settings from the manifest defaults + its shell.json `bar.layout` entry, scaled to Meander's icon size in a tray-like pill. Its KeyboardPanel/PopupCard opens past Meander's bar (`barSizeFor`), one popout at a time with Meander's own, panel hotkeys reach it (`summonBarWidget`). Omarchy gives a replacement bar no plugin services, so a widget that needs its own service (Daymark) shows as unavailable and disables its own button, as on any replacement bar; while nothing in such a widget takes clicks, the face toggles the plugin's panel through the entry facade's own `toggle` (pointer and keyboard navigation). Its `shell` entry exists only while it is also in shell.json `bar.layout`. First-party widgets are not hosted (Meander has its own module for each) |
| Keyboard navigation (popouts, calendar dashboard, bar focus, dock focus, quick actions pages) | Meander only | Upstream is pointer-only. A cursor over each surface's controls (arrows/hjkl spatial, Tab reading order, Enter click, Enter/Space held = mouse press and hold (FillButton charges while held: lock power, wellbeing, network, about; dock app enters edit mode; a note is selected), Menu right click, sliders on arrows, Ctrl+Tab between panels); Settings keeps upstream's tab keys; Enter steps into the page with the same cursor, Escape steps out (upstream's Escape handling never ran: the popout window's Escape Shortcut closed Settings first). Popout Shortcuts on arrows (calendar) yield while the cursor is shown; upstream's Tab stays in music, volume, network, wallpapers. Hover cards (tray menu, dock app menu, side music card) take the keyboard when opened from bar or dock focus. Music EQ bands moved from the keyboard are applied (upstream applied on mouse release only) |

## Native helpers

| Upstream | Meander | Difference |
|---|---|---|
| `serpantinum-core` (Rust daemon) | `meander-core` (bash + stdlib Python) | Same commands and JSON (since 2.7.4 also `watch history/network/clipboard`, `lyrics`, `presets`, notification actions). Caps/Num Lock are polled from `/sys/class/leds` (upstream read `/dev/input`). No `org.freedesktop.ScreenSaver` server: app idle inhibitors are Omarchy's idle service's job. Sway/Niri/Mango feeds are no-ops (Omarchy is Hyprland) |
| `serpantinum-gamma` (Wayland gamma daemon) | `meander-gamma` → `hyprsunset` | Shares Omarchy's night light state. Temperature only, applied to all outputs (no per-output values, brightness, gamma or inversion) |
| `serpantinum-audio` (PipeWire processor) | `meander-audio` → PipeWire filter-chain | 10-band EQ, balance, visualizer frames through cava, mono, swap; dynamics via swh-plugins' SC4 compressor. The dynamic EQ switch is accepted but has no effect yet. Changes restart the chain (a short gap), upstream updated live |
| `serpantinumd` (launcher daemon) | — | The Omarchy shell is the process; the bar starts the screen-time tracker |
| `serpantinum` CLI | `meander` CLI | Same commands; IPC goes through `omarchy-shell`; `kill` = `disable`, `restart` restarts the Omarchy shell; adds `enable`, `disable`, `switch`, `status`, `doctor`, `update`, `uninstall`, `open/close/toggle` |
| Power scripts (systemd/loginctl/...) | `omarchy-system logout/reboot/shutdown` | Omarchy's guards for suspend and hibernate |

## Not carried over

- Niri, Sway and Mango configs, NixOS modules, AUR/Fedora/Void packaging, the
  website, install and daily telemetry (with its settings row), the in-place self-updater engine and the Ski file manager installer: Omarchy is
  Arch + Hyprland, and Omarchy ships its own file manager.
- SF Pro, SF Mono and TT Commons Pro fonts (not redistributable).
- The EasyEffects migration, which disabled EasyEffects' autostart.

## Upstream bugs fixed on the way

- `ClickButton`/`IconButton` Enter called their MouseArea's `clicked({button})`; the
  object arrives as null, so the handler threw and Enter did nothing.
- Settings' shortcuts (Ctrl+Tab, Ctrl+K, Ctrl+Q) stayed live while it was hidden in
  the popout cache, colliding with other popouts' keys.
- Rounded image masks (`MultiEffect` with `maskEnabled`) used the default
  `maskThresholdMin: 0`, a hard step that made every masked corner jagged; each
  rounded mask now sets `maskThresholdMin: 0.5` + `maskSpreadAtMin: 1.0` (the
  transition-shader masks in `WallpaperEngine`/`TransitionTile` keep theirs).
- The wallpaper picker's skewed cards had stair-stepped slanted edges (the mask
  effect's quad gets no antialiasing under the shear); the carousel `ListView`
  (and the theme picker's) renders into a 4x multisampled layer.

- Wallpaper thumbnailing converted `.webp` sources to `.jpg` and deleted the
  originals in the wallpaper folder (it would have deleted Omarchy theme files).
- The thumbnailer ignored the `wallpaperDir` setting (read an unset `$srcdir`).
- The focus-mode bar's launcher button sent `applauncher`, which nothing handled.
- The intro tutorial ran `meander open/close <panel>`, which the CLI didn't route.

## Checked for 2.7.4-1

The live Omarchy shell starts with it (bar and What's New shown). The rest was
checked in an isolated headless session (Sway, no sound server), not on the live
desktop: every popout, all settings pages, every desktop widget, every bar
module style, the four bar edges, the wallpaper picker styles, launcher grid,
Omarchy menu, Material preset, Christmas decorations, the lock screen's look and the lock layout editor.
Not exercised: unlocking, recording, OCR/QR, the Bluetooth pairing agent,
notification action buttons, EQ sound and anything Hyprland specific
(workspaces, monitors, `meander keys bar/dock` on a real session).

## Verified on a live Omarchy (2.4.2-1)

Bar, quick settings, volume, calendar + weather, music + equalizer, network,
wallpaper picker, settings (welcome, theme, wellbeing), launcher, clipboard,
notifications (server + popup), OSD from `omarchy-osd`, polkit dialog, screenshot
overlay, widget and lock layout editors, theme switch Jade Horse → Gruvbox → back,
EQ sink on and off, enable/disable round trip of `shell.json` (the same JSON
afterwards, list order included), `meander-core` commands, screen-time tracking.

Not exercised live: an actual lock/unlock (needs the user's password),
recording, OCR/QR, EQ dynamics (swh-plugins not installed), Matugen app theming
(matugen not installed).
