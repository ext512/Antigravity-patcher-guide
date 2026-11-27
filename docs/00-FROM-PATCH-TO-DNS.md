# 00 — From patch to DNS: a full chronological breakdown

This is not a "theoretical guide" but notes from a real session. All values, paths, and output below are from a local machine running Artix Linux with Antigravity 2.33.0. Where there were secrets (the key, CSRF, `host_bridge_token`, real provider IPs), placeholders were left in place.

---

## 0. What we ended up with, in short

1. First we **restored the stock** `language_server` from `.bak`.
2. Built the patcher from the `confeden/Antigravity` repo and applied the patch.
3. Confirmed the patch had been applied: hash, `ineligible`/`inexigible` counters, `https_proxy`/`AG_LS_PROXY`.
4. Restarted Antigravity and confirmed that it actually uses the patched binary.
5. Initially set up **proxy mode** via `AG_LS_PROXY=http://127.0.0.1:53129`, but the built-in exits turned out to be broken.
6. Studied the repo's DNS layer and switched to **DNS mode**: a local relay at `127.0.0.53:53`, the custom geohide resolver `37.230.192.51`, and substitution for only two gate domains.
7. After the restart, `Detected location: RU` no longer appears in a fresh log, and requests to `daily-cloudcode-pa.googleapis.com/v1internal:streamGenerateContent` return a `ResponseID`.

---

## 1. Initial state and environment constraints

| Parameter | Value |
|---|---|
| OS | Artix Linux (dinit, not systemd as the main session manager) |
| Antigravity | Desktop `2.33.0`, installed in `/opt/Antigravity` (root:root) |
| Target binary | `/opt/Antigravity/resources/bin/language_server`, `224658120` bytes |
| user | `main`, uid 1000; `sudo -n` works without a password |
| Tools | `cargo`/`rustc` 1.100.0, `objdump`, `gdb`, `xxd`, `python3`, `curl`, `getent` |
| Upstream repo | `https://github.com/confeden/Antigravity`, HEAD `836fe24` |
| LS log | `/home/main/.config/Antigravity/logs/language_server.log` |

Important: the `/opt/Antigravity` directory is owned by `root`, so any write or rename requires `sudo`.

---

## 2. Phase A — restoring stock and patching

### 2.1 Why we restored it in the first place

Before this, the binary had already been patched in an earlier run, and a `.bak` was left next to it. To patch "cleanly" and compare hashes, we first restored the stock binary:

```bash
sudo -n mv /opt/Antigravity/resources/bin/language_server.bak \
          /opt/Antigravity/resources/bin/language_server
```

A plain `mv` without `sudo` would have failed because of permissions. After that:

```bash
ls -l /opt/Antigravity/resources/bin/language_server
sha256sum /opt/Antigravity/resources/bin/language_server
```

Stock hash:

```text
6bc1f046c4974fb4cfa52733ae7857115cd22af415e1bcfbff8bcadc38bdc97b
```

For comparison, the hash of the already patched binary before the restoration was

```text
b50d10b203522f1387901112dc66c577909c6630ed9ea72959b4d88fa397422f
```

### 2.2 Building the patcher

```bash
git clone https://github.com/confeden/Antigravity /tmp/confeden_agy
cd /tmp/confeden_agy
git rev-parse HEAD        # 836fe24cf1e78147229b6b28d6eff44d354ae806
which cargo rustc         # /usr/bin/cargo /usr/bin/rustc, version 1.100.0
cargo build --release
```

The build took ~5 minutes; while fetching crates there were `spurious network error … transfer too slow` warnings, but they are not critical. The result:

```text
/tmp/confeden_agy/target/release/ag_unlocker
```

During the build, stderr contained service messages like:

```text
release canary AGU-E5341-F797D-17437 (v2.35.0)
private routes: relay=false exits=false group=false
```

This is normal: the server side of the routes is not in the open code.

### 2.3 What the patch actually does (based on the sources, without copying code)

Two equal-length pairs are searched for in the binaries:

| Was | Became | Length | Meaning |
|---|---|---|---|
| `ineligible` | `inexigible` | 10 | removes the "not eligible by region" check |
| `https_proxy` | `AG_LS_PROXY` | 11 | the variable is read only by the patched LS |

The replacement is byte-for-byte across the whole file; the file size does not change. If `ineligible` is already gone and `inexigible` is present, the patcher considers the file already patched and leaves it alone. The second replacement is optional and not fatal if the signature is missing.

One detail matters: in the disassembly at address `0x84eae9c`, the name comparison is done **not by a contiguous ASCII string** but by two immediate instructions:

```text
48 be 69 6e 65 6c 69 67 69 62   movabs rsi, 0x626967696c656e69   ; "ineligib"
...
cmp QWORD PTR [rbx], rsi
cmp WORD  PTR [rbx+0x8], 0x656c                                ; "le"
```

Therefore a textual `replace_all(b"ineligible", b"inexigible")` **does not change** this particular compare — and that is expected. The patch changes data strings/descriptors; the `inexigible` count after patching is 14, not 15.

### 2.4 The patch itself

```bash
sudo -n /tmp/confeden_agy/target/release/ag_unlocker --patch-root /opt/Antigravity
```

Output verbatim:

```text
OK	Antigravity Desktop
PROXYVAR	1	0
```

`PROXYVAR 1 0` means: the variable was set on at least one target, with no retryable I/O errors.

### 2.5 Verification after patching

```bash
sha256sum /opt/Antigravity/resources/bin/language_server
grep -aoc ineligible  /opt/Antigravity/resources/bin/language_server
grep -aoc inexigible  /opt/Antigravity/resources/bin/language_server
grep -aoc https_proxy /opt/Antigravity/resources/bin/language_server
grep -aoc AG_LS_PROXY /opt/Antigravity/resources/bin/language_server
find /opt/Antigravity -name '*.agtmp' -o -name '*.bak'
```

Result:

```text
sha256  5842da19b8727d50be8da310684294941ef2234a1b4b6bf5fb3d4e33d7649085
ineligible  0
inexigible  14
https_proxy 0
AG_LS_PROXY 1
```

No `.agtmp` / `.bak` files remained.

---

## 3. Phase B — first launch and proxy mode

### 3.1 Killing old processes

Before restarting, we used an address-based kill over `/proc/*/cmdline` so as not to touch OpenCode or chrome crashpad handlers:

```bash
python3 - <<'PY'
import os, signal

BAD = ('/opt/Antigravity', 'language_server')

# do not kill our own ancestor processes
ancestors, p = set(), os.getpid()
while p > 1:
    ancestors.add(p)
    try:
        p = int(open(f'/proc/{p}/stat').read().split(') ', 1)[1].split()[1])
    except Exception:
        break

killed = []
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
            killed.append(n)
        except ProcessLookupError:
            pass
print('targets=', len(killed), killed)
PY
```

The first time `targets=0` (nothing was hanging); later, before the final restart, `targets=20 survivors=[]`.

### 3.2 Launch via a wrapper with `AG_LS_PROXY`

We created `/home/main/.local/bin/antigravity-proxy`:

```sh
#!/bin/sh
AG_LS_PROXY="${AG_LS_PROXY:-http://127.0.0.1:53129}"
export AG_LS_PROXY
exec /usr/bin/antigravity "$@"
```

And replaced the line in `~/.local/share/applications/antigravity.desktop`:

```ini
Exec=/home/main/.local/bin/antigravity-proxy %U
```

Launch:

```bash
chmod +x /home/main/.local/bin/antigravity-proxy
setsid nohup /home/main/.local/bin/antigravity-proxy \
  > /tmp/opencode/antigravity-launch.log 2>&1 < /dev/null &
```

Verification showed:

- LS `/proc/<pid>/exe` → `/opt/Antigravity/resources/bin/language_server`;
- the hash matches the patched one;
- the LS environment contains `AG_LS_PROXY=http://127.0.0.1:53129`;
- but `Detected location: RU` was still present in the log.

---

## 4. Phase C — what the project's scheme actually supports

Facts from the repo (paraphrased, not quoted from the sources):

| Question | Answer |
|---|---|
| Variable name | `AG_LS_PROXY` (in the patched binary, instead of `https_proxy`) |
| URL format | **HTTP CONNECT**, `http://127.0.0.1:53129`, **not** `socks5h://` |
| Backup ports | `43129`, `44129`, `45129`, `46129`, `47129`, `48129` |
| System `HTTPS_PROXY` | Not touched: the browser/git go as before |
| TLS | Not decrypted, no certificates installed |
| Tunneled only | `cloudcode-pa.googleapis.com`, `daily-cloudcode-pa.googleapis.com`, `aicode.googleapis.com` |
| Everything else | Goes through a "raw" direct tunnel, including other `*.googleapis.com` and account login |
| DNS on Linux | Only Windows is implemented in the upstream port: NRPT + `:53` relay; there is no Linux DNS layer |
| Built-in exits / group proxy | The server side is closed; only the client is in the open source |

Separately, in `endpoint.rs`: the patched literal was `httpproxy.getEnvAny("HTTPS_PROXY", "https_proxy")`; the endpoint that actually works is `https://daily-cloudcode-pa.googleapis.com`, the CLI variable `CLOUD_CODE_URL`, and the IDE setting `jetski.cloudCodeUrl`. `cloudcode-pa` does not use the substituted route.

---

## 5. Phase D — why proxy mode did not fully help

State at the time of the check:

- `ag_proxy` was listening on `127.0.0.1:53129` as the dinit service `ag-unlocker-proxy` (`/home/main/.local/share/agunlocker/ag_proxy --proxy`).
- `~/.local/share/agunlocker/settings.json`: `dns=true`, `local_proxy=true`, `builtin_exits=true`, `group_proxy=true`, `own_proxy=http://127.0.0.1:8888`, `own_proxy_enabled=true` (the key and the rest are replaced here and in the docs).
- `gate.json`: route `напрямую` (direct), `tunnel:false`, while `builtin_exits`, `own_proxy`, `group_proxy`, and VPN were `usable:false`.
- `forwarder.log`: `встроенный выход #N не отвечает: прокси отказал: HTTP/1.1 400 Bad Request`, `напрямую … Network is unreachable`, `region-400 … (daily-cloudcode-pa.googleapis.com)`.

Checking our own proxy at `127.0.0.1:8888` showed that it was a Python frontend, `gemini_egress.py`, hooked to sing-box at `:1080`. We created a test sing-box config, but both vmess nodes answered `context deadline exceeded` in urltest. A direct `curl` through `1080` was reset, and through `8888` it gave a TLS wrong-version error. The test process and config were removed afterwards.

**Conclusion:** it is safer not to depend on `8888`/sing-box and the built-in exits. A DNS level is needed.

---

## 6. Phase E — finding a working DNS answer

### 6.1 dns-ai.ru (DoH)

Requests to `https://dns.dns-ai.ru/dns-query` with a forced `--resolve dns.dns-ai.ru:443:194.87.196.13`:

| Domain | Answer |
|---|---|
| `aicode.googleapis.com` | real Google `172.217.x.x` |
| `daily-cloudcode-pa.googleapis.com` | `109.120.131.200`, `89.169.55.148`, TTL 120 |
| `cloudcode-pa.googleapis.com` | `109.120.131.200`, `89.169.55.148`, TTL 120 |

But direct TLS to `109.x` / `89.x` **timed out**. So there is substitution, but no working backend.

### 6.2 geohide (UDP)

Requests to `37.230.192.51:53`:

| Domain | Answer |
|---|---|
| `aicode.googleapis.com` | `193.233.112.88`, `193.233.112.67`, `159.194.200.33`, `193.233.112.68`, TTL 60 |
| `daily-cloudcode-pa.googleapis.com` | the same addresses |
| `cloudcode-pa.googleapis.com` | real Google `172.217.x.x` |

TLS check:

```bash
curl --resolve aicode.googleapis.com:443:193.233.112.88 \
     https://aicode.googleapis.com/ -o /dev/null -w '%{http_code}\n'
curl --resolve daily-cloudcode-pa.googleapis.com:443:193.233.112.88 \
     https://daily-cloudcode-pa.googleapis.com/ -o /dev/null -w '%{http_code}\n'
```

Both returned `404` — that is, TLS/SNI with the working address passes and the service responds. `193.233.112.88` was chosen as the primary address.

### 6.3 Why `/etc/hosts` came first

Since the Linux branch of upstream does not install a DNS relay, entries in `/etc/hosts` became a quick check step:

```text
193.233.112.88 aicode.googleapis.com
193.233.112.88 daily-cloudcode-pa.googleapis.com
```

This really did remove the RU error, but it is a **static workaround**, not "configured DNS". That is why it was removed later.

---

## 7. Phase F — the final DNS mode

### 7.1 Backups

```bash
sudo -n cp -a /etc/resolv.conf /tmp/opencode/resolv.conf.before-dns
cp -a ~/.local/share/agunlocker/settings.json /tmp/opencode/ag-settings-with-dns.json
```

### 7.2 `ag_proxy` settings

In `~/.local/share/agunlocker/settings.json` we set:

```json
{
  "dns": true,
  "local_proxy": false,
  "disabled_providers": ["dns-ai.ru"],
  "custom_dns": "37.230.192.51",
  "rotate_providers": false,
  "provider_order": ["свой DNS", "dns-ai.ru", "geohide.ru", "comss.one"]
}
```

Logic:

- `rotate_providers=false` + `provider_order` with `свой DNS` ("own DNS") first ⇒ only the custom geohide resolver is queried;
- `dns-ai.ru` in `disabled_providers` ⇒ its dead `109.x` addresses do not take part;
- `local_proxy=false` ⇒ `loopback::active()` stays false, so LS receives **real substituted IPs**, not `127.65.71.x`;
- the other keys (`license_key`, `own_proxy`, `builtin_exits`, etc.) were left as they were.

### 7.3 Wrapper without proxy variables

`~/.local/bin/antigravity-proxy` was rewritten:

```sh
#!/bin/sh
# DNS-layer mode: gate hosts are substituted by ag_proxy's local DNS relay
# on 127.0.0.53 (custom resolver 37.230.192.51 in ag_proxy settings).
unset AG_LS_PROXY HTTPS_PROXY https_proxy
exec /usr/bin/antigravity "$@"
```

`Exec=` in the `.desktop` file was left pointing to this wrapper.

### 7.4 Full relay instead of the dinit service

The regular dinit unit started only `--proxy`. We stopped it and launched full mode:

```bash
dinitctl stop ag-unlocker-proxy || true
sudo -n env HOME=/home/main XDG_DATA_HOME=/home/main/.local/share \
  setsid nohup /home/main/.local/share/agunlocker/ag_proxy --dns-forwarder \
  > /tmp/opencode/ag-dns-forwarder.log 2>&1 < /dev/null &
```

Listening on:

```text
UDP 127.0.0.53:53
TCP 127.0.0.1:53129
TCP 127.65.71.1/2/3:443   # bound, but inactive when local_proxy=false
```

The relay log had a message that `AG_LS_PROXY` was cleared because the local proxy is disabled in the settings.

The hidden flag `--dns-forwarder` is described in `src/background.rs` and handled in `src/main.rs` before the UI starts; on Linux it works too, although the standard Linux installer does not install it.

### 7.5 System DNS

`/etc/resolv.conf`:

```text
nameserver 127.0.0.53
nameserver 1.1.1.1
nameserver 8.8.8.8
```

The old entries in `/etc/hosts` were removed so that DNS is actually used.

### 7.6 Restart

Address-based kill again (see §3.1), then:

```bash
setsid nohup /home/main/.local/bin/antigravity-proxy \
  > /tmp/opencode/antigravity-launch.log 2>&1 < /dev/null &
```

---

## 8. Phase G — what verification showed

```bash
getent ahostsv4 daily-cloudcode-pa.googleapis.com aicode.googleapis.com
```

```text
193.233.112.88 daily-cloudcode-pa.googleapis.com
193.233.112.88 aicode.googleapis.com
```

`cloudcode-pa.googleapis.com` remained on the real `172.217.x`, and `www.google.com` on `142.251.x`.

LS environment:

```bash
tr '\0' '\n' < /proc/7500/environ | grep -i proxy || echo 'no proxy vars'
```

No proxy variables in `.env`, and the exe is the patched hash.

Fresh log after the restart:

```bash
wc -l ~/.config/Antigravity/logs/language_server.log
grep -c 'Detected location: RU' ~/.config/Antigravity/logs/language_server.log
grep -c 'AICode FetchConfig failed' ~/.config/Antigravity/logs/language_server.log
grep -n 'streamGenerateContent.*ResponseID' ~/.config/Antigravity/logs/language_server.log
```

At the time of the last check: `176` lines, `0`, `0`, and two successful lines with `ResponseID`.

The relay log had entries like:

```text
substituted daily-cloudcode-pa.googleapis.com [свой DNS]
substituted aicode.googleapis.com [свой DNS]
PASSTHROUGH cloudcode-pa.googleapis.com [свой DNS]
race www.google.com heard [свой DNS]
модель ответила (x1) — маршрут «не наш»
```

---

## 9. What remained imperfect

- `PERMISSION_DENIED (code 403): remote agents are not available for this account yet` — the account's remote-agent directory. This is **not** a regional error and was present before the DNS setup.
- Built-in exits / group proxy in `gate.json` are still `usable:false`, and `forwarder.log` still shows `400 Bad Request` from them.
- dns-ai.ru is useless as a fallback while its substituted IPs do not respond.
- Static `/etc/hosts` entries were deliberately removed: if geohide changes IPs they go stale, while the DNS relay updates its answers itself.

---

## 10. Revert

The full order is in [`04-REVERT.md`](04-REVERT.md). Briefly: restore the `resolv.conf` and `settings.json` backups, stop `--dns-forwarder`, bring `ag-unlocker-proxy` back up, restore the wrapper/desktop file, and use `--unpatch-root` if needed.

---

## 11. Postscript: Variant C became the working setup

After this report was written, both relays degraded: the local CONNECT relay timed out and every geohide/dns-ai substituted IP used by the DNS relay became unreachable. `agy --log-file` showed that the **direct** connection with the patched binary worked (`fetchAvailableModels`, no TLS errors), while the same CLI forced through `AG_LS_PROXY=http://127.0.0.1:53129` failed with `TLS handshake timeout`.

The final setup therefore keeps the patch but removes the broken proxy: only the three gate hostnames are pinned in `/etc/hosts` to a working dns-ai serial-9 address (`31.58.216.201`), both Antigravity and `agy` use wrappers that unset proxy variables, the relay is stopped with auto-restart disabled, and global DNS stays on `1.1.1.1`/`8.8.8.8`. See [`07-DIRECT-HOSTS-MODE.md`](07-DIRECT-HOSTS-MODE.md) for the current procedure and [`09-agy-debug.sh`](../Linux/scripts/09-agy-debug.sh) for CLI diagnostics. Variants A and B are kept above because they worked earlier and may work again if upstream addresses change.
