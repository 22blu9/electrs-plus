#!/bin/bash
# uninstall.sh — remove the kit's tooling; NEVER touches node data.
set -u
ERS_CONF="${ERS_CONF:-$HOME/.ers/ers.conf}"
[ -f "$ERS_CONF" ] && . "$ERS_CONF"
BIN_DIR="${BIN_DIR:-}"
[ -n "$BIN_DIR" ] || BIN_DIR="$( [ -d /opt/homebrew/bin ] && echo /opt/homebrew/bin || echo /usr/local/bin )"
CMDS="ers-stat ers-health ers-height ers-start ers-stop ers-logs ers-ports ers-addr ers-clients ers-peers ers-version ers-watch ers-clean ers-help ers-bar ers-color ers-backup ers-doc core-stat core-health core-start core-stop core-logs core-peers core-clients core-ports core-addr core-version core-watch core-clean core-help corehealth"
for c in $CMDS; do rm -f "$BIN_DIR/$c"; done
echo "removed symlinks from $BIN_DIR"
read -r -p "Delete ~/.ers (state+docs+conf)? [y/N] " a
[ "$a" = y ] && rm -rf "$HOME/.ers" && echo "removed ~/.ers"
read -r -p "Delete Linux bin dir ~/.ers/bin leftovers too? [y/N] " b
[ "$b" = y ] && rm -rf "$HOME/.ers/bin"
PLUGIN_DIR="${PLUGIN_DIR:-}"
if [ -n "$PLUGIN_DIR" ] && [ -f "$PLUGIN_DIR/btc.15s.sh" ]; then
  read -r -p "Remove menu bar plugin $PLUGIN_DIR/btc.15s.sh? [y/N] " c
  [ "$c" = y ] && rm -f "$PLUGIN_DIR/btc.15s.sh" "$PLUGIN_DIR/ers-lib.sh"
fi
echo
echo "NOTE (macOS): remove the '${APP_NAME:-Electrs Node}' Login Item + bundle yourself."
echo "Node data untouched throughout."
