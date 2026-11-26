# 03 — Проверки и ожидаемые результаты

Все команды можно прогнать сценарием `Linux/scripts/06-verify.sh`.

## 1. Бинарник пропатчен

```bash
BIN=/opt/Antigravity/resources/bin/language_server
sha256sum "$BIN"
grep -aoc ineligible  "$BIN"
grep -aoc inexigible  "$BIN"
grep -aoc https_proxy "$BIN"
grep -aoc AG_LS_PROXY "$BIN"
```

Ожидаемо:

```text
5842da19b8727d50be8da310684294941ef2234a1b4b6bf5fb3d4e33d7649085  .../language_server
0
14
0
1
```

> Хэш специфичен для версии `2.33.0` и размера `224658120`. После обновления Antigravity он изменится, но логика счётчиков останется.

## 2. Процесс использует именно этот файл

```bash
PID=$(pgrep -f '/opt/Antigravity/resources/bin/language_server' | head -n1)
readlink /proc/$PID/exe
sha256sum /proc/$PID/exe
tr '\0' '\n' < /proc/$PID/environ | grep -i proxy || echo 'no proxy vars'
```

В DNS-режиме `no proxy vars` — правильно. В proxy-режиме должна быть строка `AG_LS_PROXY=http://127.0.0.1:53129`.

## 3. DNS подмена активна

```bash
getent ahostsv4 daily-cloudcode-pa.googleapis.com aicode.googleapis.com
cat /etc/resolv.conf
ss -lunp | grep 127.0.0.53
ss -ltnp | grep 53129
```

Ожидаемо: первые два домена → `193.233.112.88`, `nameserver 127.0.0.53` первый, UDP-слушатель `:53`, TCP-слушатель `:53129`.

## 4. Региональной ошибки нет

```bash
LOG=~/.config/Antigravity/logs/language_server.log
wc -l "$LOG"
grep -c 'Detected location: RU' "$LOG"
grep -c 'AICode FetchConfig failed' "$LOG"
grep -n 'streamGenerateContent.*ResponseID' "$LOG" | tail -n 5
```

После чистого рестарта: `0` и `0`, плюс строки с `ResponseID`.

> старые строки с RU остаются в ротированном/старом логе; проверяйте именно свежий файл после рестарта.

## 5. Что может остаться

```bash
grep -n 'PERMISSION_DENIED.*remote agents' "$LOG"
```

Это не региональная блокировка.
