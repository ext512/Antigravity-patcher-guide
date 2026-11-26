# 04 — Revert

## Soft revert: DNS → proxy

```bash
# 1. restore proxy-mode settings from backup or manually
python3 - <<'PY'
import json
p = '/home/main/.local/share/agunlocker/settings.json'
d = json.load(open(p))
d['local_proxy'] = True
d['custom_dns'] = ''
d['disabled_providers'] = []
d['rotate_providers'] = True
json.dump(d, open(p, 'w'), ensure_ascii=False, indent=2)
PY

# 2. stop the DNS relay
sudo -n pkill -f '/ag_proxy --dns-forwarder' || true

# 3. start the regular proxy service
dinitctl start ag-unlocker-proxy || systemctl --user enable --now ag-unlocker-proxy

# 4. restore resolv.conf
sudo -n cp -a /tmp/opencode/resolv.conf.before-dns /etc/resolv.conf

# 5. restore the wrapper from Linux/assets/antigravity-proxy.proxy.sh
install -m 0755 Linux/assets/antigravity-proxy.proxy.sh ~/.local/bin/antigravity-proxy
Linux/scripts/05-restart-antigravity.sh
```

## Full patch revert

```bash
sudo -n /tmp/confeden_agy/target/release/ag_unlocker --unpatch-root /opt/Antigravity
```

Or if a `.bak` was saved:

```bash
sudo -n mv /opt/Antigravity/resources/bin/language_server.bak \
          /opt/Antigravity/resources/bin/language_server
```

## What to restore from backups

| Backup | Destination |
|---|---|
| `/tmp/opencode/resolv.conf.before-dns` | `/etc/resolv.conf` |
| `/tmp/opencode/ag-settings-with-dns.json` | `~/.local/share/agunlocker/settings.json` |
| `language_server.bak` | `/opt/Antigravity/resources/bin/language_server` |

If you removed `/tmp/opencode` before publishing, make new backups **before** making any changes:

```bash
sudo -n cp -a /etc/resolv.conf ~/ag-guide-backups/resolv.conf
cp -a ~/.local/share/agunlocker/settings.json ~/ag-guide-backups/settings.json
sudo -n cp -a /opt/Antigravity/resources/bin/language_server \
   /opt/Antigravity/resources/bin/language_server.bak
```
