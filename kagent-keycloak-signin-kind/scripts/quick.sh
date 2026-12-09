#!/usr/bin/env bash
# One entry point: up (prereqs, Keycloak, DNS, connect, verify), test (verify) or teardown (remove).
set -euo pipefail
cd "$(dirname "$0")"
case "${1:-up}" in
  up)       ./00-prereqs.sh && ./01-keycloak.sh && ./02-dns.sh && ./03-connect.sh && ./04-verify.sh ;;
  test)     ./04-verify.sh ;;
  teardown) ./99-remove.sh ;;
  *) echo "usage: $0 up|test|teardown"; exit 1 ;;
esac
