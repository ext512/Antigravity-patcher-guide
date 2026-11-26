# 10 — Windows: what is known from upstream (NOT tested in this session)

The entire working session was on Linux. The Windows part below is compiled from the public README and sources of upstream version `836fe24`; treat it as a reference, not a ready-made recipe.

## Differences from Linux

| | Linux (our case) | Windows (per upstream) |
|---|---|---|
| Privileges | `sudo` for `/opt` | Run as administrator / UAC |
| DNS layer | Implemented manually via `--dns-forwarder` | Built into the app: NRPT rules for three domains |
| Working around 400 | Local relay/proxy | Local service `%ProgramData%\AGUnlocker`, `127.0.0.1:53129` |
| Static hosts fallback | We tried it and removed it | There is `hosts_pin.rs`: a block between `# AG_UNLOCKER_HOSTS_BEGIN` / `END`, written only when a VPN is active |
| IPv4 priority | Not configured | Upstream enables it when there is no global IPv6 |
| Management | dinit/systemd + wrapper | GUI/TUI + `setx AG_LS_PROXY` in manual mode |

## Recommended path on Windows

1. Download the official Antigravity release.
2. Download the latest `ag_unlocker.exe` from the upstream Releases.
3. Run **as administrator**, enter the key, click "Enable all".
4. Close Antigravity completely and open it again.
5. Check the card in the UI: a green "Works. The model responded …" should appear.

Manual mode from the `.bat` files in this folder is only for when you want to reproduce the `--patch-root` logic without the GUI.

## The same three domains

```
cloudcode-pa.googleapis.com
daily-cloudcode-pa.googleapis.com
aicode.googleapis.com
```

Upstream does not touch the rest of DNS, including account login.

## Warning

Do not copy `LICENSE`, `src/*`, or `ag_unlocker.exe` from upstream into your public repository: the project's license prohibits derivative works and publication of modifications. The guide must remain a description, not a fork.
