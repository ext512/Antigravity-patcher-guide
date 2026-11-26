# 05 — Типичные проблемы

| Симптом | Причина | Что делать |
|---|---|---|
| `Detected location: RU` в свежем логе | LS получил настоящий Google IP для gate-доменов | Проверьте `getent`; если не `193.233.112.88` — relay не слушает или `resolv.conf` не первым; перезапустите `04-dns-mode.sh` |
| `Detected location: RU` сохраняется после рестарта | Старый процесс LS не убит | `Linux/scripts/05-restart-antigravity.sh`, затем проверьте `pgrep -af language_server` |
| `AICode FetchConfig failed … 403` | dns-ai.ru отдал мёртвые `109.x`, либо geohide изменил IP | Обновите `custom_dns`, перезапустите relay, проверьте TLS через `curl --resolve` |
| `Bad Gateway` от локального `:53129` | Прокси-режим включён, но upstream битый | Перейдите в DNS-режим (`02-DNS-MODE-RUS.md`) |
| `PERMISSION_DENIED … remote agents` | Серверная проверка каталога агентов | Это не регион; лечится только на стороне сервиса/аккаунта |
| `text file busy` при патче | LS или IDE держит файл | Убейте процессы перед патчем; патчер на Windows умеет снимать блокировку, на Linux — нет |
| Патч говорит «сигнатура не найдена» | Уже пропатчено или версия сильно изменилась | Сверьте счётчики; для новой версии — бэкап и новый анализ |
| Antigravity не стартует после wrapper | Неправильный `Exec=` или нет +x | `chmod +x ~/.local/bin/antigravity-proxy`, проверьте `desktop-file-validate` |
| systemd user не видит env | dinit-сеанс не читает `environment.d` | Всё равно используйте wrapper — он выставляет/снимает переменную при каждом запуске |

## Полезные команды

```bash
# какие процессы реально держат бинарник
sudo -n lsof /opt/Antigravity/resources/bin/language_server

# слушатели
ss -lunp | grep -E '127.0.0.53|:53 '
ss -ltnp | grep -E '53129|127.65.71'

# лог relay
tail -f /tmp/opencode/ag-dns-forwarder.log

# лог LS
tail -f ~/.config/Antigravity/logs/language_server.log
```
