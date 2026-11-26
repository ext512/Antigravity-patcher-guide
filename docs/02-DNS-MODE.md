# 02 — DNS mode (the working final variant)

On Linux, upstream does not install a DNS layer, but the built binary supports the hidden flag `--dns-forwarder`. We use it directly.

## Idea

Instead of asking LS to go through a local CONNECT proxy, we substitute DNS answers only for the gate domains. The Go compiler in `language_server` uses the system resolvers, and a local relay at `127.0.0.53` is first in `/etc/resolv.conf`.

## Final configuration

| File | Value |
|---|---|
| `~/.local/share/agunlocker/settings.json` | `dns=true`, `local_proxy=false`, `rotate_providers=false`, `disabled_providers=["dns-ai.ru"]`, `custom_dns="37.230.192.51"` |
| `/etc/resolv.conf` | `nameserver 127.0.0.53`, then `1.1.1.1`, `8.8.8.8` |
| `~/.local/bin/antigravity-proxy` | `unset AG_LS_PROXY HTTPS_PROXY https_proxy; exec /usr/bin/antigravity "$@"` |
| `~/.local/share/applications/antigravity.desktop` | `Exec=/home/main/.local/bin/antigravity-proxy %U` |
| `/etc/hosts` | static Antigravity entries **removed** |
| Process | `ag_proxy --dns-forwarder`, root, `HOME=/home/main XDG_DATA_HOME=/home/main/.local/share` |

## Starting manually

```bash
dinitctl stop ag-unlocker-proxy || true
sudo -n env HOME=/home/main XDG_DATA_HOME=/home/main/.local/share \
  setsid nohup /home/main/.local/share/agunlocker/ag_proxy --dns-forwarder \
  > /tmp/opencode/ag-dns-forwarder.log 2>&1 < /dev/null &
```

Or with the ready-made scripts:

```bash
Linux/scripts/04-dns-mode.sh
Linux/scripts/05-restart-antigravity.sh
Linux/scripts/06-verify.sh
```

## What you should get

```text
getent ahostsv4 daily-cloudcode-pa.googleapis.com
193.233.112.88 ...

getent ahostsv4 aicode.googleapis.com
193.233.112.88 ...

getent ahostsv4 cloudcode-pa.googleapis.com
172.217.x.x ...        # genuine Google, no substitution
```

In `/tmp/opencode/ag-dns-forwarder.log`: `substituted ... [свой DNS]`, `PASSTHROUGH cloudcode-pa...`, and `модель ответила (x1) — маршрут «не наш»` ("the model replied"; route "not ours").

In a fresh `language_server.log`: `Detected location: RU` = 0, `AICode FetchConfig failed` = 0, and there are `streamGenerateContent?alt=sse ... ResponseID: ...` lines.

## Why `local_proxy=false`

If `local_proxy=true`, the relay starts handing out loopback addresses `127.65.71.x` and expects TLS termination to be done by the local proxy. In our case it was more reliable to get the real substituted geohide IP right away. That is what gave us working SNI/TLS.

## Important note about the resolver

`37.230.192.51` is a specific UDP resolver from geohide that, at the time of the check, returned working addresses such as `193.233.112.88`. If it stops responding, replace `custom_dns` in `settings.json` with another current address from your DNS provider.
