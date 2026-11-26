# 03 — Verification and expected results

All commands can be run with the `Linux/scripts/06-verify.sh` script.

## 1. The binary is patched

```bash
BIN=/opt/Antigravity/resources/bin/language_server
sha256sum "$BIN"
grep -aoc ineligible  "$BIN"
grep -aoc inexigible  "$BIN"
grep -aoc https_proxy "$BIN"
grep -aoc AG_LS_PROXY "$BIN"
```

Expected:

```text
5842da19b8727d50be8da310684294941ef2234a1b4b6bf5fb3d4e33d7649085  .../language_server
0
14
0
1
```

> The hash is specific to version `2.33.0` and size `224658120`. It will change after an Antigravity update, but the counter logic remains.

## 2. The process uses exactly this file

```bash
PID=$(pgrep -f '/opt/Antigravity/resources/bin/language_server' | head -n1)
readlink /proc/$PID/exe
sha256sum /proc/$PID/exe
tr '\0' '\n' < /proc/$PID/environ | grep -i proxy || echo 'no proxy vars'
```

In DNS mode, `no proxy vars` is correct. In proxy mode, there should be a line `AG_LS_PROXY=http://127.0.0.1:53129`.

## 3. DNS substitution is active

```bash
getent ahostsv4 daily-cloudcode-pa.googleapis.com aicode.googleapis.com
cat /etc/resolv.conf
ss -lunp | grep 127.0.0.53
ss -ltnp | grep 53129
```

Expected: the first two domains → `193.233.112.88`, `nameserver 127.0.0.53` first, a UDP listener on `:53`, and a TCP listener on `:53129`.

## 4. No regional error

```bash
LOG=~/.config/Antigravity/logs/language_server.log
wc -l "$LOG"
grep -c 'Detected location: RU' "$LOG"
grep -c 'AICode FetchConfig failed' "$LOG"
grep -n 'streamGenerateContent.*ResponseID' "$LOG" | tail -n 5
```

After a clean restart: `0` and `0`, plus lines with `ResponseID`.

> Old lines with RU remain in the rotated/old log; check the fresh file after the restart.

## 5. What may remain

```bash
grep -n 'PERMISSION_DENIED.*remote agents' "$LOG"
```

This is not a regional block.
