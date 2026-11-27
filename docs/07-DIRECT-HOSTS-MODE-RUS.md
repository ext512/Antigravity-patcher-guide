# Прямое подключение через /etc/hosts (Вариант C — текущий рабочий способ)

Это третий вариант. Он **не заменяет** два предыдущих:

- **Вариант A — Proxy mode** (`01-PROXY-MODE-RUS.md`): `AG_LS_PROXY=http://127.0.0.1:53129` и локальный HTTP CONNECT-релей. Некоторое время работал, но встроенные выходы релея позже начали отвечать `400 Bad Request`.
- **Вариант B — DNS relay mode** (`02-DNS-MODE-RUS.md`): локальный резолвер на `127.0.0.53` с кастомным апстримом. Тоже работал, пока все подставленные адреса не стали недоступны.
- **Вариант C — Direct + hosts** (этот документ): прокси нет вообще, только три гейт-домена привязаны в `/etc/hosts` к рабочему подставленному адресу. Сейчас работает именно этот вариант.

Используйте Вариант C, когда локальный релей сломан и нужна **изоляция только для Antigravity**: глобальный DNS и глобальные proxy-переменные не трогаются.

## Как это работает

Пропатченные бинарники уже обходят региональный гейт внутри процесса (`ineligible` → `inexigible`), поэтому сам	g gate-чек прокси не требует. Им нужно лишь, чтобы имена гейт-хостов резолвились во фронтенд из разрешённого региона.

Вместо локального прокси три имени привязываются к известному рабочему адресу из ленты dns-ai:

```
31.58.216.201 cloudcode-pa.googleapis.com
31.58.216.201 daily-cloudcode-pa.googleapis.com
31.58.216.201 aicode.googleapis.com
```

Всё остальное попрежнему использует системный DNS (`1.1.1.1`, `8.8.8.8`). Глобальный `HTTPS_PROXY`/`https_proxy` не задаётся, локальный релей остановлен. У Antigravity и `agy` свои wrapper'ы, которые явно **удаляют** proxy-переменные.

### Важно

`31.58.216.201` был актуален 27.11.2026, dns-ai **serial 9**. Адреса ротируются. Если ошибки гейта вернутся, перепроверьте ленту и обновите три строки:

```bash
curl -s https://raw.githubusercontent.com/confeden/DNS-AI/main/endpoints.json | python3 -m json.tool
```

В сессии встречались узлы serial 9: `194.87.196.13`, `45.15.184.29`. Через один из них нужно сделать DoH-запрос и получить свежую A-запись для трёх доменов, затем заменить IP в `/etc/hosts`.

## Ручная настройка

`AG_SUDO` по умолчанию `sudo`; в headless-среде используйте `AG_SUDO="sudo -n"`.

```bash
AG_SUDO="sudo"
GATE_IP="31.58.216.201"
HOSTS="/etc/hosts"

# Сначала бэкап
$AG_SUDO cp "$HOSTS" "${HOSTS}.before-antigravity-direct"

# Удалить старый блок и добавить актуальный
python3 - "$HOSTS" "$GATE_IP" <<'PY'
import sys
path, ip = sys.argv[1], sys.argv[2]
start = "# >>> antigravity-gate-direct >>>"
end   = "# <<< antigravity-gate-direct <<<"
lines = open(path, encoding="utf-8").read().splitlines()
out, skip = [], False
for line in lines:
    if line.strip() == start:
        skip = True
        continue
    if line.strip() == end:
        skip = False
        continue
    if skip:
        continue
    out.append(line)
out += [start, f"{ip} cloudcode-pa.googleapis.com",
        f"{ip} daily-cloudcode-pa.googleapis.com",
        f"{ip} aicode.googleapis.com", end, ""]
open("/tmp/antigravity-hosts.new", "w", encoding="utf-8").write("\n".join(out))
PY
$AG_SUDO cp /tmp/antigravity-hosts.new "$HOSTS"
rm -f /tmp/antigravity-hosts.new
```

Установите wrapper'ы:

```bash
install -m 0755 Linux/assets/antigravity-proxy.direct.sh ~/.local/bin/antigravity-proxy
install -m 0755 Linux/assets/agy.direct.sh            ~/.local/bin/agy
```

`~/.local/bin` стоит раньше `/usr/bin` в `PATH`, поэтому `agy` автоматически_resolves в wrapper. В desktop-файле должно быть `Exec=/home/<user>/.local/bin/antigravity-proxy %U`.

Остановите локальный релей и запретите ему подниматься автоматически:

```bash
# dinit
sed -i 's/^restart *=.*/restart = false/' ~/.config/dinit.d/ag-unlocker-proxy
dinitctl -u reload ag-unlocker-proxy || true
dinitctl -u stop ag-unlocker-proxy || true

# systemd user, если используете его
systemctl --user disable --now ag-unlocker-proxy || true
```

Перезапустите Antigravity через `Linux/scripts/05-restart-antigravity.sh` и сделайте проверку.

## Режим отладки `agy` CLI

У `agy` нет флагов `--debug` или `--verbose`. Полезный вариант:

```bash
agy --log-file /tmp/agy-debug.log models
```

Где смотреть логи:

- `/tmp/agy-debug.log` — явный лог из команды выше;
- `~/.gemini/antigravity-cli/log/cli-*.log` и `~/.gemini/antigravity/log/cli-*.log` — glog CLI;
- `~/.local/share/agunlocker/forwarder.log` — лог релея, только для Вариантов A/B.

Два диагностических запуска, которые показали сломанный прокси:

```bash
# Напрямую через wrapper — должно работать
env -u AG_LS_PROXY -u HTTPS_PROXY -u https_proxy \
  /usr/bin/agy --log-file /tmp/agy-no-proxy.log models

# Принудительно через сломанный релей — должно упасть
env AG_LS_PROXY=http://127.0.0.1:53129 \
  /usr/bin/agy --log-file /tmp/agy-with-proxy.log models
```

В первом логе были `fetchAvailableModels` и `loadCodeAssist` без TLS-ошибок. Во втором — повторяющийся `net/http: TLS handshake timeout` на `daily-cloudcode-pa.googleapis.com/v1internal:loadCodeAssist`.

## Проверка

```bash
getent ahostsv4 cloudcode-pa.googleapis.com \
                 daily-cloudcode-pa.googleapis.com \
                 aicode.googleapis.com
# все три -> 31.58.216.201

ss -tlnp | grep -E ':53129|:53\b' || echo "локального релея нет"

command -v agy
agy models
agy --print 'Reply with exactly OK' --model gemini-3.8-flash-medium
# -> OK

grep -c 'Detected location: RU' ~/.config/Antigravity/logs/language_server.log
# -> 0 в свежем логе
```

Ожидаемое состояние:

- в окружении language server нет `AG_LS_PROXY` / `HTTPS_PROXY` / `https_proxy`;
- `Detected location: RU` = 0;
- нет `TLS handshake timeout`;
- в логе есть `fetchAvailableModels`.

## Зачем оставить старые варианты?

Они описаны, потому что какое-то время в этой сессии работали и могут заработать снова, если адреса апстрима изменятся. Вариант A полезен, если уже есть рабочий CONNECT-прокси; Вариант B — это собственная DNS-подмена проекта. Вариант C — текущий запасной путь, когда оба релея мертвы, но подставленный фронтенд доступен напрямую.
