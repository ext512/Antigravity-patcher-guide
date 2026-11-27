#!/bin/sh
# Variant C: direct mode for the Antigravity CLI.
# ~/.local/bin/agy shadows /usr/bin/agy through PATH.
unset AG_LS_PROXY HTTPS_PROXY https_proxy
exec /usr/bin/agy "$@"
