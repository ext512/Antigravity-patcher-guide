# 05 — Common problems

| Symptom | Cause | What to do |
|---|---|---|
| `Detected location: RU` in a fresh log | LS received a real Google IP for the gate domains | Check `getent`; if it is not `193.233.112.88`, the relay is not listening or `resolv.conf` is not first; restart `04-dns-mode.sh` |
| `Detected location: RU` persists after a restart | The old LS process was not killed | `Linux/scripts/05-restart-antigravity.sh`, then check `pgrep -af language_server` |
| `AICode FetchConfig failed … 403` | dns-ai.ru returned dead `109.x` addresses, or geohide changed its IP | Update `custom_dns`, restart the relay, check TLS with `curl --resolve` |
| `Bad Gateway` from local `:53129` | Proxy mode is enabled but the upstream is broken | Switch to DNS mode (`02-DNS-MODE.md`) |
| `PERMISSION_DENIED … remote agents` | Server-side check of the agent catalog | This is not the region; it can only be fixed on the service/account side |
| `text file busy` while patching | LS or the IDE is holding the file | Kill the processes before patching; the patcher on Windows can clear the lock, on Linux it cannot |
| The patcher says "signature not found" | Already patched, or the version changed significantly | Compare the counters; for a new version, back up and analyze again |
| Antigravity will not start after the wrapper | Incorrect `Exec=` or missing +x | `chmod +x ~/.local/bin/antigravity-proxy`, check with `desktop-file-validate` |
| systemd user does not see the env | The dinit session does not read `environment.d` | Use the wrapper anyway — it sets/unsets the variable on every launch |

## Useful commands

```bash
# which processes actually hold the binary
sudo -n lsof /opt/Antigravity/resources/bin/language_server

# listeners
ss -lunp | grep -E '127.0.0.53|:53 '
ss -ltnp | grep -E '53129|127.65.71'

# relay log
tail -f /tmp/opencode/ag-dns-forwarder.log

# language server log
tail -f ~/.config/Antigravity/logs/language_server.log
```
