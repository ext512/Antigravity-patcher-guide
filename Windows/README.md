# Windows — reference (NOT tested in this session)

The entire working session was on Linux. This is a collection of Windows recommendations based on the public upstream README and names/flags in its sources. Treat it as a draft: paths and versions may differ.

## Recommended path

1. Install Antigravity from the official site.
2. Download the latest `ag_unlocker.exe` from the upstream Releases.
3. Run **as administrator**: enter the key in the GUI → "Enable all".
4. Close Antigravity completely and open it again.
5. The card in the UI should show "Works. The model responded …".

The GUI path is preferable to manual `.bat` files, because on Windows upstream itself installs:

- a local proxy at `%ProgramData%\AGUnlocker` on `127.0.0.1:53129`;
- DNS NRPT rules for the three domains;
- a hosts block between the `AG_UNLOCKER_HOSTS_BEGIN/END` markers only when a VPN is active;
- IPv4 priority if there is no global IPv6.

## Three domains (the same as on Linux)

```
cloudcode-pa.googleapis.com
daily-cloudcode-pa.googleapis.com
aicode.googleapis.com
```

Upstream does not change the rest of DNS, including Google account login.

## Manual scripts

Put `ag_unlocker.exe` next to the `scripts` folder or pass the path as the first argument.

```bat
scripts\00-backup-stock.bat "C:\Program Files\Antigravity"
scripts\02-patch-root.bat   "C:\Program Files\Antigravity"
scripts\05-verify.bat       "C:\Program Files\Antigravity"
scripts\04-unpatch-root.bat "C:\Program Files\Antigravity"
```

The default is `C:\Program Files\Antigravity`; if the installation is in `%LOCALAPPDATA%\Programs\Antigravity`, pass the path explicitly.

## Proxy variable

In proxy mode you may need:

```bat
setx AG_LS_PROXY http://127.0.0.1:53129
```

The `assets\antigravity-proxy.bat` wrapper sets it on every launch. For DNS mode on Windows, the standard upstream NRPT rules are usually enough; do not duplicate the local relay at `127.0.0.53` without a good reason.

## Files

```text
Windows/
├── README.md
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

## License

Do not publish upstream's `ag_unlocker.exe`, `src/*`, or `LICENSE` in your repository. See `../NOTICE.md`.
