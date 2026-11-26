#!/bin/sh
# DNS-layer mode: gate hosts are substituted by ag_proxy's local DNS relay
# on 127.0.0.53 (custom resolver 37.230.192.51 in ag_proxy settings).
#
# DO NOT put AG_LS_PROXY here: in DNS mode the language server must resolve
# substituted addresses itself and connect directly.
unset AG_LS_PROXY HTTPS_PROXY https_proxy
exec /usr/bin/antigravity "$@"
