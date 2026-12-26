#!/usr/bin/env bash

if [ -n "${MEANDER_DIR:-}" ] && [ -f "$MEANDER_DIR/scripts/caching.sh" ]; then
    SCRIPT_DIR="$MEANDER_DIR/scripts"
elif [[ "${BASH_SOURCE[0]}" == /* && ! -L "${BASH_SOURCE[0]}" ]]; then
    SCRIPT_DIR="${BASH_SOURCE[0]%/*}"
else
    SCRIPT_DIR="$(dirname "$(realpath "${BASH_SOURCE[0]}")")"
fi
QS_CACHE_FAST=1 source "$SCRIPT_DIR/caching.sh"
qs_ensure_cache "widgets"

TARGET_MON="${1:-}"
SELECTED_ID="${2:-}"

if [ -n "$TARGET_MON" ] && [ -n "$SELECTED_ID" ]; then
    meander_ipc meander.redactor open "$TARGET_MON" "$SELECTED_ID"
elif [ -n "$TARGET_MON" ]; then
    meander_ipc meander.redactor open "$TARGET_MON" ""
else
    meander_ipc meander.redactor activate
fi
