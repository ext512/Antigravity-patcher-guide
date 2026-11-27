# Linux — пошаговый гайд

Это основная часть гайда: именно её мы проверяли на Artix Linux с Antigravity 2.33.0.

## Что понадобится

- Antigravity, установленный не через snap (обычно `/opt/Antigravity`);
- `git`, `cargo`/`rustc` (1.100.0 или новее), `python3`, `curl`, `getent`;
- `sudo` с правами на запись в `/opt/Antigravity`, `/etc/hosts`, `/etc/resolv.conf`;
- dinit **или** systemd user для фоновых служб.

## Три режима

Все три оставлены как варианты. Они работали в разные моменты — выбирайте подходящий под свою сеть.

| Вариант | Что делает | Когда использовать |
|---|---|---|
| **A — Proxy** (`docs/01-PROXY-MODE-RUS.md`) | LS читает `AG_LS_PROXY=http://127.0.0.1:53129` | Уже есть рабочий локальный CONNECT-прокси |
| **B — DNS relay** (`docs/02-DNS-MODE-RUS.md`) | Локальный DNS `127.0.0.53` подменяет только три gate-домена | Апстрим-резолвер ещё отдаёт доступные адреса |
| **C — Напрямую + hosts** (`docs/07-DIRECT-HOSTS-MODE-RUS.md`) | Три домена привязаны в `/etc/hosts`, proxy-переменных нет | **Сейчас работает здесь**; релей сломан, но подставленный фронтенд доступен |

Прокси-режим упирался в битые встроенные выходы, DNS-релей позже — в недоступные подставленные IP. Вариант C — текущий рабочий запасной путь, изолированный только под Antigravity.

## Порядок сценариев

```bash
cd Linux

./scripts/00-backup-stock.sh        # обязательно!
./scripts/01-build-patcher.sh       # собрать ag_unlocker
./scripts/02-restore-and-patch.sh   # сток -> патч, проверить хэш/счётчики
./scripts/08-direct-hosts-mode.sh   # Вариант C: текущий рабочий способ
./scripts/05-restart-antigravity.sh # убить старое, запустить через wrapper
./scripts/06-verify.sh              # проверить результат
./scripts/09-agy-debug.sh           # необязательная диагностика CLI
```

Старые варианты остались: вместо `08-direct-hosts-mode.sh` выполните `03-proxy-mode.sh` (Вариант A) или `04-dns-mode.sh` (Вариант B).

Откат — `./scripts/07-revert.sh` и [`../docs/04-REVERT-RUS.md`](../docs/04-REVERT-RUS.md).

## Файлы

```text
Linux/
├── README.md / README-RUS.md
├── scripts/
│   ├── 00-backup-stock.sh
│   ├── 01-build-patcher.sh
│   ├── 02-restore-and-patch.sh
│   ├── 03-proxy-mode.sh
│   ├── 04-dns-mode.sh
│   ├── 05-restart-antigravity.sh
│   ├── 06-verify.sh
│   ├── 07-revert.sh
│   ├── 08-direct-hosts-mode.sh         # установщик Варианта C
│   └── 09-agy-debug.sh                 # помощник отладки CLI
└── assets/
    ├── antigravity-proxy.dns.sh        # wrapper: unset proxy vars
    ├── antigravity-proxy.proxy.sh      # wrapper: export AG_LS_PROXY
    ├── antigravity-proxy.direct.sh     # wrapper: Вариант C, без proxy-переменных
    ├── agy.direct.sh                   # CLI wrapper: Вариант C
    ├── environment.d-ag-unlocker.conf
    ├── desktop-entry.template
    ├── settings.dns-mode.example.json  # без ключа!
    └── ag-dns-forwarder.service.example
```

## Контрольные значения для ver 2.33.0

```text
stock sha256   6bc1f046c4974fb4cfa52733ae7857115cd22af415e1bcfbff8bcadc38bdc97b
patched sha256 5842da19b8727d50be8da310684294941ef2234a1b4b6bf5fb3d4e33d7649085
size           224658120

ineligible=0  inexigible=14  https_proxy=0  AG_LS_PROXY=1

Вариант C (dns-ai serial 9, 27.11.2026):
cloudcode-pa.googleapis.com       -> 31.58.216.201
daily-cloudcode-pa.googleapis.com -> 31.58.216.201
aicode.googleapis.com             -> 31.58.216.201

Старые значения Варианта B (geohide): все подставленные IP позже стали недоступны.
```

После обновления Antigravity хэш изменится — ориентируйтесь на счётчики и на отсутствие `Detected location: RU`.
