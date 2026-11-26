#!/bin/sh
# 01 — clone/build the upstream patcher. Does NOT patch anything.
set -eu

REPO="${AG_REPO:-$HOME/src/Antigravity}"
URL="${AG_REPO_URL:-https://github.com/confeden/Antigravity}"

if [ ! -d "$REPO/.git" ]; then
    echo "[*] git clone $URL -> $REPO"
    git clone "$URL" "$REPO"
else
    echo "[*] git pull in $REPO"
    (cd "$REPO" && git pull --ff-only) || echo "[!] pull failed, using current HEAD"
fi

echo "[*] cargo build --release"
(cd "$REPO" && cargo build --release)

OUT="$REPO/target/release/ag_unlocker"
test -x "$OUT"
echo "[+] $OUT"
echo "[i] Pass it to 02-restore-and-patch.sh via AG_PATCHER if needed."
