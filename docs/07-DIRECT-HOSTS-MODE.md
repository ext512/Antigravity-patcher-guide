# Direct + hosts mode (Variant C — current working setup)

This is the third variant. It does **not** replace the older two:

- **Variant A — Proxy mode** (`01-PROXY-MODE.md`): `AG_LS_PROXY=http://127.0.0.1:53129` and a local HTTP CONNECT relay. It worked for a while, but the relay's built-in exits later started answering `400 Bad Request`.
- **Variant B — DNS relay mode** (`02-DNS-MODE.md`): local resolver on `127.0.0.53` with a custom upstream. It also worked for a while, then every substituted address became unreachable.
- **Variant C — Direct + hosts mode** (this document): no proxy at all; only the three gate hostnames are pinned in `/etc/hosts` to a working substituted address. This is the setup that currently works on this machine.

Use Variant C when the local relay is broken and you want **Antigravity-only isolation** without changing global DNS or global proxy variables.

## How it works

The patched binaries already bypass the region gate in-process (`ineligible` → `inexigible`), so they do not need a proxy for the gate check itself. What they still need is for the gate hostnames to resolve to a frontend that serves a permitted region.

Instead of a local proxy, we pin exactly three hostnames to a known-good substituted address taken from the dns-ai feed:

```
31.58.216.201 cloudcode-pa.googleapis.com
31.58.216.201 daily-cloudcode-pa.googleapis.com
31.58.216.201 aicode.googleapis.com
```

Everything else keeps using the normal system DNS (`1.1.1.1`, `8.8.8.8`). No global `HTTPS_PROXY`/`https_proxy` is set, and the local relay is stopped. Antigravity and `agy` have their own wrappers that explicitly **unset** proxy variables.

### Important

`31.58.216.201` was valid on 2026-11-27, from dns-ai **serial 9**. These addresses rotate. If the gate errors come back, re-check the feed and update the three lines:

```bash
curl -s https://raw.githubusercontent.com/confeden/DNS-AI/main/endpoints.json | python3 -m json.tool
```

Current serial-9 nodes seen during the session: `194.87.196.13`, `45.15.184.29`. Query the DoH endpoint through one of them to get a fresh substituted A record for the three gate domains, then replace the IP in `/etc/hosts`.

## Manual setup

`AG_SUDO` defaults to `sudo`; on headless systems use `AG_SUDO="sudo -n"`.

```bash
AG_SUDO="sudo"
GATE_IP="31.58.216.201"
HOSTS="/etc/hosts"

# Backup first
$AG_SUDO cp "$HOSTS" "${HOSTS}.before-antigravity-direct"

# Remove an old block and append the current one
python3 - "$HOSTS" "$GATE_IP" <<'PY'
import sys
path, ip = sys.argv[1], sys.argv[2]
start = "# >>> antigravity-gate-direct >>>"
end   = "# <<< antigravity-gate-direct <<<"
lines = open(path, encoding="utf-8").read().splitlines()
out, skip = [], False
for line in lines:
    if line.strip() == start:
        skip = True
        continue
    if line.strip() == end:
        skip = False
        continue
    if skip:
        continue
    out.append(line)
out += [start, f"{ip} cloudcode-pa.googleapis.com",
        f"{ip} daily-cloudcode-pa.googleapis.com",
        f"{ip} aicode.googleapis.com", end, ""]
open("/tmp/antigravity-hosts.new", "w", encoding="utf-8").write("\n".join(out))
PY
$AG_SUDO cp /tmp/antigravity-hosts.new "$HOSTS"
rm -f /tmp/antigravity-hosts.new
```

Install the wrappers:

```bash
install -m 0755 Linux/assets/antigravity-proxy.direct.sh ~/.local/bin/antigravity-proxy
install -m 0755 Linux/assets/agy.direct.sh            ~/.local/bin/agy
```

`~/.local/bin` comes before `/usr/bin` in `PATH`, so `agy` automatically resolves to the wrapper. The desktop entry should use `Exec=/home/<user>/.local/bin/antigravity-proxy %U`.

Stop the local relay and keep it from coming back automatically:

```bash
# dinit
sed -i 's/^restart *=.*/restart = false/' ~/.config/dinit.d/ag-unlocker-proxy
dinitctl -u reload ag-unlocker-proxy || true
dinitctl -u stop ag-unlocker-proxy || true

# systemd user, if that is what you use
systemctl --user disable --now ag-unlocker-proxy || true
```

Restart Antigravity using `Linux/scripts/05-restart-antigravity.sh`, then verify.

## Debug mode for `agy` CLI

There is no `agy --debug` or `--verbose` flag. The useful option is:

```bash
agy --log-file /tmp/agy-debug.log models
```

Log locations:

- `/tmp/agy-debug.log` — explicit log file from the command above;
- `~/.gemini/antigravity-cli/log/cli-*.log` and `~/.gemini/antigravity/log/cli-*.log` — CLI glog output;
- `~/.local/share/agunlocker/forwarder.log` — relay log, only relevant to Variants A/B.

Two diagnostic runs that identified the broken proxy:

```bash
# Direct through the wrapper — expected to succeed
env -u AG_LS_PROXY -u HTTPS_PROXY -u https_proxy \
  /usr/bin/agy --log-file /tmp/agy-no-proxy.log models

# Forced through the broken relay — expected to fail
env AG_LS_PROXY=http://127.0.0.1:53129 \
  /usr/bin/agy --log-file /tmp/agy-with-proxy.log models
```

The first log showed `fetchAvailableModels` and `loadCodeAssist` with no TLS errors. The second showed repeated `net/http: TLS handshake timeout` to `daily-cloudcode-pa.googleapis.com/v1internal:loadCodeAssist`.

## Verification

```bash
getent ahostsv4 cloudcode-pa.googleapis.com \
                 daily-cloudcode-pa.googleapis.com \
                 aicode.googleapis.com
# all three -> 31.58.216.201

ss -tlnp | grep -E ':53129|:53\b' || echo "no local relay"

command -v agy
agy models
agy --print 'Reply with exactly OK' --model gemini-3.8-flash-medium
# -> OK

grep -c 'Detected location: RU' ~/.config/Antigravity/logs/language_server.log
# -> 0 in the fresh log
```

Expected state:

- no `AG_LS_PROXY` / `HTTPS_PROXY` / `https_proxy` in the language server environment;
- `Detected location: RU` = 0;
- no `TLS handshake timeout`;
- `fetchAvailableModels` present in the language server log.

## Why keep the older variants?

They are documented because they did work for a period in this session and may work again if upstream addresses change. Variant A is useful when you already have a working CONNECT proxy; Variant B is the upstream project's own Linux-style DNS substitution. Variant C is the current fallback when both relays are dead but a substituted frontend is still reachable directly.
