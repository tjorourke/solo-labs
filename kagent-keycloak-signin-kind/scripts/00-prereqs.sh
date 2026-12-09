#!/usr/bin/env bash
# Check the tools, the kagent release and the demo passwords. Never prints a password.
set -euo pipefail
source "$(dirname "$0")/env.sh"

for b in kubectl helm jq curl openssl; do
  command -v "$b" >/dev/null || { echo "Missing: $b"; exit 1; }
done
echo "kube context: $(kubectl config current-context)"
helm status kagent -n kagent >/dev/null 2>&1 \
  || { echo "No kagent release in namespace kagent. Run Part 1 (POC) or Part 2 (production) first."; exit 1; }
echo "kagent release: $(helm get metadata kagent -n kagent -o json | jq -r .version)"

# The passwords come from your shell. Read them with read -rs so they stay out of your history.
for v in TOM_PASSWORD MATT_PASSWORD KC_ADMIN_PASSWORD; do
  [ -n "${!v:-}" ] || { echo "Set $v first, for example: read -rs $v && export $v"; exit 1; }
done
echo "passwords: TOM_PASSWORD, MATT_PASSWORD and KC_ADMIN_PASSWORD are set"
if [ -z "${KAGENT_OIDC_CLIENT_SECRET:-}" ]; then
  echo "KAGENT_OIDC_CLIENT_SECRET is not set. Generate one for this shell with:"
  echo '  export KAGENT_OIDC_CLIENT_SECRET=$(openssl rand -hex 16)'
  exit 1
fi
echo "client secret: KAGENT_OIDC_CLIENT_SECRET is set"
