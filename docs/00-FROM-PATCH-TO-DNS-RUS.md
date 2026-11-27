# 00 — От патча до DNS: полный хронологический разбор

Это не «теоретическая инструкция», а конспект реального сеанса. Все значения, пути и выводы ниже — с локальной машины с Artix Linux и Antigravity 2.33.0. Где были секреты (ключ, CSRF, `host_bridge_token`, реальные IP провайдера) — оставлены заглушки.

---

## 0. Кратко, что в итоге получилось

1. Сначала **вернули стоковый** `language_server` из `.bak`.
2. Собрали патчер из репо `confeden/Antigravity` и наложили патч.
3. Убедились, что патч применён: хэш, счётчики `ineligible`/`inexigible`, `https_proxy`/`AG_LS_PROXY`.
4. Перезапустили Antigravity и убедились, что он реально использует пропатченный бинарник.
5. Сначала настроили **прокси-режим** через `AG_LS_PROXY=http://127.0.0.1:53129`, но встроенные выходы оказались битыми.
6. Изучили DNS-слой репо и переключились на **DNS-режим**: локальный релей `127.0.0.53:53`, кастомный резолвер geohide `37.230.192.51`, подмена Only двух gate-доменов.
7. После перезапуска `Detected location: RU` в свежем логе больше нет, а запросы к `daily-cloudcode-pa.googleapis.com/v1internal:streamGenerateContent` возвращают `ResponseID`.

---

## 1. Исходное состояние и ограничения окружения

| Параметр | Значение |
|---|---|
| ОС | Artix Linux (dinit, не systemd в качестве основного менеджера сессий) |
| Antigravity | Desktop `2.33.0`, установлен в `/opt/Antigravity` (root:root) |
| Целевой бинарник | `/opt/Antigravity/resources/bin/language_server`, `224658120` байт |
| user | `main`, uid 1000; `sudo -n` работает без пароля |
| Инструменты | `cargo`/`rustc` 1.100.0, `objdump`, `gdb`, `xxd`, `python3`, `curl`, `getent` |
| Upstream repo | `https://github.com/confeden/Antigravity`, HEAD `836fe24` |
| Лог LS | `/home/main/.config/Antigravity/logs/language_server.log` |

Важно: каталог `/opt/Antigravity` принадлежит `root`, поэтому любая запись/переименование требует `sudo`.

---

## 2. Фаза A — восстановление стока и патч

### 2.1 Зачем вообще восстанавливали

До этого бинарник уже был пропатчен в предыдущем прогоне, и рядом оставался `.bak`. Чтобы патчить «чисто» и сравнить хэши, сначала вернули сток:

```bash
sudo -n mv /opt/Antigravity/resources/bin/language_server.bak \
          /opt/Antigravity/resources/bin/language_server
```

Обычный `mv` без `sudo` не сработал бы из-за прав. После этого:

```bash
ls -l /opt/Antigravity/resources/bin/language_server
sha256sum /opt/Antigravity/resources/bin/language_server
```

Стоковый хэш:

```text
6bc1f046c4974fb4cfa52733ae7857115cd22af415e1bcfbff8bcadc38bdc97b
```

Для сравнения: хэш уже пропатченного бинарника до восстановления был

```text
b50d10b203522f1387901112dc66c577909c6630ed9ea72959b4d88fa397422f
```

### 2.2 Сборка патчера

```bash
git clone https://github.com/confeden/Antigravity /tmp/confeden_agy
cd /tmp/confeden_agy
git rev-parse HEAD        # 836fe24cf1e78147229b6b28d6eff44d354ae806
which cargo rustc         # /usr/bin/cargo /usr/bin/rustc, версия 1.100.0
cargo build --release
```

Сборка заняла ~5 минут; во время загрузки крейтов были предупреждения `spurious network error … transfer too slow`, но они не критичны. На выходе:

```text
/tmp/confeden_agy/target/release/ag_unlocker
```

При сборке в stderr были служебные сообщения вида:

```text
release canary AGU-E5341-F797D-17437 (v2.35.0)
private routes: relay=false exits=false group=false
```

Это нормально: серверная часть маршрутов в открытом коде отсутствует.

### 2.3 Что именно делает патч (по исходникам, без копирования кода)

В бинарниках ищутся две пары равной длины:

| Было | Стало | Длина | Смысл |
|---|---|---|---|
| `ineligible` | `inexigible` | 10 | снимает проверку «не подходит по региону» |
| `https_proxy` | `AG_LS_PROXY` | 11 | переменная читается только пропатченным LS |

Замена побайтовая, по всему файлу, размер файла не меняется. Если `ineligible` уже нет, а `inexigible` есть — патчер считает файл уже пропатченным и не трогает. Вторая замена необязательна и не фатальна при отсутствии сигнатуры.

Отдельно важно: в дизассембле по адресу `0x84eae9c` сравнение имени делает **не сплошная ASCII-строка**, а две immediate-инструкции:

```text
48 be 69 6e 65 6c 69 67 69 62   movabs rsi, 0x626967696c656e69   ; "ineligib"
...
cmp QWORD PTR [rbx], rsi
cmp WORD  PTR [rbx+0x8], 0x656c                                ; "le"
```

Поэтому текстовый `replace_all(b"ineligible", b"inexigible")` этот конкретный compare **не меняет** — и это ожидаемо. Патч меняет data-строки/дескрипторы; счётчик `inexigible` после патча равен 14, а не 15.

### 2.4 Сам патч

```bash
sudo -n /tmp/confeden_agy/target/release/ag_unlocker --patch-root /opt/Antigravity
```

Вывод дословно:

```text
OK	Antigravity Desktop
PROXYVAR	1	0
```

`PROXYVAR 1 0` означает: на хотя бы одной цели переменная выставлена, retryable I/O-ошибок нет.

### 2.5 Проверка после патча

```bash
sha256sum /opt/Antigravity/resources/bin/language_server
grep -aoc ineligible  /opt/Antigravity/resources/bin/language_server
grep -aoc inexigible  /opt/Antigravity/resources/bin/language_server
grep -aoc https_proxy /opt/Antigravity/resources/bin/language_server
grep -aoc AG_LS_PROXY /opt/Antigravity/resources/bin/language_server
find /opt/Antigravity -name '*.agtmp' -o -name '*.bak'
```

Результат:

```text
sha256  5842da19b8727d50be8da310684294941ef2234a1b4b6bf5fb3d4e33d7649085
ineligible  0
inexigible  14
https_proxy 0
AG_LS_PROXY 1
```

`.agtmp` / `.bak` не осталось.

---

## 3. Фаза B — первый запуск и прокси-режим

### 3.1 Убийство старых процессов

Перед перезапуском выполнялся адресный kill по `/proc/*/cmdline`, чтобы не тронуть OpenCode иchrome crashpad handlers:

```bash
python3 - <<'PY'
import os, signal

BAD = ('/opt/Antigravity', 'language_server')

# не убиваем собственных предков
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

В первый раз `targets=0` (ничего не висело), позже перед финальным рестартом — `targets=20 survivors=[]`.

### 3.2 Запуск через wrapper с `AG_LS_PROXY`

Создали `/home/main/.local/bin/antigravity-proxy`:

```sh
#!/bin/sh
AG_LS_PROXY="${AG_LS_PROXY:-http://127.0.0.1:53129}"
export AG_LS_PROXY
exec /usr/bin/antigravity "$@"
```

И заменили в `~/.local/share/applications/antigravity.desktop`:

```ini
Exec=/home/main/.local/bin/antigravity-proxy %U
```

Запуск:

```bash
chmod +x /home/main/.local/bin/antigravity-proxy
setsid nohup /home/main/.local/bin/antigravity-proxy \
  > /tmp/opencode/antigravity-launch.log 2>&1 < /dev/null &
```

Проверка показала:

- LS `/proc/<pid>/exe` → `/opt/Antigravity/resources/bin/language_server`;
- хэш совпадает с patched;
- в окружении LS есть `AG_LS_PROXY=http://127.0.0.1:53129`;
- но в логе оставались `Detected location: RU`.

---

## 4. Фаза C — что на самом деле умеет схема проекта

Факты из репо (пересказ, не цитирование исходников):

| Вопрос | Ответ |
|---|---|
| Имя переменной | `AG_LS_PROXY` (вpatched-бинарнике вместо `https_proxy`) |
| Формат URL | **HTTP CONNECT**, `http://127.0.0.1:53129`, **не** `socks5h://` |
| Запасные порты | `43129`, `44129`, `45129`, `46129`, `47129`, `48129` |
| Системный `HTTPS_PROXY` | Не трогается: браузер/git идут как раньше |
| TLS | Не расшифровывается, сертификаты не ставятся |
| Тоннелируются только | `cloudcode-pa.googleapis.com`, `daily-cloudcode-pa.googleapis.com`, `aicode.googleapis.com` |
| Всё остальное | Идёт «сырым»-direct туннелем, включая другие `*.googleapis.com` и вход в аккаунт |
| DNS на Linux | В upstream-порту **реализован только Windows**: NRPT + `:53` relay; Linux DNS-слоя нет |
| Встроенные выходы / групповой прокси | Серверная часть закрыта; в open source только клиент |

Отдельно в `endpoint.rs`: patched-литерал был `httpproxy.getEnvAny("HTTPS_PROXY", "https_proxy")`; endpoint, который реально работает — `https://daily-cloudcode-pa.googleapis.com`, CLI-переменная `CLOUD_CODE_URL`, IDE-настройка `jetski.cloudCodeUrl`. `cloudcode-pa` подставленным маршрутом не пользуется.

---

## 5. Фаза D — почему прокси-режим не спас полностью

Состояние на момент проверки:

- `ag_proxy` слушал `127.0.0.1:53129` как dinit-сервис `ag-unlocker-proxy` (`/home/main/.local/share/agunlocker/ag_proxy --proxy`).
- `~/.local/share/agunlocker/settings.json`: `dns=true`, `local_proxy=true`, `builtin_exits=true`, `group_proxy=true`, `own_proxy=http://127.0.0.1:8888`, `own_proxy_enabled=true` (ключ и прочее здесь и в доке заменены).
- `gate.json`: маршрут `напрямую`, `tunnel:false`, а `builtin_exits`, `own_proxy`, `group_proxy`, VPN — `usable:false`.
- `forwarder.log`: `встроенный выход #N не отвечает: прокси отказал: HTTP/1.1 400 Bad Request`, `напрямую … Network is unreachable`, `region-400 … (daily-cloudcode-pa.googleapis.com)`.

Проверка собственного прокси `127.0.0.1:8888` показала, что это Python-фронт `gemini_egress.py`, который цепляется к sing-box `:1080`. Создали тестовый конфиг s sing-box, но оба vmess-нода отвечали `context deadline exceeded` в urltest. Прямой `curl` через `1080` сбрасывался, через `8888` давал TLS wrong version. Тестовый процесс и конфиг потом удалили.

**Вывод:** безопаснее не зависеть от `8888`/sing-box и встроенных выходов. Нужен DNS-уровень.

---

## 6. Фаза E — поиск рабочего DNS-ответа

### 6.1 dns-ai.ru (DoH)

Запросы к `https://dns.dns-ai.ru/dns-query` с принудительным `--resolve dns.dns-ai.ru:443:194.87.196.13`:

| Домен | Ответ |
|---|---|
| `aicode.googleapis.com` | настоящие Google `172.217.x.x` |
| `daily-cloudcode-pa.googleapis.com` | `109.120.131.200`, `89.169.55.148`, TTL 120 |
| `cloudcode-pa.googleapis.com` | `109.120.131.200`, `89.169.55.148`, TTL 120 |

Но прямой TLS к `109.x` / `89.x` **таймаутился**. Значит, подмена есть, а рабочий бэкенд — нет.

### 6.2 geohide (UDP)

Запросы на `37.230.192.51:53`:

| Домен | Ответ |
|---|---|
| `aicode.googleapis.com` | `193.233.112.88`, `193.233.112.67`, `159.194.200.33`, `193.233.112.68`, TTL 60 |
| `daily-cloudcode-pa.googleapis.com` | те же адреса |
| `cloudcode-pa.googleapis.com` | настоящие Google `172.217.x.x` |

Проверка TLS:

```bash
curl --resolve aicode.googleapis.com:443:193.233.112.88 \
     https://aicode.googleapis.com/ -o /dev/null -w '%{http_code}\n'
curl --resolve daily-cloudcode-pa.googleapis.com:443:193.233.112.88 \
     https://daily-cloudcode-pa.googleapis.com/ -o /dev/null -w '%{http_code}\n'
```

Оба дали `404` — то есть TLS/SNI с working-адресом проходит, сервис отвечает. Адрес `193.233.112.88` выбран как основной.

### 6.3 Почему сначала были `/etc/hosts`

Поскольку Linux-ветка upstream не ставит DNS-релей, быстрым проверочным шагом стали записи:

```text
193.233.112.88 aicode.googleapis.com
193.233.112.88 daily-cloudcode-pa.googleapis.com
```

Это действительно убрало RU-ошибку, но это **статический костыль**, а не «настроенный DNS». Поэтому позже он был удалён.

---

## 7. Фаза F — финальный DNS-режим

### 7.1 Бэкапы

```bash
sudo -n cp -a /etc/resolv.conf /tmp/opencode/resolv.conf.before-dns
cp -a ~/.local/share/agunlocker/settings.json /tmp/opencode/ag-settings-with-dns.json
```

### 7.2 Настройки `ag_proxy`

В `~/.local/share/agunlocker/settings.json` выставлено:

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

Логика:

- `rotate_providers=false` + `provider_order` с «свой DNS» первым ⇒ опрашивается только кастомный geohide;
- `dns-ai.ru` в `disabled_providers` ⇒ его мёртвые `109.x` не участвуют;
- `local_proxy=false` ⇒ `loopback::active()` остаётся ложным, поэтому LS получает **реальные подставленные IP**, а не `127.65.71.x`;
- остальные ключи (`license_key`, `own_proxy`, `builtin_exits` и т.д.) оставлены как были.

### 7.3 Wrapper без прокси-переменных

`~/.local/bin/antigravity-proxy` переписан:

```sh
#!/bin/sh
# DNS-layer mode: gate hosts are substituted by ag_proxy's local DNS relay
# on 127.0.0.53 (custom resolver 37.230.192.51 in ag_proxy settings).
unset AG_LS_PROXY HTTPS_PROXY https_proxy
exec /usr/bin/antigravity "$@"
```

`Exec=` в `.desktop` остался на этот wrapper.

### 7.4 Полный relay вместо dinit-сервиса

Обычный dinit-юнит поднимал только `--proxy`. Остановили его и запустили полный режим:

```bash
dinitctl stop ag-unlocker-proxy || true
sudo -n env HOME=/home/main XDG_DATA_HOME=/home/main/.local/share \
  setsid nohup /home/main/.local/share/agunlocker/ag_proxy --dns-forwarder \
  > /tmp/opencode/ag-dns-forwarder.log 2>&1 < /dev/null &
```

Слушает:

```text
UDP 127.0.0.53:53
TCP 127.0.0.1:53129
TCP 127.65.71.1/2/3:443   # bound, но неактивно при local_proxy=false
```

В логе relay было сообщение, что `AG_LS_PROXY` снята, потому что локальный прокси выключен в настройках.

Скрытый флаг `--dns-forwarder` описан в `src/background.rs` и обрабатывается в `src/main.rs` до запуска UI; на Linux он тоже работает, хотя штатный Linux-инсталлер его не ставит.

### 7.5 Системный DNS

`/etc/resolv.conf`:

```text
nameserver 127.0.0.53
nameserver 1.1.1.1
nameserver 8.8.8.8
```

Старые записи в `/etc/hosts` удалены, чтобы DNS действительно использовался.

### 7.6 Перезапуск

Опять адресный kill (см. §3.1), затем:

```bash
setsid nohup /home/main/.local/bin/antigravity-proxy \
  > /tmp/opencode/antigravity-launch.log 2>&1 < /dev/null &
```

---

## 8. Фаза G — что показала проверка

```bash
getent ahostsv4 daily-cloudcode-pa.googleapis.com aicode.googleapis.com
```

```text
193.233.112.88 daily-cloudcode-pa.googleapis.com
193.233.112.88 aicode.googleapis.com
```

`cloudcode-pa.googleapis.com` остался на настоящих `172.217.x`, `www.google.com` на `142.251.x`.

Окружение LS:

```bash
tr '\0' '\n' < /proc/7500/environ | grep -i proxy || echo 'no proxy vars'
```

`.env` прокси-переменных нет, exe — пропатченный хэш.

Свежий лог после рестарта:

```bash
wc -l ~/.config/Antigravity/logs/language_server.log
grep -c 'Detected location: RU' ~/.config/Antigravity/logs/language_server.log
grep -c 'AICode FetchConfig failed' ~/.config/Antigravity/logs/language_server.log
grep -n 'streamGenerateContent.*ResponseID' ~/.config/Antigravity/logs/language_server.log
```

На момент последней проверки: `176` строк, `0`, `0`, две успешные строки с `ResponseID`.

В логе relay были записи вида:

```text
substituted daily-cloudcode-pa.googleapis.com [свой DNS]
substituted aicode.googleapis.com [свой DNS]
PASSTHROUGH cloudcode-pa.googleapis.com [свой DNS]
race www.google.com heard [свой DNS]
модель ответила (x1) — маршрут «не наш»
```

---

## 9. Что осталось неидеальным

- `PERMISSION_DENIED (code 403): remote agents are not available for this account yet` — каталог remote-агентов аккаунта.rels Это **не** региональная ошибка и присутствовало ещё до DNS-настройки.
- Встроенные выходы/group proxy в `gate.json` по-прежнему `usable:false`, `forwarder.log` всё ещё показывает `400 Bad Request` от них.
- dns-ai.ru как резерв бесполезен, пока его подставленные IP не отвечают.
- Статические `/etc/hosts` записи убраны сознательно: при смене IP geohide они протухнут, а DNS-релей обновляет ответы сам.

---

## 10. Откат

Полный порядок — в [`04-REVERT-RUS.md`](04-REVERT-RUS.md). Коротко: восстановить бэкапы `resolv.conf` и `settings.json`, остановить `--dns-forwarder`, снова поднять `ag-unlocker-proxy`, вернуть wrapper/desktop и при надобности `--unpatch-root`.

---

## 11. Послесловие: рабочим стал Вариант C

После написания этого отчета оба релея деградировали: локальный CONNECT-прокси стал таймаутить, а все подставленные IP geohide/dns-ai, которые использовал DNS-релей, стали недоступны. Через `agy --log-file` выяснилось, что **прямое** соединение с пропатченным бинарником работает (`fetchAvailableModels`, без TLS-ошибок), а тот же CLI, принудительно пущенный через `AG_LS_PROXY=http://127.0.0.1:53129`, падает с `TLS handshake timeout`.

Итоговая настройка сохраняет патч, но убирает сломанный прокси: только три гейт-домена привязаны в `/etc/hosts` к рабочему адресу dns-ai serial 9 (`31.58.216.201`), и Antigravity, и `agy` используют wrapper'ы, удаляющие proxy-переменные, релей остановлен с отключённым автоперезапуском, а глобальный DNS остался на `1.1.1.1`/`8.8.8.8`. Актуальная процедура — в [`07-DIRECT-HOSTS-MODE-RUS.md`](07-DIRECT-HOSTS-MODE-RUS.md), диагностика CLI — в [`09-agy-debug.sh`](../Linux/scripts/09-agy-debug.sh). Варианты A и B оставлены выше: они работали раньше и могут заработать снова, если адреса апстрима изменятся.
