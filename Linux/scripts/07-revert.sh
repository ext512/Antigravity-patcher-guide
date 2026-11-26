#!/bin/sh
# 07 — revert. Default: back to proxy mode. AG_HARD_REVERT=1: restore stock patch too.
set -eu

HERE="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"
SUDO="${AG_SUDO:-sudo}"
SETTINGS="$HOME/.local/share/agunlocker/settings.json"
PATCHER="${AG_PATCHER:-/tmp/confeden_agy/target/release/ag_unlocker}"
ROOT="${AG_ROOT:-/opt/Antigravity}"
BIN="$ROOT/resources/bin/language_server"

if [ "${AG_HARD_REVERT:-0}" = 1 ]; then
    echo '[*] removing patch'
    if [ -x "$PATCHER" ]; then
        $SUDO "$PATCHER" --unpatch-root "$ROOT"
    elif [ -f "$BIN.bak" ]; then
        $SUDO mv "$BIN.bak" "$BIN"
    else
        echo '[x] no unpatcher and no .bak' >&2
        exit 1
    fi
fi

echo '[*] stopping DNS relay'
$SUDO pkill -f '/ag_proxy --dns-forwarder' || true

echo '[*] settings back to proxy defaults'
python3 - "$SETTINGS" <<'PY'
import json, pathlib, sys
p = pathlib.Path(sys.argv[1])
if p.exists():
    d = json.loads(p.read_text())
    d.update({
        'local_proxy': True,
        'custom_dns': '',
        'disabled_providers': [],
        'rotate_providers': True,
    })
    p.write_text(json.dumps(d, ensure_ascii=False, indent=2) + '\n')
PY

echo '[*] restoring resolver backup if available'
for f in "$HOME/.local/share/ag-unlocker-guide/backups"/*/resolv.conf; do
    [ -f "$f" ] || continue
    $SUDO cp -a "$f" /etc/resolv.conf
    echo "    from $f"
    break
done

if command -v dinitctl >/dev/null 2>&1; then
    dinitctl start ag-unlocker-proxy || true
elif command -v systemctl >/dev/null 2>&1; then
    systemctl --user enable --now ag-unlocker-proxy || true
fi

install -m 0755 "$HERE/assets/antigravity-proxy.proxy.sh" "$HOME/.local/bin/antigravity-proxy"
"$HERE/scripts/05-restart-antigravity.sh"

echo '[+] Reverted to proxy mode (or stock if AG_HARD_REVERT=1)'
