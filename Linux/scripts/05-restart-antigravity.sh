#!/bin/sh
# 05 — kill Antigravity/language_server by /proc cmdline, then relaunch via wrapper.
set -eu

WRAPPER="${AG_WRAPPER:-$HOME/.local/bin/antigravity-proxy}"
LOG="${AG_LAUNCH_LOG:-/tmp/opencode/antigravity-launch.log}"

python3 - <<'PY'
import os, signal

BAD = ('/opt/Antigravity', 'language_server')
ancestors, p = set(), os.getpid()
while p > 1:
    ancestors.add(p)
    try:
        p = int(open(f'/proc/{p}/stat').read().split(') ', 1)[1].split()[1])
    except Exception:
        break

hits = []
for pid in os.listdir('/proc'):
    if not pid.isdigit():
        continue
    n = int(pid)
    if n in ancestors:
        continue
    try:
        cmd = open(f'/proc/{pid}/cmdline', 'rb').read().replace(b'\0', b' ').decode('utf-8', 'ignore')
    except Exception:
        continue
    if any(s in cmd for s in BAD):
        try:
            os.kill(n, signal.SIGTERM)
            hits.append(n)
        except ProcessLookupError:
            pass
print(f'[i] terminated {len(hits)} process(es): {hits}')
PY

sleep 2

if [ -x "$WRAPPER" ]; then
    START="$WRAPPER"
else
    START="/usr/bin/antigravity"
fi

setsid nohup "$START" > "$LOG" 2>&1 < /dev/null &
echo "[*] launched $START (PID $!), log: $LOG"
echo "[i] wait ~8-10s, then run 06-verify.sh"
