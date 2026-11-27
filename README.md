# Antigravity Unlocker — guide: from binary patch to DNS layer

This repository contains **original documentation and scripts** compiled from a real session on Artix Linux with Antigravity 2.33.0 / a patched `language_server`. It **does not contain** any binaries, keys, tokens, patched files, or upstream project code.

> **Russian versions.** Russian translations of every Markdown file are available next to the English ones: `README-RUS.md`, `NOTICE-RUS.md`, `docs/*-RUS.md`, `Linux/README-RUS.md`, and `Windows/README-RUS.md`.

> **Important license notice.** The upstream project by `confeden` (`https://github.com/confeden/Antigravity`, commit `836fe24cf1e78147229b6b28d6eff44d354ae806`) is distributed under its own custom license, the **"Antigravity Non-Commercial & Restricted Use License" v1.0**. It explicitly prohibits modifications, derivative works, public hosting of modified versions, and reading/analyzing its code by AI agents. Therefore:
>
> - no copies of upstream sources, binaries, patched files, `.ag_backup`, keys, or logs with tokens are included;
> - everything is described in our own words, with a link to the original repo rather than quoting it;
> - if you publish this on GitHub, **first decide the legal question for yourself**: whether you consider this guide a derivative work. If in doubt, ask the upstream author for permission.

## What's here

```
Antigravity-unlocker/
├── README.md / README-RUS.md         <- this file (English / Russian)
├── NOTICE.md / NOTICE-RUS.md         <- attribution and upstream license warning
├── LICENSE                           <- CC BY-SA 4.0: single license for the whole repository
├── .gitignore
├── docs/
│   ├── 00-FROM-PATCH-TO-DNS.md / 00-FROM-PATCH-TO-DNS-RUS.md   <- very detailed chronological breakdown of "what was done and why"
│   ├── 01-PROXY-MODE.md / 01-PROXY-MODE-RUS.md                 <- fallback mode via AG_LS_PROXY
│   ├── 02-DNS-MODE.md / 02-DNS-MODE-RUS.md                     <- Variant B: local DNS relay
│   ├── 07-DIRECT-HOSTS-MODE.md / 07-DIRECT-HOSTS-MODE-RUS.md   <- Variant C: current working direct + hosts mode
│   ├── 03-VERIFY.md / 03-VERIFY-RUS.md                         <- verification commands and expected results
│   ├── 04-REVERT.md / 04-REVERT-RUS.md                         <- revert
│   ├── 05-TROUBLESHOOTING.md / 05-TROUBLESHOOTING-RUS.md
│   ├── 06-PUBLISHING.md / 06-PUBLISHING-RUS.md                 <- checklist before GitHub push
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

## Repository license

The entire repository — documentation, `.sh`, `.bat`, examples, and screenshots — is distributed under a single **CC BY-SA 4.0** license (`LICENSE`).

- Use, modification, and redistribution are permitted, including commercial use.
- Attribution (`© 2026 ext512`) and a link to the license are required.
- Derivative material must be distributed under the same or a compatible license.

Upstream code and binaries are **not included**: they are covered by their own license, which prohibits derivative works and publication of modifications. Linking to upstream is fine; copying is not.

## Quick start

1. Read [`docs/00-FROM-PATCH-TO-DNS.md`](docs/00-FROM-PATCH-TO-DNS.md) — it has the full history of commands, output, and decisions.
2. For Linux: [`Linux/README.md`](Linux/README.md), then `00-backup-stock.sh` → `01-build-patcher.sh` → `02-restore-and-patch.sh`, then choose a route: `03-proxy-mode.sh` (**Variant A**), `04-dns-mode.sh` (**Variant B**), or `08-direct-hosts-mode.sh` (**Variant C, currently working**). Finish with `05-restart-antigravity.sh` → `06-verify.sh`. For CLI diagnostics use `09-agy-debug.sh`.
3. For Windows: [`Windows/README.md`](Windows/README.md). The Windows part is based on upstream sources and **was not tested in this session**.

## Disclaimer

Using patchers and DNS substitutions may violate the service's terms of use and lead to an account ban. The guide's author does not guarantee operation after Antigravity updates and is not responsible for the consequences. Act at your own risk and make backups.
