#!/bin/sh
# Variant C: direct mode with only three /etc/hosts pins.
# This is intentionally Antigravity-only: no global proxy variables, no DNS relay.
set -eu

AG_SUDO="${AG_SUDO:-sudo}"
GATE_IP="${AG_GATE_IP:-31.58.216.201}"
HOSTS="${AG_HOSTS:-/etc/hosts}"
BIN_DIR="${AG_BIN_DIR:-$HOME/.local/bin}"
DESKTOP="${AG_DESKTOP:-$HOME/.local/share/applications/antigravity.desktop}"
SERVICE_FILE="${AG_SERVICE_FILE:-$HOME/.config/dinit.d/ag-unlocker-proxy}"
SERVICE_NAME="${AG_SERVICE_NAME:-ag-unlocker-proxy}"

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
ASSETS="$SCRIPT_DIR/../assets"
STAMP=$(date +%Y%m%d-%H%M%S)
TMP_HOSTS=$(mktemp)

cleanup() { rm -f "$TMP_HOSTS"; }
trap cleanup EXIT

command -v python3 >/dev/null || { echo "python3 is required" >&2; exit 1; }

# Build a new hosts file with exactly one managed block.
python3 - "$HOSTS" "$GATE_IP" "$TMP_HOSTS" <<'PY'
import sys

source, ip, target = sys.argv[1], sys.argv[2], sys.argv[3]
start = "# >>> antigravity-gate-direct >>>"
end = "# <<< antigravity-gate-direct <<<"

with open(source, encoding="utf-8") as handle:
    lines = handle.read().splitlines()

out = []
skipping = False
for line in lines:
    if line.strip() == start:
        skipping = True
        continue
    if line.strip() == end:
        skipping = False
        continue
    if not skipping:
        out.append(line)

out.extend([
    start,
    f"{ip} cloudcode-pa.googleapis.com",
    f"{ip} daily-cloudcode-pa.googleapis.com",
    f"{ip} aicode.googleapis.com",
    end,
    "",
])

with open(target, "w", encoding="utf-8") as handle:
    handle.write("\n".join(out))
PY

echo "Backing up $HOSTS to ${HOSTS}.before-direct-$STAMP"
$AG_SUDO cp -a "$HOSTS" "${HOSTS}.before-direct-$STAMP"
$AG_SUDO cp "$TMP_HOSTS" "$HOSTS"
echo "Pinned three gate hosts to $GATE_IP"

# Install direct-mode wrappers.
install -d -m 0755 "$BIN_DIR"
install -m 0755 "$ASSETS/antigravity-proxy.direct.sh" "$BIN_DIR/antigravity-proxy"
install -m 0755 "$ASSETS/agy.direct.sh" "$BIN_DIR/agy"
echo "Installed wrappers in $BIN_DIR"

# Point the desktop entry at the wrapper, if the entry exists.
if [ -f "$DESKTOP" ]; then
    cp -a "$DESKTOP" "${DESKTOP}.before-direct-$STAMP"
    python3 - "$DESKTOP" "$BIN_DIR/antigravity-proxy" <<'PY'
import os
import sys

path, wrapper = sys.argv[1], sys.argv[2]
with open(path, encoding="utf-8") as handle:
    lines = handle.read().splitlines()

found = False
out = []
for line in lines:
    if line.startswith("Exec="):
        out.append(f"Exec={wrapper} %U")
        found = True
    else:
        out.append(line)
if not found:
    out.append(f"Exec={wrapper} %U")

tmp = path + ".tmp"
with open(tmp, "w", encoding="utf-8") as handle:
    handle.write("\n".join(out) + "\n")
os.replace(tmp, path)
PY
    echo "Updated $DESKTOP"
fi

# Stop the local relay and disable automatic restart.
if [ -f "$SERVICE_FILE" ]; then
    cp -a "$SERVICE_FILE" "${SERVICE_FILE}.before-direct-$STAMP"
    python3 - "$SERVICE_FILE" <<'PY'
import os
import sys

path = sys.argv[1]
with open(path, encoding="utf-8") as handle:
    lines = handle.read().splitlines()

found = False
out = []
for line in lines:
    stripped = line.strip()
    if stripped.startswith("restart") and "=" in stripped:
        out.append("restart = false")
        found = True
    else:
        out.append(line)
if not found:
    out.append("restart = false")

tmp = path + ".tmp"
with open(tmp, "w", encoding="utf-8") as handle:
    handle.write("\n".join(out) + "\n")
os.replace(tmp, path)
PY
    echo "Disabled auto-restart in $SERVICE_FILE"
fi

if command -v dinitctl >/dev/null 2>&1; then
    dinitctl -u reload "$SERVICE_NAME" >/dev/null 2>&1 || true
    dinitctl -u stop "$SERVICE_NAME" >/dev/null 2>&1 || true
    echo "Stopped dinit service $SERVICE_NAME"
fi
if command -v systemctl >/dev/null 2>&1; then
    systemctl --user disable --now "$SERVICE_NAME" >/dev/null 2>&1 || true
fi

# Verify what can be verified without restarting the app.
echo
echo "Resolution check:"
getent ahostsv4 cloudcode-pa.googleapis.com \
                daily-cloudcode-pa.googleapis.com \
                aicode.googleapis.com || true

echo
echo "Local relay check:"
if command -v ss >/dev/null 2>&1; then
    ss -tlnp | grep -E ':53129|:53\b' || echo "no local relay listeners"
else
    echo "ss not installed"
fi

cat <<EOF

Next steps:
  ./scripts/05-restart-antigravity.sh
  ./scripts/06-verify.sh
  agy models
  agy --print 'Reply with exactly OK' --model gemini-3.8-flash-medium

Debug log if needed:
  agy --log-file /tmp/agy-debug.log models
EOF
