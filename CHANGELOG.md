# Changelog

What changed in each version of Meander, newest first. Versions are the ones in `manifest.json`.

Meander's version is the Serpantinum release it is built on plus a port revision: `2.4.2-1` is the first Meander release on Serpantinum 2.4.2, `2.4.2-2` a Meander-only change on the same base, and `2.4.3-1` the first release after merging Serpantinum 2.4.3. `upstream.json` holds the exact upstream commit; `meander upstream` shows how far behind Serpantinum's latest release and master it is.

## 2.7.4-3 - 2026-12-26

### Added
- **presets**: a built-in "Default" preset that brings back the look of a first install: default bar and dock, the Omarchy theme's colours and wallpaper, no desktop widgets, the default lock screen layout. Language, avatar, location and screenshot folder stay
- **setup**: `meander-setup defaults` prints the settings a first install writes

## 2.7.4-2 - 2026-12-26

### Added
- **calendar**: the classic popout follows the Christmas preset like the dashboard does: garland, lights and snow, a Santa hat on the clock, and festive colours for today, the current hour and the month buttons

## 2.7.4-1 - 2026-12-26

Upstream base: Serpantinum v2.7.4 +76 commits (`d458d5e`), the whole interface (2.4.2-14 had only selected 2.5.1 changes). `docs/parity.md` lists what is left out.

### Added
- **bar**: new modules: microphone, screen time, privacy indicator and a dock inside the bar; new styles for most modules (workspaces morph and trace, focus prism, media ambient and mini, time pill, wave and circle volume); an accent colour per module; a choice of monitors
- **desktop widgets**: calendar, uptime, screen time, video and snake widgets; Material weather and user cards, cover music, compact GitHub, history graphs for CPU, RAM and temperature; duplicate button in the editor
- **wallpaper**: grid and gallery picker styles, a carousel that changes the wallpaper on a schedule, Wallhaven search, more transitions
- **lock screen**: selectable unlock animations, adjustable blur, more editor tools
- **launcher**: grid layout and a tab with open windows
- **presets**: save, import and export the whole setup; browse and install Serpantinum's community presets
- **notifications**: Material and Christmas card styles, timeouts per urgency
- **theme**: light and dark switch for Matugen and Material, a Christmas look for every surface
- **screenshot**: screen colour picker
- **cli**: timer, stopwatch and pomodoro commands, `--help` on every command
- **settings**: better search, Weather, Presets and Styles pages, What's New after an update
- **languages**: Bangla, Croatian and Serbian Cyrillic

### Changed
- **bar**: one layout serves all four edges; upstream's performance work is in (panels load when first opened and are dropped again when idle)
- **bluetooth**: upstream's pairing prompts are available but off, since Omarchy has its own agent
- **updates**: Settings shows when an update is out and runs `meander update` in a terminal; upstream's in-place updater is not used
- **privacy**: upstream's daily telemetry ping is not included

## 2.4.2-14 - 2026-11-13

Upstream base: Serpantinum v2.4.2 +10 commits (`246061b`), plus the UI from Serpantinum 2.5.1 up to `8814d910` listed below (selected commits, not the whole release; `docs/parity.md` lists what was left out).

### Added
- **dashboard**: the calendar is now Serpantinum 2.5's dashboard attached to the bar: spring reveal, a curved scrolling hourly strip on the current hour, a larger animated sun arc and a liquid glass day selection that slides between forecast days. Omarchy's clock, weather and world clock hotkeys open it
- **dashboard**: keyboard navigation: h j k l move the focus ring (the arrows still flip the month and weather day), Tab walks the controls, Enter or Space clicks, Ctrl+Tab goes to the next panel; opened from the keyboard (`meander keys open calendar`) it holds the keyboard
- **settings**: General -> Calendar picks the dashboard (default) or the classic calendar popout
- **surfaces**: attached surfaces are drawn as one shape: the bar, dashboard, launcher, clipboard, dock, tray menus, OSD, music popout and quick actions merge with smooth fillets, and liquid glass and blur run across the joins
- **animations**: spring reveal for the launcher, clipboard, dock, tray menu and side music popout
- **tray**: the menu glides between tray icons, submenus animate open and closed and slide as one panel between siblings
- **desktop widgets**: Timer, Stopwatch and Pomodoro widgets, desk clock and system monitor presets (three per row), a font option for the text widget; the widget editor is split into modules (`widgets/redactor/`) and previews no longer take keyboard input
- **notifications**: illustrated weather and government warning cards with a Weather settings tab and a quiet hours range slider, using Omarchy's weather location
- **notifications**: illustrated battery cards; Omarchy's own low battery warning shows as the low battery card
- **lyrics**: "hide text" hides all lyrics status text
- **bar**: the visualiser has an "Only while playing" option (Settings > Bar > Modules > Visualizer): it hides and releases cava unless a player is playing

### Changed
- **settings**: the time format setting moved from the time widget card to General
- **backend**: `meander-core notify` sends notifications (Serpantinum's `serpantinum-core notify`) through `notify-send`

### Fixed
- **bar**: the centred clock stays at the screen centre when the system panel opens; no binding loop in the left face
- **tray**: menu separators collapse, submenus are pixel aligned without a seam, and attached submenus stay inside their parent's side
- **music**: the audio toggle stays on the same line as its label
- **settings**: clicked sidebar items no longer keep a faint hover highlight until their group collapses
- **bar**: no warning from third-party bar widgets about a function Omarchy removed

## 2.4.2-13 - 2026-11-08

Upstream base: unchanged (Serpantinum v2.4.2 +10 commits, `246061b`).

### Added
- **quick actions**: the edge sidebar opens from the keyboard: `meander quick toggle [tab]`, `meander quick open [tab]`, `meander quick close` (IPC `meander.floating open/toggle/close`; tab is draw, system, timer, notes or calculator). It opens expanded on the focused monitor and keeps the keyboard until Escape, instead of hiding when the pointer is away; `keybinds.lua` binds SUPER + ALT + I
- **keyboard navigation**: the expanded quick actions page has the focus ring: arrows or h j k l move it over the page's controls, Enter or Space clicks, Ctrl+Tab switches tabs (Tab still does), typing anything else hides it. The Timer keeps its arrows for setting the time while idle; h j k l move the ring there

### Changed
- **quick actions**: while expanded, the arrows move the focus ring instead of stepping through tabs; in the small sidebar they still step tabs

## 2.4.2-12 - 2026-11-08

Upstream base: unchanged (Serpantinum v2.4.2 +10 commits, `246061b`).

### Added
- **keyboard navigation**: holding Enter or Space on a press-and-hold control acts like holding the mouse button: hold-to-confirm buttons (lock screen power, wellbeing, network, About) charge while the key is down and drain when it is let go early, holding on a dock app enters edit mode, holding on a note selects it; a short press is still a click

### Changed
- **bar**: larger tray icons

### Fixed
- **keyboard navigation**: the focus ring glides smoothly to the next control, following it while it moves (the network bubbles, cards scaling on hover) instead of lagging behind and jumping into place; its corners and colour blend along the way, and it no longer glides in from a stale spot after a page change or after using the mouse
- **keyboard navigation**: the focus ring goes around the bar's media art and title instead of over them

## 2.4.2-11 - 2026-11-08

Upstream base: unchanged (Serpantinum v2.4.2 +10 commits, `246061b`).

### Added
- **notifications**: the sidebar keeps your notification history, as Omarchy does: a notification stays after its app withdraws it, it expires or its popup is closed, and the history survives a shell restart (`~/.local/state/meander/notifications/history.json`, the newest 100 from the last 24 hours, as Omarchy keeps them). Notifications Omarchy recorded before Meander took over show there too
- **notifications**: the icon slot follows Omarchy's own notifications: the sender's picture (cropped, rounded), else the app's icon from the icon theme or its desktop entry (one-colour icons tinted with the text colour), else an `omarchy-glyph` hint, using Omarchy's own icon logic

### Changed
- **notifications**: Omarchy's `dismissOne` / `dismissAll` close popups into the history instead of erasing it; `clear` empties it
- **theme**: Pure black keeps the theme's hue in its card and panel surfaces instead of flat greys, so popups and sidebar cards match the theme

## 2.4.2-10 - 2026-11-08

Upstream base: unchanged (Serpantinum v2.4.2 +10 commits, `246061b`).

### Changed
- **keyboard navigation**: the focus ring follows each corner of the control (a switch segment rounded only on its outer side gets that shape), and on a coloured fill (accent bar pills, the selected segment, the charged battery pill) it sits inside in the control's own icon colour instead of the accent

### Fixed
- **keyboard navigation**: the ring no longer spills over the edge of the pill a control sits in (the media module); it moves inside the control when the outer ring would not fit
- **bar**: a third-party widget left without its plugin service (Daymark) opens its plugin's panel when clicked or activated from the keyboard, and keyboard navigation stops on it instead of skipping from the tray to the network

## 2.4.2-9 - 2026-11-08

Upstream base: unchanged (Serpantinum v2.4.2 +10 commits, `246061b`).

### Added
- **bar**: third-party Omarchy bar widgets (`bar-widget` plugins such as Superwhisper) can sit on Meander's bar. Each enabled one is listed in Settings -> Bar and placed like any module; its icon matches Meander's, its panel opens next to the bar, panel hotkeys open it, and only one panel or Meander popout is open at a time. Widgets that need their own plugin service (Daymark) show as unavailable, as on any replacement bar

## 2.4.2-8 - 2026-11-08

Upstream base: unchanged (Serpantinum v2.4.2 +10 commits, `246061b`).

### Added
- **launcher**: typing `:` lists Omarchy's command menu; Enter runs a row, steps into a submenu, or opens Omarchy's menu for its provider lists (fonts, kernels, languages)
- **bar**: an "Omarchy menu" button for the bar Menu (Settings → Bar → Menu → Buttons) that toggles Omarchy's command menu

### Changed
- **location**: weather, sun times and night light use Omarchy's weather location (`omarchy-weather-location`) instead of an IP lookup; setting a place or auto detect in Settings writes it back to Omarchy, so Omarchy's weather panel follows
- **windows**: no focus border by default (`meander.lua` `borderSize = 0`)

### Fixed
- **calendar**: the arrow keys flip the month or weather day again while the keyboard cursor is shown; the cursor moves with h j k l there
- **keyboard**: the focus ring fits scaled controls (the calendar's hour cards) and their corners
- **launcher**: Nerd glyph icons are drawn in the icon font and centred

## 2.4.2-7 - 2026-11-08

Upstream base: unchanged (Serpantinum v2.4.2 +10 commits, `246061b`).

### Fixed
- **wallpapers**: after a theme switch the wallpaper picker could keep showing the previous theme's backgrounds (same number of files, or same file names such as `omarchy.webp`); like Omarchy's own picker it now rescans on every open and every theme switch, and tells files apart by size and time, not only by name
- **background**: the lock screen, blur and Settings previews kept the old theme's wallpaper when the new theme's background had the same path; Meander now follows the image itself and picks up a theme switch right away
- **network**: SUPER+CTRL+N and SUPER+CTRL+B open the Wi-Fi or Bluetooth tab they ask for, and switch tabs instead of closing the panel when it already shows the other one

## 2.4.2-6 - 2026-11-08

Upstream base: unchanged (Serpantinum v2.4.2 +10 commits, `246061b`).

### Changed
- **background**: Omarchy's own background draws the desktop again; `meander enable` no longer takes it over and gives back an earlier handover. The wallpaper picker applies through `omarchy-theme-bg-set` (one image on every monitor, Omarchy's transition), and the lock screen, blur and previews follow Omarchy's current background

### Fixed
- **engines**: Meander took over every desktop engine once the shell finished loading, whatever `shell.json` said (Omarchy's plugin registry only answers for Meander itself); ownership now follows `shell.json`

## 2.4.2-5 - 2026-11-08

Upstream base: unchanged (Serpantinum v2.4.2 +10 commits, `246061b`).

### Added
- **hyprland**: `meander.lua` draws a thin 1px border on the focused window in the shell's accent (the keyboard ring's colour), following theme changes live; unfocused windows stay borderless

### Changed
- **wallpapers, themes**: Enter applies and closes the picker (an online wallpaper closes once downloaded and applied); a click, or Space in the theme picker, still applies and keeps it open

## 2.4.2-4 - 2026-11-07

Upstream base: unchanged (Serpantinum v2.4.2 +10 commits, `246061b`).

### Added
- **keyboard**: the tray menu, the dock's app menu (Menu on an app) and the side bar's music card take the keyboard when opened from bar or dock focus: arrows move, Enter picks, Escape closes

### Changed
- **settings**: Enter steps into the page with the same keyboard cursor as the popouts, so every control is reachable (sliders, switches, time selectors, file pickers, preset and wallpaper tiles); Escape steps back to the tab list
- **wallpapers**: the keyboard cursor stays out of the carousel, which takes its own keys (its ring sat on one card while Enter applied another)

### Fixed
- **settings**: Escape always closed Settings; it now clears or closes the search and leaves the page first
- **calendar**: Left/Right always flipped the month or weather view, so the keyboard cursor could only move up and down; while the cursor is shown they move it
- **music**: equalizer bands changed from the keyboard moved but were never applied

## 2.4.2-3 - 2026-11-07

Upstream base: unchanged (Serpantinum v2.4.2 +10 commits, `246061b`).

### Fixed
- **wallpapers, themes**: the picker cards' slanted edges were stair-stepped; the carousels now draw antialiased
- **shell**: rounded corners on masked images (album art, music popup, widgets, clipboard, notification screenshots, Settings previews, avatar, intro) were jagged; they are smooth now

## 2.4.2-2 - 2026-11-07

Upstream base: unchanged (Serpantinum v2.4.2 +10 commits, `246061b`).

### Added
- **keyboard**: full keyboard mode for every popout: arrows or h/j/k/l move to the nearest control, Tab walks them in reading order, Enter/Space clicks, Menu/Shift+F10 right-clicks, Left/Right change a slider, Ctrl+Tab goes to the next popout. An accent focus ring follows the cursor; moving the mouse hides it
- **keyboard**: bar focus (`meander keys bar`, SUPER + CTRL + 0 in `keybinds.lua`) and dock focus (`meander keys dock`, Ctrl+Tab from the bar): drive the bar or dock from the keyboard; a module that opens a popout hands the keyboard to it, Escape gives it back
- **keyboard**: `meander keys open <panel>` opens a popout with the cursor already on
- **keyboard**: Settings shows a focus ring on the focused control, and Enter steps into a page's controls
- **themes**: a theme picker (`meander msg toggle themes`, SUPER + ALT + P in `keybinds.lua`, optional rebinds of Omarchy's theme keys): Omarchy's themes in the wallpaper picker's carousel, with each theme's palette, search, and apply on Enter or click

### Fixed
- **buttons**: Enter on a focused button did nothing (the click handler got no mouse event and threw)
- **settings**: its Ctrl+Tab, Ctrl+K and Ctrl+Q shortcuts stayed active while Settings was closed, taking those keys from the other popouts

## 2.4.2-1 - 2026-11-07

Upstream base: Serpantinum v2.4.2 +10 commits (`246061b`), master at the time.

First release: Serpantinum 2.4.2 ported to Omarchy as the `meander.bar` bar plugin. See [docs/parity.md](docs/parity.md) for the module-by-module comparison.

### Added
- **shell**: Serpantinum's whole desktop inside the Omarchy shell -- bar and morphing popouts, quick settings, music with lyrics and equalizer, notification centre, launcher, clipboard, dock, desktop widgets and their editor, lock screen and its editor, wallpaper engine, screenshot and recording overlay, floating quick actions, digital wellbeing, blue light filter, settings in 23 languages
- **theme**: an "Omarchy" colour preset, the default, that follows the current Omarchy theme live; Serpantinum's palettes and Matugen stay available
- **theme**: a "Material" preset: a Material 3 scheme generated from the Omarchy accent (as in Omacale), following theme switches and the theme's light/dark mode, with nine scheme variants (Tonal spot, Vibrant, Expressive, Fidelity, Content, Neutral, Monochrome, Rainbow, Fruit salad) under Settings > Theme > Appearance > Material scheme
- **theme**: Pure black background (Settings > Theme > Appearance): black panels with any dark palette, for OLED screens
- **omarchy**: Meander answers Omarchy's own `lock`, `osd`, `notifications`, `background` and `omarchy.dock` IPC, so `omarchy system lock`, the idle lock, the brightness keys, `omarchy toggle notification silencing`, `omarchy theme set` and `omarchy theme bg next` all reach it
- **omarchy**: Omarchy's panel hotkeys (SUPER + CTRL + A/B/W/...) open Meander's popouts, and SUPER + SHIFT + SPACE hides its bar
- **installer**: `./install.sh` installs the missing packages, the plugin, its commands and Omarchy-tuned settings, and makes Meander the bar; `meander enable / disable / switch / status / doctor / update / uninstall`. Every change to `shell.json` is recorded and undone exactly
- **meander-core**: system usage, brightness, keyboard locks, monitors, screen time, launcher ranking and file search, and the clipboard over Omarchy's history, with the same commands and output as Serpantinum's Rust core
- **meander-gamma**: the blue light filter and its sunrise/sunset schedule on Omarchy's hyprsunset
- **meander-audio**: equalizer, balance, mono, channel swap and dynamic range modes on PipeWire's filter-chain
- **keybinds**: optional `keybinds.lua` (keys free in a stock Omarchy)
- **look'n'feel**: optional `meander.lua`, Serpantinum's own Hyprland styling: borderless windows, 4/6px gaps (the distance Meander's popouts keep from the edge), light blur, no shadow, a wider resize edge, its springy pop-in animations, and no compositor fade on Meander's self-animating surfaces. Window corners follow Meander's corner radius (radius + 2, so the default 10 gives upstream's 12) and change live when you change it in Settings
- **startup**: a small service entry starts the notification server before the rest of the bar has loaded, so `omarchy restart shell` usually finds notifications ready (it waits only 2s; with Meander's size it still misses the window now and then)
- **brand**: Meander name and logo
- **versioning**: versions follow upstream (`<serpantinum version>-<port revision>`), `upstream.json` records the base commit, and `meander upstream [--log]` reports how far behind Serpantinum's release and master Meander is

### Changed
- **IPC**: every Meander IPC target is namespaced `meander.*`
- **power**: logout, reboot and shutdown go through `omarchy-system`; suspend and hibernate honour Omarchy's guards
- **lock**: authenticates with Omarchy's PAM services (`omarchy-lock-password`, `omarchy-lock-fingerprint`)
- **idle**: Omarchy's idle service is in charge; Meander's idle engine is opt-in
- **app theming**: off by default (Omarchy themes apps); opt in per app under Settings > Theme > App theming
- **dock**: starts with your Omarchy terminal, browser and file manager
- **launcher**: runs `>` commands in Omarchy's terminal (`xdg-terminal-exec`)
- **first launch**: starts from the current Omarchy background
- **battery**: low-battery warnings stay Omarchy's (`omarchy.batteryAlerts` turns Meander's back on)

### Fixed (upstream bugs)
- **wallpapers**: thumbnailing no longer converts `.webp` wallpapers to `.jpg` and deletes the originals
- **wallpapers**: the thumbnailer reads the wallpaper folder setting instead of always using `~/Pictures/Wallpapers`
- **bar**: the focus-mode launcher button opens the launcher
- **intro**: the tutorial's `meander open/close <panel>` steps work

### Removed
- Niri, Sway and Mango configs, NixOS modules, packaging, website, install telemetry, the Ski file manager installer, the EasyEffects migration, and the SF Pro, SF Mono and TT Commons Pro fonts (not redistributable)
