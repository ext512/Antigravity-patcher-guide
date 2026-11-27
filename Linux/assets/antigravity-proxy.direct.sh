#!/bin/sh
# Variant C: direct mode. The patched binary handles the gate itself.
# Do not let a stale proxy variable send Antigravity into a broken relay.
unset AG_LS_PROXY HTTPS_PROXY https_proxy
exec /usr/bin/antigravity "$@"
