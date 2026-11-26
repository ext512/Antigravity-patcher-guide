# 06 — Before publishing on GitHub

## Checklist

1. Make sure that `LICENSE` with **CC BY-SA 4.0** is at the root — it is the single license for the whole repository.
2. Make sure the repository does not contain:
   - `ag_unlocker`, `ag_proxy`, `language_server`, `*.exe`, `*.bak`, `*.agtmp`;
   - a real `license_key` from `settings.json`;
   - `csrf_token`, `host_bridge_token`, tokens from cmdline;
   - logs with IPs/tokens.
3. Do not copy the upstream `README.md` / `src/*` / `LICENSE` verbatim. A link is fine, a copy is not.
4. State in the repository description:
   `Unofficial guide. Not affiliated with the upstream Antigravity Unlocker author.`
5. The license is already chosen: **CC BY-SA 4.0** (`LICENSE`) for the whole repository. Separate licenses for individual files are not needed.

## Example first commit

```bash
cd /home/main/Downloads/Antigravity-unlocker
git init
git add .
git status --short     # make sure no binaries or keys are present
git commit -m "docs: add Linux/Windows guide from patch to DNS"
git branch -M main
git remote add origin https://github.com/ext512/Antigravity-patcher-guide.git
git push -u origin main
```

## Important warning

The upstream license prohibits public hosting of modified versions and derivative works. This repository is a description of actions and original scripts, not an upstream fork. If you believe that publishing the guide falls under that restriction, get the author's written permission before a public push.
