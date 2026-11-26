#!/bin/sh
# 06 — read-only verification.
set -u

BIN="${AG_BIN:-/opt/Antigravity/resources/bin/language_server}"
LOG="${AG_LS_LOG:-$HOME/.config/Antigravity/logs/language_server.log}"
DNSLOG="${AG_DNS_LOG:-/tmp/opencode/ag-dns-forwarder.log}"

count() { grep -aoc "$1" "$2" 2>/dev/null || true; }

echo '=== binary ==='
sha256sum "$BIN" 2>/dev/null || true
printf 'ineligible=%s inexigible=%s https_proxy=%s AG_LS_PROXY=%s\n' \
  "$(count ineligible "$BIN")" "$(count inexigible "$BIN")" \
  "$(count https_proxy "$BIN")" "$(count AG_LS_PROXY "$BIN")"

echo '=== running language_server ==='
PID="$(pgrep -f '/opt/Antigravity/resources/bin/language_server' | head -n1 || true)"
if [ -n "$PID" ]; then
    echo "PID=$PID"
    readlink "/proc/$PID/exe" || true
    sha256sum "/proc/$PID/exe" 2>/dev/null || true
    tr '\0' '\n' < "/proc/$PID/environ" | grep -i proxy || echo 'no proxy vars (OK for DNS mode)'
else
    echo '[!] language_server not running'
fi

echo '=== dns ==='
cat /etc/resolv.conf 2>/dev/null || true
getent ahostsv4 daily-cloudcode-pa.googleapis.com aicode.googleapis.com 2>/dev/null || true
getent ahostsv4 cloudcode-pa.googleapis.com 2>/dev/null | head -n 1 || true
ss -lunp 2>/dev/null | grep '127.0.0.53' || true
ss -ltnp 2>/dev/null | grep '53129' || true

echo '=== logs ==='
if [ -f "$LOG" ]; then
    echo "lines=$(wc -l < "$LOG")"
    printf 'RU=%s FetchConfigFail=%s ResponseID=%s\n' \
      "$(count 'Detected location: RU' "$LOG")" \
      "$(count 'AICode FetchConfig failed' "$LOG")" \
      "$(grep -c 'streamGenerateContent.*ResponseID' "$LOG" 2>/dev/null || true)"
else
    echo "[!] no LS log: $LOG"
fi

echo "--- relay tail ($DNSLOG) ---"
tail -n 10 "$DNSLOG" 2>/dev/null || true
