#!/bin/sh
# 03 — fallback proxy mode via AG_LS_PROXY.
set -eu

HERE="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"
WRAPPER="$HOME/.local/bin/antigravity-proxy"
DESKTOP="$HOME/.local/share/applications/antigravity.desktop"
ENVFILE="$HOME/.config/environment.d/ag-unlocker.conf"
SUDO="${AG_SUDO:-sudo}"

mkdir -p "$(dirname "$WRAPPER")" "$(dirname "$ENVFILE")"
install -m 0755 "$HERE/assets/antigravity-proxy.proxy.sh" "$WRAPPER"

python3 - "$DESKTOP" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
if not p.exists():
    raise SystemExit(f'[x] desktop file missing: {p}')
lines = p.read_text().splitlines()
out = []
done = False
for line in lines:
    if line.startswith('Exec='):
        out.append('Exec=/home/main/.local/bin/antigravity-proxy %U')
        done = True
    else:
        out.append(line)
if not done:
    out.insert(1, 'Exec=/home/main/.local/bin/antigravity-proxy %U')
p.write_text('\n'.join(out) + '\n')
PY

cp "$HERE/assets/environment.d-ag-unlocker.conf" "$ENVFILE"

if command -v dinitctl >/dev/null 2>&1; then
    dinitctl start ag-unlocker-proxy || true
elif command -v systemctl >/dev/null 2>&1; then
    systemctl --user enable --now ag-unlocker-proxy || true
else
    echo "[!] No dinitctl/systemctl; start the proxy manually"
fi

"$HERE/scripts/05-restart-antigravity.sh"

echo "[+] Proxy mode enabled"
