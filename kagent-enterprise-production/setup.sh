#!/usr/bin/env bash
# Production-style install of Solo Enterprise for kagent 2026.12.0 and Agent Substrate
# 1.1.0-alpha2-c5e788ef with your own PostgreSQL, on a Kubernetes 1.35 kind cluster in
# certificate compatibility mode. Runs the steps/*.sh files that the lab page shows, in order.
# Safe to run again: each step skips or applies what already exists.
#
#   export KAGENT_LICENSE_KEY=...  AGENTGATEWAY_LICENSE_KEY=...  ANTHROPIC_API_KEY=...
#   ./setup.sh
#
# Needs kind, kubectl, helm, jq, openssl, docker, curl and kubectl-ate v1.1.0-alpha2 on PATH.
set -euo pipefail
cd "$(dirname "$0")"
source steps/env.sh
for v in KAGENT_LICENSE_KEY AGENTGATEWAY_LICENSE_KEY ANTHROPIC_API_KEY; do
  [ -n "${!v:-}" ] || { echo "Set $v first (see step 0 of the lab)"; exit 1; }
done
for b in kind kubectl helm jq openssl docker curl kubectl-ate; do
  command -v "$b" >/dev/null || { echo "$b is not on PATH"; exit 1; }
done
run() { echo; echo "==> $1"; # shellcheck disable=SC1090
        source "steps/$1"; }
run 01-cluster.sh;  run 01-verify.sh
run 02-crds.sh;     run 02-verify.sh
run 03a-pools.sh;   run 03b-issuer.sh; run 03c-trust.sh; run 03d-podcert.sh; run 03-verify.sh
run 04a-postgres.sh; run 04b-databases.sh; run 04c-secrets.sh
run 05a-atelet.sh;  run 05b-substrate.sh; run 05-verify.sh
run 06-kagent.sh;   run 06-verify.sh
run 07-ui.sh;       run 07-verify.sh
# Steps 08-publish-ui.sh and 09-oidc.sh are the production route to the UI. They need a gateway,
# a domain and an identity provider, so you run them yourself (see the lab page).
