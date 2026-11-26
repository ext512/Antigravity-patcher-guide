#!/bin/sh
# 00 — make backups BEFORE touching anything.
set -eu

BIN="${AG_BIN:-/opt/Antigravity/resources/bin/language_server}"
SETTINGS="${AG_SETTINGS:-$HOME/.local/share/agunlocker/settings.json}"
STAMP="$(date +%Y%m%d-%H%M%S)"
DEST="${AG_BACKUP_DIR:-$HOME/.local/share/ag-unlocker-guide/backups/$STAMP}"
SUDO="${AG_SUDO:-sudo}"

mkdir -p "$DEST"

echo "[*] Backing up to $DEST"

$SUDO cp -a "$BIN" "$DEST/language_server"
$SUDO cp -a /etc/resolv.conf "$DEST/resolv.conf"
$SUDO cp -a /etc/hosts "$DEST/hosts"

if [ -f "$SETTINGS" ]; then
    cp -a "$SETTINGS" "$DEST/settings.json"
else
    echo "[!] $SETTINGS not found; skip"
fi

if [ -f "$BIN.bak" ]; then
    $SUDO cp -a "$BIN.bak" "$DEST/language_server.bak"
fi

echo "[+] Done. Keep this directory!"
echo "    $DEST"
