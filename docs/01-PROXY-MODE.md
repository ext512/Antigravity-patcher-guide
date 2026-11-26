# 01 — Прокси-режим (запасной)

Это **первый** рабочий вариант, который мы пробовали до DNS. Он подходит, если у вас есть живой upstream-прокси на `127.0.0.1:53129` и вы хотите, чтобы его видел только language server.

## Принцип

- Патч меняет `https_proxy` → `AG_LS_PROXY` в пропатченном бинарнике.
- Системные `HTTPS_PROXY`/`https_proxy` **не меняются**.
- LS читает `AG_LS_PROXY` и ходит через локальный HTTP CONNECT proxy.
- Адрес по умолчанию: `http://127.0.0.1:53129` (не `socks5h://`).
- Через локальный прокси идут только три домена; остальное — напрямую.

## Шаги

```bash
# 1. Wrapper
cat > ~/.local/bin/antigravity-proxy <<'EOF'
#!/bin/sh
AG_LS_PROXY="${AG_LS_PROXY:-http://127.0.0.1:53129}"
export AG_LS_PROXY
exec /usr/bin/antigravity "$@"
EOF
chmod +x ~/.local/bin/antigravity-proxy

# 2. desktop-файл
sed -i 's|^Exec=.*|Exec=/home/main/.local/bin/antigravity-proxy %U|' \
  ~/.local/share/applications/antigravity.desktop

# 3. user drop-in (полезно для systemd-сессий)
mkdir -p ~/.config/environment.d
printf '%s\n' 'AG_LS_PROXY=http://127.0.0.1:53129' \
  > ~/.config/environment.d/ag-unlocker.conf

# 4. поднять локальный прокси
# dinit:
dinitctl start ag-unlocker-proxy
# или systemd user:
systemctl --user enable --now ag-unlocker-proxy

# 5. перезапустить Antigravity
Linux/scripts/05-restart-antigravity.sh
```

## Почему в нашем сеансе этого оказалось мало

- `gate.json` показывал `usable:false` для builtin exits / own proxy / group proxy / VPN.
- `forwarder.log` содержал `HTTP/1.1 400 Bad Request` от встроенных выходов.
- `own_proxy=http://127.0.0.1:8888` цеплялся к неработающему sing-box `:1080`.
- ls_getent возвращал настоящие Google IP для gate-доменов ⇒ сервер видел RU.

Если ваш upstream-прокси рабочий, этого режима достаточно. Проверьте:

```bash
curl -x http://127.0.0.1:53129 https://www.google.com/generate_204 -o /dev/null -w '%{http_code}\n'
```

Ожидаемо `204` (или `404` для gate-хоста — это тоже нормальный признак живого TLS).
