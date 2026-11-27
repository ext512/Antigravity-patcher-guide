# Linux — step-by-step guide

This is the main part of the guide: it is what we tested on Artix Linux with Antigravity 2.33.0.

## What you'll need

- Antigravity installed without snap (usually `/opt/Antigravity`);
- `git`, `cargo`/`rustc` (1.100.0 or newer), `python3`, `curl`, `getent`;
- `sudo` with write access to `/opt/Antigravity`, `/etc/hosts`, `/etc/resolv.conf`;
- dinit **or** systemd user for background services.

## Three modes

All three are kept as alternatives. They worked at different times; pick the one that matches your network.

| Variant | What it does | When to use |
|---|---|---|
| **A — Proxy** (`docs/01-PROXY-MODE.md`) | LS reads `AG_LS_PROXY=http://127.0.0.1:53129` | You already have a working local CONNECT proxy |
| **B — DNS relay** (`docs/02-DNS-MODE.md`) | Local DNS at `127.0.0.53` substitutes only the three gate domains | Upstream resolver still returns reachable addresses |
| **C — Direct + hosts** (`docs/07-DIRECT-HOSTS-MODE.md`) | Three gate hosts pinned in `/etc/hosts`; no proxy variables | **Currently working here**; the relay is broken but a substituted frontend is reachable |

Proxy mode hit broken built-in exits; DNS relay mode later hit unreachable substituted IPs. Variant C is the current working fallback and is Antigravity-only.

## Script order

```bash
cd Linux

./scripts/00-backup-stock.sh        # mandatory!
./scripts/01-build-patcher.sh       # build ag_unlocker
./scripts/02-restore-and-patch.sh   # stock -> patch, check hash/counters
./scripts/08-direct-hosts-mode.sh   # Variant C: current working setup
./scripts/05-restart-antigravity.sh # kill old processes, launch via wrapper
./scripts/06-verify.sh              # verify the result
./scripts/09-agy-debug.sh           # optional CLI network diagnostics
```

Older variants are still available: run `03-proxy-mode.sh` for Variant A or `04-dns-mode.sh` for Variant B instead of `08-direct-hosts-mode.sh`.

Revert: `./scripts/07-revert.sh` and [`../docs/04-REVERT.md`](../docs/04-REVERT.md).

## Files

```text
Linux/
├── README.md
├── scripts/
│   ├── 00-backup-stock.sh
│   ├── 01-build-patcher.sh
│   ├── 02-restore-and-patch.sh
│   ├── 03-proxy-mode.sh
│   ├── 04-dns-mode.sh
│   ├── 05-restart-antigravity.sh
│   ├── 06-verify.sh
│   ├── 07-revert.sh
│   ├── 08-direct-hosts-mode.sh         # Variant C installer
│   └── 09-agy-debug.sh                 # CLI debug helper
└── assets/
    ├── antigravity-proxy.dns.sh        # wrapper: unset proxy vars
    ├── antigravity-proxy.proxy.sh      # wrapper: export AG_LS_PROXY
    ├── antigravity-proxy.direct.sh     # wrapper: Variant C, no proxy vars
    ├── agy.direct.sh                   # CLI wrapper: Variant C
    ├── environment.d-ag-unlocker.conf
    ├── desktop-entry.template
    ├── settings.dns-mode.example.json  # no license key!
    └── ag-dns-forwarder.service.example
```

## Reference values for version 2.33.0

```text
stock sha256   6bc1f046c4974fb4cfa52733ae7857115cd22af415e1bcfbff8bcadc38bdc97b
patched sha256 5842da19b8727d50be8da310684294941ef2234a1b4b6bf5fb3d4e33d7649085
size           224658120

ineligible=0  inexigible=14  https_proxy=0  AG_LS_PROXY=1

Variant C (dns-ai serial 9, 2026-11-27):
cloudcode-pa.googleapis.com       -> 31.58.216.201
daily-cloudcode-pa.googleapis.com -> 31.58.216.201
aicode.googleapis.com             -> 31.58.216.201

Earlier Variant B values (geohide): all substituted IPs later became unreachable.
```

After an Antigravity update the hash will change — rely on the counters and on the absence of `Detected location: RU`.
