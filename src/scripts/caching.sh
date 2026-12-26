#!/usr/bin/env bash

declare -F qs_ensure_cache >/dev/null && return 0

if [ -z "${MEANDER_DIR:-}" ]; then
    _src_path="${BASH_SOURCE[0]}"
    if [[ "$_src_path" == /* && ! -L "$_src_path" ]]; then
        _script_dir="${_src_path%/*}"
        export MEANDER_DIR="${_script_dir%/*}"
    else
        _script_dir="$(dirname "$(realpath "$_src_path")")"
        export MEANDER_DIR="${_script_dir%/*}"
    fi
    unset _src_path _script_dir
fi

export QS_DIR="$MEANDER_DIR/quickshell"
# Meander runs inside the Omarchy shell (one Quickshell process), so every IPC
# call goes to that process. omarchy-shell finds it (display, OMARCHY_PATH) and
# answers over the shell's own socket; qs ipc is its fallback.
export MAIN_QML="${OMARCHY_PATH:-/usr/share/omarchy}/shell"
meander_ipc() {
    if command -v omarchy-shell >/dev/null 2>&1; then
        omarchy-shell -q "$@"
    else
        quickshell -p "$MAIN_QML" ipc call "$@" >/dev/null 2>&1
    fi
}
export IPC_SOCKET="${XDG_RUNTIME_DIR:-/tmp}/meander.sock"

export QS_CACHE_DIR="${XDG_CACHE_HOME:-$HOME/.cache}/meander"
export QS_STATE_DIR="${XDG_STATE_HOME:-$HOME/.local/state}/meander"
export QS_RUN_DIR="${QS_RUN_DIR:-${XDG_RUNTIME_DIR:-/tmp}/meander}"
export QS_LOG_DIR="${QS_LOG_DIR:-$QS_RUN_DIR/logs}"
export QS_SETTINGS="${XDG_CONFIG_HOME:-$HOME/.config}/meander/settings.json"

[[ -d "$QS_LOG_DIR" && -d "$QS_CACHE_DIR" && -d "$QS_STATE_DIR" ]] || mkdir -p "$QS_CACHE_DIR" "$QS_STATE_DIR" "$QS_RUN_DIR" "$QS_LOG_DIR"

qs_ensure_cache() {
    local WIDGET_NAME="$1"
    local WIDGET_UPPER="${WIDGET_NAME^^}"
    local WIDGET_CACHE="$QS_CACHE_DIR/$WIDGET_NAME"
    local WIDGET_STATE="$QS_STATE_DIR/$WIDGET_NAME"
    local WIDGET_RUN="$QS_RUN_DIR/$WIDGET_NAME"

    [[ -d "$WIDGET_RUN" && -d "$WIDGET_STATE" && -d "$WIDGET_CACHE" ]] || mkdir -p "$WIDGET_CACHE" "$WIDGET_STATE" "$WIDGET_RUN"

    export "QS_CACHE_${WIDGET_UPPER}=$WIDGET_CACHE"
    export "QS_STATE_${WIDGET_UPPER}=$WIDGET_STATE"
    export "QS_RUN_${WIDGET_UPPER}=$WIDGET_RUN"
}

if [ "${QS_CACHE_FAST:-0}" = "1" ]; then
    return 0
fi

if [ -d "$QS_DIR" ]; then
    for dir in "$QS_DIR"/*/; do
        [ -d "$dir" ] || continue
        dir_trimmed="${dir%/}"
        WIDGET_NAME="${dir_trimmed##*/}"
        qs_ensure_cache "$WIDGET_NAME"
    done
fi

qs_ensure_cache "focustime"

if [ -z "${MEANDER_INSTALLER:-}" ]; then
    ver=""
    if [ -f "$MEANDER_DIR/version.txt" ]; then
        read -r ver < "$MEANDER_DIR/version.txt" 2>/dev/null
    elif [ -f "${MEANDER_DIR%/*}/version.txt" ]; then
        read -r ver < "${MEANDER_DIR%/*}/version.txt" 2>/dev/null
    fi
    if [ ! -f "$QS_STATE_DIR/version" ]; then
        [ -z "$ver" ] && ver="${MEANDER_VERSION:-2.0.0}"
        printf 'MEANDER_VERSION="%s"\n' "$ver" > "$QS_STATE_DIR/version"
    elif [ -n "$ver" ]; then
        _ver_match=0
        _prev_ver=""
        _target_line="MEANDER_VERSION=\"$ver\""
        while IFS= read -r _line; do
            if [ "$_line" = "$_target_line" ]; then
                _ver_match=1
                break
            elif [[ "$_line" == MEANDER_VERSION=* ]]; then
                _prev_ver="${_line#MEANDER_VERSION=}"
                _prev_ver="${_prev_ver//\"/}"
                _prev_ver="${_prev_ver//\'/}"
                _prev_ver="${_prev_ver// /}"
            fi
        done < "$QS_STATE_DIR/version"
        if [ "$_ver_match" -eq 0 ]; then
            tmp="$QS_STATE_DIR/version.tmp.$$"
            {
                printf 'MEANDER_VERSION="%s"\n' "$ver"
                [ -n "$_prev_ver" ] && printf 'PREVIOUS_VERSION="%s"\n' "$_prev_ver"
                while IFS= read -r _line; do
                    case "$_line" in
                        MEANDER_VERSION=*|PREVIOUS_VERSION=*) ;;
                        *) printf '%s\n' "$_line" ;;
                    esac
                done < "$QS_STATE_DIR/version"
            } > "$tmp"
            mv -f "$tmp" "$QS_STATE_DIR/version"
        fi
        unset _ver_match _prev_ver _target_line _line
    fi
fi

[ -f "$QS_STATE_DIR/quickactions/palettes.json" ] || printf '[]\n' > "$QS_STATE_DIR/quickactions/palettes.json"
