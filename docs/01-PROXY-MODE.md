# 01 — Proxy mode (fallback)

This is the **first** working variant we tried before DNS. It suits you if you have a live upstream proxy at `127.0.0.1:53129` and want only the language server to see it.

## Principle

- The patch changes `https_proxy` → `AG_LS_PROXY` in the patched binary.
- The system `HTTPS_PROXY`/`https_proxy` are **not changed**.
- LS reads `AG_LS_PROXY` and goes through a local HTTP CONNECT proxy.
- The default address is `http://127.0.0.1:53129` (not `socks5h://`).
- Only three domains go through the local proxy; everything else goes direct.

## Steps

```bash
# 1. Wrapper
cat > ~/.local/bin/antigravity-proxy <<'EOF'
#!/bin/sh
AG_LS_PROXY="${AG_LS_PROXY:-http://127.0.0.1:53129}"
export AG_LS_PROXY
exec /usr/bin/antigravity "$@"
EOF
chmod +x ~/.local/bin/antigravity-proxy

# 2. desktop file
sed -i 's|^Exec=.*|Exec=/home/main/.local/bin/antigravity-proxy %U|' \
  ~/.local/share/applications/antigravity.desktop

# 3. user drop-in (useful for systemd sessions)
mkdir -p ~/.config/environment.d
printf '%s\n' 'AG_LS_PROXY=http://127.0.0.1:53129' \
  > ~/.config/environment.d/ag-unlocker.conf

# 4. start the local proxy
# dinit:
dinitctl start ag-unlocker-proxy
# or systemd user:
systemctl --user enable --now ag-unlocker-proxy

# 5. restart Antigravity
Linux/scripts/05-restart-antigravity.sh
```

## Why it was not enough in our session

- `gate.json` showed `usable:false` for built-in exits / own proxy / group proxy / VPN.
- `forwarder.log` contained `HTTP/1.1 400 Bad Request` from the built-in exits.
- `own_proxy=http://127.0.0.1:8888` was hooked to a non-working sing-box at `:1080`.
- `ls_getent` returned real Google IPs for the gate domains ⇒ the server saw RU.

If your upstream proxy works, this mode is enough. Check it with:

```bash
curl -x http://127.0.0.1:53129 https://www.google.com/generate_204 -o /dev/null -w '%{http_code}\n'
```

Expected `204` (or `404` for the gate host — that is also a normal sign of live TLS).
