#!/usr/bin/env bash

if [ -n "${MEANDER_DIR:-}" ] && [ -f "$MEANDER_DIR/scripts/caching.sh" ]; then
    SCRIPT_DIR="$MEANDER_DIR/scripts"
elif [[ "${BASH_SOURCE[0]}" == /* && ! -L "${BASH_SOURCE[0]}" ]]; then
    SCRIPT_DIR="${BASH_SOURCE[0]%/*}"
else
    SCRIPT_DIR="$(dirname "$(realpath "${BASH_SOURCE[0]}")")"
fi
QS_CACHE_FAST=1 source "$SCRIPT_DIR/caching.sh"
qs_ensure_cache "lock"

case "$1" in
    --static) meander_ipc meander.lock activateStatic ;;
    --reauth) meander_ipc meander.lock restartAuth ;;
    # A plain lock is Omarchy's: it reaches Meander's lock screen through the
    # `lock` IPC Meander answers (or Omarchy's own lock while it runs), and
    # also does Omarchy's extras (1Password, keyboard layout, screensaver).
    *) exec omarchy-system-lock ;;
esac
