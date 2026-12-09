#!/usr/bin/env bash
# Optional shortcut: runs the lab's steps 1 to 8 in order, from the same command files
# that the lab page shows (steps/*.sh). The lab page is the main path.
#
#   export KAGENT_LICENSE_KEY=...  AGENTGATEWAY_LICENSE_KEY=...
#   export ANTHROPIC_API_KEY=...   OPENAI_API_KEY=...
#   ./setup.sh
#
# Needs kind, kubectl, helm, jq, openssl, docker, curl and kubectl-ate v1.1.0-alpha2 on PATH.
# kind switches your current kube context to kind-agent-builder, as in the lab.
set -euo pipefail
cd "$(dirname "$0")"
for v in KAGENT_LICENSE_KEY AGENTGATEWAY_LICENSE_KEY ANTHROPIC_API_KEY OPENAI_API_KEY; do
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
run 08a-image.sh;   run 08b-weather-mcp.sh; run 08c-models.sh; run 08d-tools.sh
run 08e-harness-egress.sh; run 08f-templates-agent.sh
echo
echo "Done. Open the UI (step 7):"
echo "  kubectl port-forward -n kagent --address 127.0.0.1 service/kagent-ui 18083:8080"
echo "  then go to http://127.0.0.1:18083/agents"
