#!/bin/sh
# 02 — restore stock binary (if .bak exists), then patch.
set -eu

BIN="${AG_BIN:-/opt/Antigravity/resources/bin/language_server}"
ROOT="${AG_ROOT:-/opt/Antigravity}"
PATCHER="${AG_PATCHER:-/tmp/confeden_agy/target/release/ag_unlocker}"
SUDO="${AG_SUDO:-sudo}"

count() {
    grep -aoc "$1" "$BIN" 2>/dev/null || true
}

if [ ! -x "$PATCHER" ]; then
    echo "[x] Patcher not found: $PATCHER" >&2
    echo "    Run 01-build-patcher.sh or set AG_PATCHER." >&2
    exit 1
fi

if [ -f "$BIN.bak" ]; then
    echo "[*] Restoring stock from $BIN.bak"
    $SUDO mv "$BIN.bak" "$BIN"
else
    echo "[i] No .bak; patching current file"
fi

md5_before="$(sha256sum "$BIN" | cut -d' ' -f1)"
echo "[i] before: $md5_before"

echo "[*] Running patcher"
$SUDO "$PATCHER" --patch-root "$ROOT"

echo "[i] after : $(sha256sum "$BIN" | cut -d' ' -f1)"
printf '%-14s %s\n' 'ineligible'  "$(count ineligible)"
printf '%-14s %s\n' 'inexigible'  "$(count inexigible)"
printf '%-14s %s\n' 'https_proxy' "$(count https_proxy)"
printf '%-14s %s\n' 'AG_LS_PROXY' "$(count AG_LS_PROXY)"

echo "[+] Expected: ineligible=0, inexigible>0, https_proxy=0, AG_LS_PROXY>=1"
