#!/usr/bin/env bash
# Install Solo Enterprise for kagent and Agent Substrate with the kagent CLI, including the
# evaluation PostgreSQL database. Running it again on the same cluster upgrades in place.
set -euo pipefail
source "$(dirname "$0")/env.sh"

# The CLI takes Helm values only from files listed in its configuration file, by full path.
cat > "$LAB_DIR/kagent-cli-config.yaml" <<CFG
install:
  kagent:
    valuesFiles:
    - $LAB_DIR/yaml/kagent-values.yaml
CFG

kagent install --config "$LAB_DIR/kagent-cli-config.yaml" --provider "${PROVIDER:-Anthropic}"
kubectl rollout status deployment/kagent-controller -n kagent --timeout=300s
kubectl rollout status deployment/kagent-ui -n kagent --timeout=300s
