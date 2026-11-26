# Linux — пошаговый гайд

Это основная часть гайда: именно её мы проверяли на Artix Linux с Antigravity 2.33.0.

## Что понадобится

- Antigravity, установленный не через snap (обычно `/opt/Antigravity`);
- `git`, `cargo`/`rustc` (1.100.0 или новее), `python3`, `curl`, `getent`;
- `sudo` с правами на запись в `/opt/Antigravity`, `/etc/hosts`, `/etc/resolv.conf`;
- dinit **или** systemd user для фоновых служб.

## Два режима

| Режим | Что делает | Когда использовать |
|---|---|---|
| **Proxy** (`docs/01-PROXY-MODE-RUS.md`) | LS читает `AG_LS_PROXY=http://127.0.0.1:53129` | Есть рабочий локальный CONNECT-прокси |
| **DNS** (`docs/02-DNS-MODE-RUS.md`) | Локальный DNS `127.0.0.53` подменяет только три gate-домена | **Рабочий финальный вариант** в нашем сеансе |

Прокси-режим у нас упирался в битые встроенные выходы, поэтому основным стал DNS.

## Порядок сценариев

```bash
cd Linux

./scripts/00-backup-stock.sh        # обязательно!
./scripts/01-build-patcher.sh       # собрать ag_unlocker
./scripts/02-restore-and-patch.sh   # сток -> патч, проверить хэш/счётчики
./scripts/04-dns-mode.sh            # включить DNS-режим
./scripts/05-restart-antigravity.sh # убить старое, запустить через wrapper
./scripts/06-verify.sh              # проверить результат
```

Если нужна старая схема — вместо `04-dns-mode.sh` выполните `03-proxy-mode.sh`.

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
│   └── 07-revert.sh
└── assets/
    ├── antigravity-proxy.dns.sh        # wrapper: unset proxy vars
    ├── antigravity-proxy.proxy.sh      # wrapper: export AG_LS_PROXY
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

daily-cloudcode-pa.googleapis.com -> 193.233.112.88
aicode.googleapis.com             -> 193.233.112.88
cloudcode-pa.googleapis.com       -> 172.217.x.x  (без подмены)
```

После обновления Antigravity хэш изменится — ориентируйтесь на счётчики и на отсутствие `Detected location: RU`.
