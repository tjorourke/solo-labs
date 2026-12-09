#!/usr/bin/env bash
# One entry point: up (prereqs, cluster, install, UI), test (verify) or teardown.
set -euo pipefail
cd "$(dirname "$0")"
case "${1:-up}" in
  up)       ./00-prereqs.sh && ./01-cluster.sh && ./02-install.sh && ./03-ui.sh && ./04-verify.sh ;;
  test)     ./04-verify.sh ;;
  teardown) ./99-cleanup.sh ;;
  *) echo "usage: $0 up|test|teardown"; exit 1 ;;
esac
