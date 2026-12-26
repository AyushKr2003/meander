#!/usr/bin/env python3
"""meander-core presets: the settings presets.

    presets MODE PRESETS_DIR WIDGETS_DIR [PRESET_PATH] [JSON]

    list     the presets in PRESETS_DIR, oldest first, each with its file name as id
    save     write JSON (plus the layouts in WIDGETS_DIR/*/layout.json) to PRESET_PATH
    widgets  replace the widgets snapshot of PRESET_PATH with JSON (prints nothing)
    delete   remove PRESET_PATH and the screenshots it uses

Every mode but `widgets` ends by listing.

A preset with "reset": true (the built-in Default) holds no settings of its
own: listing it fills in what a first install writes (`meander-setup defaults`)
and a background of the current Omarchy theme.
"""
import json
import os
import subprocess
import sys

LAYERS = ("bar", "dock", "widgets", "lockscreen", "lockpanel")
BACKGROUNDS = (".jpg", ".jpeg", ".png", ".gif", ".bmp", ".webp", ".mp4", ".m4v", ".mov", ".webm", ".mkv", ".avi")


class Failure(Exception):
    pass


def load(path):
    try:
        with open(path, encoding="utf-8") as f:
            return json.load(f)
    except (OSError, ValueError):
        return None


def parse(text):
    try:
        return json.loads(text)
    except ValueError as e:
        raise Failure("invalid JSON: %s" % e)


def names(folder, suffix):
    try:
        return sorted(n for n in os.listdir(folder) if not n.startswith(".") and n.endswith(suffix))
    except OSError:
        return []


def layouts(folder):
    out = {}
    for name in names(folder, ""):
        layout = load(os.path.join(folder, name, "layout.json"))
        if isinstance(layout, list):
            out[name] = layout
    return out


def snapshot_files(path):
    preset = load(path)
    snapshot = preset.get("snapshot") if isinstance(preset, dict) else None
    if not isinstance(snapshot, dict):
        return set()
    files = (snapshot[k].get("file") for k in LAYERS if isinstance(snapshot.get(k), dict))
    return {os.path.basename(f) for f in files if isinstance(f, str) and os.path.basename(f)}


def remove(paths):
    for p in paths:
        try:
            os.remove(p)
        except FileNotFoundError:
            pass


def write(folder, path, value):
    os.makedirs(folder, exist_ok=True)
    with open(path + ".tmp", "w", encoding="utf-8") as f:
        json.dump(value, f, ensure_ascii=False, indent=2)
        f.write("\n")
    os.replace(path + ".tmp", path)


def created(preset):
    v = preset.get("created")
    return v if isinstance(v, (int, float)) and not isinstance(v, bool) else 0


def theme_background():
    """The background shown now if the theme's own, else the theme's first (as omarchy-theme-bg-next)."""
    state = os.path.join(os.environ.get("XDG_STATE_HOME") or os.path.expanduser("~/.local/state"), "omarchy/current")
    config = os.environ.get("XDG_CONFIG_HOME") or os.path.expanduser("~/.config")
    try:
        with open(os.path.join(state, "theme.name"), encoding="utf-8") as f:
            theme = f.read().strip()
    except OSError:
        theme = ""
    files = []
    for folder in (os.path.join(config, "omarchy/backgrounds", theme) if theme else "", os.path.join(state, "theme/backgrounds")):
        files += [os.path.join(folder, n) for n in (names(folder, "") if folder else [])
                  if n.lower().endswith(BACKGROUNDS)]
    current = os.path.realpath(os.path.join(state, "background"))
    return next((f for f in files if os.path.realpath(f) == current), min(files, default=""))


def first_install(preset):
    setup = os.path.join(os.path.dirname(os.path.realpath(__file__)), "../../../bin/meander-setup")
    try:
        out = subprocess.run([setup, "defaults"], capture_output=True, text=True, timeout=20, check=True).stdout
        settings = json.loads(out)
    except (OSError, ValueError, subprocess.SubprocessError) as e:
        print("meander-core: no first-install settings: %s" % e, file=sys.stderr)
        return None
    return dict(preset, settings=settings, wallpaperFile=theme_background())


def listing(folder):
    out = []
    for name in names(folder, ".json"):
        preset = load(os.path.join(folder, name))
        if isinstance(preset, dict) and isinstance(preset.get("settings"), dict):
            if preset.get("reset") is True:
                preset = first_install(preset)
                if preset is None:
                    continue
            preset["id"] = name[:-len(".json")]
            out.append(preset)
    return sorted(out, key=created)


def main(argv):
    if len(argv) < 3:
        print(__doc__, file=sys.stderr)
        return 2
    mode, folder, widgets = argv[:3]
    path = argv[3] if len(argv) > 3 else None
    text = argv[4] if len(argv) > 4 else None
    if mode in ("save", "widgets") and (path is None or text is None):
        raise Failure("%s needs PRESET_PATH and JSON" % mode)
    if mode == "save":
        payload = parse(text)
        if not isinstance(payload, dict):
            raise Failure("the preset is not a JSON object")
        payload["widgets"] = layouts(widgets)
        old = snapshot_files(path)
        write(folder, path, payload)
        remove(os.path.join(folder, n) for n in old - snapshot_files(path))
    elif mode == "widgets":
        preset = load(path)
        if not isinstance(preset, dict):
            raise Failure("%s is not a JSON object" % path)
        if isinstance(preset.get("snapshot"), dict):
            preset["snapshot"]["widgets"] = parse(text)
            write(folder, path, preset)
        return 0
    elif mode == "delete":
        if path is None:
            raise Failure("delete needs PRESET_PATH")
        remove(os.path.join(folder, n) for n in snapshot_files(path))
        remove([path])
    elif mode != "list":
        raise Failure("unknown presets mode: %s" % mode)
    print(json.dumps(listing(folder), ensure_ascii=False))
    return 0


if __name__ == "__main__":
    try:
        sys.exit(main(sys.argv[1:]))
    except (Failure, OSError) as e:
        print("meander-core: %s" % e, file=sys.stderr)
        sys.exit(1)
