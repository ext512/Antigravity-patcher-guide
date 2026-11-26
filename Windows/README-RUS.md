# Windows — справочник (НЕ проверялось в этом сеансе)

Весь рабочий сеанс был на Linux. Здесь собраны рекомендации по Windows, основанные на публичном README upstream и именах/флагах в его исходниках. Считайте это заготовкой:Paths и версии могут отличаться.

## Рекомендуемый путь

1. Установить Antigravity с официального сайта.
2. Скачать последний `ag_unlocker.exe` из Releases upstream.
3. Запустить **от имени администратора**: в GUI ввести ключ → «Включить всё».
4. Полностью закрыть и снова открыть Antigravity.
5. В карточке интерфейса должно появиться «Работает. Модель ответила …».

GUI-путь предпочтительнее ручных `.bat`, потому что на Windows upstream сам ставит:

- локальный прокси `%ProgramData%\AGUnlocker` на `127.0.0.1:53129`;
- NRPT-правила DNS для трёх доменов;
- hosts-блок между маркерами `AG_UNLOCKER_HOSTS_BEGIN/END` только при активном VPN;
- приоритет IPv4, если нет глобального IPv6.

## Три домена (те же, что и на Linux)

```
cloudcode-pa.googleapis.com
daily-cloudcode-pa.googleapis.com
aicode.googleapis.com
```

Остальной DNS, включая вход в Google-аккаунт, upstream не меняет.

## Ручные скрипты

Положите `ag_unlocker.exe` рядом с папкой `scripts` или передайте путь первым аргументом.

```bat
scripts\00-backup-stock.bat "C:\Program Files\Antigravity"
scripts\02-patch-root.bat   "C:\Program Files\Antigravity"
scripts\05-verify.bat       "C:\Program Files\Antigravity"
scripts\04-unpatch-root.bat "C:\Program Files\Antigravity"
```

По умолчанию используется `C:\Program Files\Antigravity`; если установка в `%LOCALAPPDATA%\Programs\Antigravity`, передайте путь явно.

## Прокси-переменная

В proxy-режиме может понадобиться:

```bat
setx AG_LS_PROXY http://127.0.0.1:53129
```

Wrapper `assets\antigravity-proxy.bat` выставляет её при каждом запуске. Для DNS-режима на Windows обычно достаточно штатных NRPT-правил upstream; не дублируйте локальный relay `127.0.0.53` без крайней нужды.

## Файлы

```text
Windows/
├── README.md / README-RUS.md
├── scripts/
│   ├── 00-backup-stock.bat
│   ├── 01-run-unlocker.bat
│   ├── 02-patch-root.bat
│   ├── 03-proxy-mode.bat
│   ├── 04-unpatch-root.bat
│   ├── 05-verify.bat
│   └── 06-kill-antigravity.bat
└── assets/
    └── antigravity-proxy.bat
```

## Лицензия

Не публикуйте `ag_unlocker.exe`, `src/*` и `LICENSE` upstream в своём репозитории. См. `../NOTICE-RUS.md`.
