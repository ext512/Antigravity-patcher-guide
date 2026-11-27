#!/bin/sh
# Debug helper for the Antigravity CLI.
# There is no --debug flag; --log-file is the reliable way to see network errors.
set -u

LOG_BASE="${1:-/tmp/agy-debug}"
WRAPPER="${AGY_WRAPPER:-$HOME/.local/bin/agy}"
SYSTEM_AGY="${AGY_SYSTEM_BIN:-/usr/bin/agy}"
PROXY_URL="${AGY_TEST_PROXY:-http://127.0.0.1:53129}"

echo "wrapper: $WRAPPER"
echo "system : $SYSTEM_AGY"
echo "logs   : ${LOG_BASE}.direct.log, ${LOG_BASE}.proxy.log"
echo

echo "== direct through wrapper =="
"$WRAPPER" --log-file "${LOG_BASE}.direct.log" models || true

echo
echo "== forced through local proxy (diagnostic only) =="
env AG_LS_PROXY="$PROXY_URL" "$SYSTEM_AGY" \
    --log-file "${LOG_BASE}.proxy.log" models || true

echo
echo "== relevant log lines =="
for log in "${LOG_BASE}.direct.log" "${LOG_BASE}.proxy.log"; do
    [ -f "$log" ] || continue
    echo "--- $log"
    grep -E 'loadCodeAssist|fetchAvailableModels|TLS handshake timeout|timed out|PERMISSION_DENIED' \
        "$log" | tail -n 20 || true
done

cat <<EOF

Full CLI glog locations:
  ~/.gemini/antigravity-cli/log/cli-*.log
  ~/.gemini/antigravity/log/cli-*.log
EOF
