# NOTICE / attribution

This guide is based on observations of a local Antigravity installation and the public repository:

- Upstream: <https://github.com/confeden/Antigravity>
- Upstream author: `confeden` (GitHub: [@confeden](https://github.com/confeden))
- Commit studied: `836fe24cf1e78147229b6b28d6eff44d354ae806` (2.35.0, 2026-11-24)
- Local versions: Antigravity Desktop `2.33.0`, `language_server` of `224658120` bytes.

## What is NOT included in this repository

- upstream source files (`src/`, `build.rs`, `Cargo.toml`, `LICENSE`, etc.);
- the built `ag_unlocker` / `ag_proxy` binaries;
- the patched `language_server` and its backups;
- the key from `~/.local/share/agunlocker/settings.json`, CSRF tokens, host_bridge_token;
- logs with real tokens/user names.

All commands in the documentation use placeholders such as `<KEY>`, `<APP_PATH>`, `<TOKEN>`, etc.

## License of this repository

All repository materials are licensed under **CC BY-SA 4.0** (`LICENSE`). Author: `ext512`. When reusing, preserve the attribution and keep the same license for derivative works.

## Upstream license

Upstream uses its own non-standard license, not an OSI license. Key restrictions (paraphrased, not quoted):

- personal, non-commercial use only;
- modifications, reverse engineering, and derivative works are prohibited without the author's written consent;
- public hosting of modified versions is prohibited;
- the text and code must not be used to train ML models.

The full text is in the `LICENSE` file of the upstream repository. We deliberately do not copy it here.

## If you publish on GitHub

- Do not add binaries, keys, `.ag_backup`, `*.log`, or `settings.json` with a real `license_key` to the repository.
- Do not copy passages of the upstream `README.md` / `src/*` verbatim.
- State in the repository description: "Unofficial guide, not affiliated with the upstream author".
- If in doubt about derivative work, write to the upstream author and get permission.
