#!/bin/sh
# Proxy-layer mode (fallback). Patched language_server reads AG_LS_PROXY
# instead of https_proxy. Repo default: HTTP CONNECT on 127.0.0.1:53129.
AG_LS_PROXY="${AG_LS_PROXY:-http://127.0.0.1:53129}"
export AG_LS_PROXY
exec /usr/bin/antigravity "$@"
