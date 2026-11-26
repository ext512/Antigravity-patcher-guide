# 02 — DNS-режим (рабочий финальный вариант)

На Linux upstream не ставит DNS-слой, но собранный бинарник поддерживает скрытый флаг `--dns-forwarder`. Мы используем его напрямую.

## Идея

Вместо того чтобы просить LS идти через локальный CONNECT-прокси, мы подменяем DNS-ответы только для gate-доменов. Компилятор Go в `language_server` обращается к системе резолверов; первым в `/etc/resolv.conf` стоит локальный relay `127.0.0.53`.

## Итоговая конфигурация

| Файл | Значение |
|---|---|
| `~/.local/share/agunlocker/settings.json` | `dns=true`, `local_proxy=false`, `rotate_providers=false`, `disabled_providers=["dns-ai.ru"]`, `custom_dns="37.230.192.51"` |
| `/etc/resolv.conf` | `nameserver 127.0.0.53`, затем `1.1.1.1`, `8.8.8.8` |
| `~/.local/bin/antigravity-proxy` | `unset AG_LS_PROXY HTTPS_PROXY https_proxy; exec /usr/bin/antigravity "$@"` |
| `~/.local/share/applications/antigravity.desktop` | `Exec=/home/main/.local/bin/antigravity-proxy %U` |
| `/etc/hosts` | статические записи Antigravity **удалены** |
| Процесс | `ag_proxy --dns-forwarder`, root, `HOME=/home/main XDG_DATA_HOME=/home/main/.local/share` |

## Запуск вручную

```bash
dinitctl stop ag-unlocker-proxy || true
sudo -n env HOME=/home/main XDG_DATA_HOME=/home/main/.local/share \
  setsid nohup /home/main/.local/share/agunlocker/ag_proxy --dns-forwarder \
  > /tmp/opencode/ag-dns-forwarder.log 2>&1 < /dev/null &
```

Или готовым сценарием:

```bash
Linux/scripts/04-dns-mode.sh
Linux/scripts/05-restart-antigravity.sh
Linux/scripts/06-verify.sh
```

## Что должно получиться

```text
getent ahostsv4 daily-cloudcode-pa.googleapis.com
193.233.112.88 ...

getent ahostsv4 aicode.googleapis.com
193.233.112.88 ...

getent ahostsv4 cloudcode-pa.googleapis.com
172.217.x.x ...        # настоящий Google, подмены нет
```

В `/tmp/opencode/ag-dns-forwarder.log`: `substituted ... [свой DNS]`, `PASSTHROUGH cloudcode-pa...`, `модель ответила`.

В свежем `language_server.log`: `Detected location: RU` = 0, `AICode FetchConfig failed` = 0, есть строки `streamGenerateContent?alt=sse ... ResponseID: ...`.

## Почему `local_proxy=false`

Если `local_proxy=true`, reley начинает выдавать loopback-адреса `127.65.71.x` и ждёт, что TLS-termination сделает локальный прокси. В нашем случае надёжнее было получить настоящий подставленный IP geohide сразу. Это и дало рабочий SNI/TLS.

## Важно про резолвер

`37.230.192.51` — конкретный UDP-резолвер geohide, который в момент проверки отдавал рабочие `193.233.112.88` и т.д. Если он перестанет отвечать, замените `custom_dns` в `settings.json` на другой актуальный адрес из вашего провайдера DNS.
