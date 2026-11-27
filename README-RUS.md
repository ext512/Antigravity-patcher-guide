# Antigravity Unlocker — guide: from binary patch to DNS layer

Этот репозиторий — **оригинальная документация и сценарии**, составленные по реальному сеансу на Artix Linux с Antigravity 2.33.0 / patched `language_server`. Он **не содержит** бинарников, ключей, токенов, пропатченных файлов или кода upstream-проекта.

> **Русские версии.** Русские версии всех Markdown-файлов лежат рядом с английскими: `README-RUS.md`, `NOTICE-RUS.md`, `docs/*-RUS.md`, `Linux/README-RUS.md` и `Windows/README-RUS.md`.

> **Важно про лицензию.** Upstream-проект автора `confeden` (`https://github.com/confeden/Antigravity`, коммит `836fe24cf1e78147229b6b28d6eff44d354ae806`) распространяется под собственной кастомной лицензией **«Antigravity Non-Commercial & Restricted Use License» v1.0**. Она прямо запрещает модификации, производные работы, публичный хостинг модифицированных версий и чтение/анализ его кода AI-агентами. Поэтому здесь:
>
> - нет копий исходников upstream, бинарников, patched-файлов, `.ag_backup`, ключей и логов с токенами;
> - всё описано своими словами, со ссылкой на original repo, а не цитированием;
> - если вы публикуете это на GitHub, **сначала решите для себя юридический вопрос**: считаете ли вы этот гайд производной работой. При сомнении запросите разрешение у автора upstream.

## Что тут есть

```
Antigravity-unlocker/
├── README.md / README-RUS.md         <- этот файл (английская / русская версия)
├── NOTICE.md / NOTICE-RUS.md         <- атрибуция и предупреждение про upstream-лицензию
├── LICENSE                           <- CC BY-SA 4.0: единая лицензия всего репозитория
├── .gitignore
├── docs/
│   ├── 00-FROM-PATCH-TO-DNS.md / 00-FROM-PATCH-TO-DNS-RUS.md   <- очень подробный хронологический разбор «что и зачем делалось»
│   ├── 01-PROXY-MODE.md / 01-PROXY-MODE-RUS.md                 <- запасной режим через AG_LS_PROXY
│   ├── 02-DNS-MODE.md / 02-DNS-MODE-RUS.md                     <- Вариант B: локальный DNS-релей
│   ├── 07-DIRECT-HOSTS-MODE.md / 07-DIRECT-HOSTS-MODE-RUS.md   <- Вариант C: текущий рабочий режим «напрямую + hosts»
│   ├── 03-VERIFY.md / 03-VERIFY-RUS.md                         <- команды проверки и ожидаемые результаты
│   ├── 04-REVERT.md / 04-REVERT-RUS.md                         <- откат
│   ├── 05-TROUBLESHOOTING.md / 05-TROUBLESHOOTING-RUS.md
│   ├── 06-PUBLISHING.md / 06-PUBLISHING-RUS.md                 <- чек-лист перед GitHub push
│   └── 10-WINDOWS-NOTES.md / 10-WINDOWS-NOTES-RUS.md
├── Linux/
│   ├── README.md / README-RUS.md
│   ├── scripts/*.sh
│   └── assets/…
└── Windows/
    ├── README.md / README-RUS.md
    ├── scripts/*.bat
    └── assets/…
```

## Лицензия репозитория

Весь репозиторий — документация, `.sh`, `.bat`, примеры и скриншоты — распространяется по единой лицензии **CC BY-SA 4.0** (`LICENSE`).

- Разрешены использование, модификация и распространение, в том числе коммерческое.
- Обязательно указание авторства (`© 2026 ext512`) и ссылка на лицензию.
- Производные материалы должны распространяться под этой же или совместимой лицензией.

Upstream-код и бинарники **не включаются**: на них действует собственная лицензия с запретом производных и публикации модификаций. Ссылка на upstream — можно, копирование — нет.

## Быстрый старт

1. Прочитайте [`docs/00-FROM-PATCH-TO-DNS-RUS.md`](docs/00-FROM-PATCH-TO-DNS-RUS.md) — там полная история команд, выводов и решений.
2. Для Linux: [`Linux/README-RUS.md`](Linux/README-RUS.md), затем `00-backup-stock.sh` → `01-build-patcher.sh` → `02-restore-and-patch.sh`, дальше выберите способ: `03-proxy-mode.sh` (**Вариант A**), `04-dns-mode.sh` (**Вариант B**) или `08-direct-hosts-mode.sh` (**Вариант C, сейчас работает**). Завершите `05-restart-antigravity.sh` → `06-verify.sh`. Для отладки CLI используйте `09-agy-debug.sh`.
3. Для Windows: [`Windows/README-RUS.md`](Windows/README-RUS.md). Windows-часть описана по исходникам upstream и **не проверялась в этом сеансе**.

## Дисклеймер

Использование patcher'ов и DNS-подмен может нарушать условия использования сервиса и привести к блокировке аккаунта. Автор гайда не гарантирует работу после обновлений Antigravity и не несёт ответственности за последствия. Действуйте на свой страх и риск, делайте бэкапы.
