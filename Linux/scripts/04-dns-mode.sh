#!/bin/sh
# 04 — final working DNS mode: local relay 127.0.0.53 + custom resolver.
set -eu

HERE="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"
WRAPPER="$HOME/.local/bin/antigravity-proxy"
DESKTOP="$HOME/.local/share/applications/antigravity.desktop"
SETTINGS="$HOME/.local/share/agunlocker/settings.json"
ENVFILE="$HOME/.config/environment.d/ag-unlocker.conf"
BIN="/home/main/.local/share/agunlocker/ag_proxy"
LOG="${AG_DNS_LOG:-/tmp/opencode/ag-dns-forwarder.log}"
SUDO="${AG_SUDO:-sudo}"

if [ ! -x "$BIN" ]; then
    echo "[x] ag_proxy not found: $BIN" >&2
    exit 1
fi

# 1. settings.json (preserve the existing license key and other keys)
python3 - "$SETTINGS" <<'PY'
import json, pathlib, sys
p = pathlib.Path(sys.argv[1])
if p.exists():
    d = json.loads(p.read_text())
else:
    d = {}
d.update({
    'dns': True,
    'local_proxy': False,
    'disabled_providers': ['dns-ai.ru'],
    'custom_dns': '37.230.192.51',
    'rotate_providers': False,
    'provider_order': ['свой DNS', 'dns-ai.ru', 'geohide.ru', 'comss.one'],
})
p.parent.mkdir(parents=True, exist_ok=True)
p.write_text(json.dumps(d, ensure_ascii=False, indent=2) + '\n')
PY

# 2. wrapper without proxy variables
mkdir -p "$(dirname "$WRAPPER")"
install -m 0755 "$HERE/assets/antigravity-proxy.dns.sh" "$WRAPPER"

python3 - "$DESKTOP" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
if p.exists():
    out = []
    done = False
    for line in p.read_text().splitlines():
        if line.startswith('Exec='):
            out.append('Exec=/home/main/.local/bin/antigravity-proxy %U')
            done = True
        else:
            out.append(line)
    if not done:
        out.insert(1, 'Exec=/home/main/.local/bin/antigravity-proxy %U')
    p.write_text('\n'.join(out) + '\n')
PY

# 3. proxy mode env must not leak into DNS mode
: > "$ENVFILE"

# 4. stop the simple proxy service, start the full relay
if command -v dinitctl >/dev/null 2>&1; then
    dinitctl stop ag-unlocker-proxy || true
elif command -v systemctl >/dev/null 2>&1; then
    systemctl --user disable --now ag-unlocker-proxy || true
fi
$SUDO pkill -f '/ag_proxy --dns-forwarder' || true

$SUDO env HOME=/home/main XDG_DATA_HOME=/home/main/.local/share \
  setsid nohup "$BIN" --dns-forwarder > "$LOG" 2>&1 < /dev/null &
echo "[*] DNS relay started, log: $LOG"

# 5. system resolver
$SUDO tee /etc/resolv.conf >/dev/null <<'EOF'
nameserver 127.0.0.53
nameserver 1.1.1.1
nameserver 8.8.8.8
EOF

# 6. remove only our old static pins, keep everything else
$SUDO python3 - <<'PY'
import pathlib
p = pathlib.Path('/etc/hosts')
text = p.read_text()
out = []
for line in text.splitlines(keepends=True):
    s = line.strip()
    if s == '# Antigravity gate DNS pin (Linux equivalent of repo NRPT rules)':
        continue
    if any(h in s for h in ('aicode.googleapis.com',
                            'daily-cloudcode-pa.googleapis.com')) \
            and s.startswith(('193.', '109.', '89.')):
        continue
    out.append(line)
p.write_text(''.join(out))
PY

"$HERE/scripts/05-restart-antigravity.sh"

echo "[+] DNS mode enabled"
echo "    getent ahostsv4 daily-cloudcode-pa.googleapis.com aicode.googleapis.com"
