# Replace the bundled identity provider with your own OIDC provider. The bundled one signs every
# visitor in as an administrator, so use this before anyone besides you opens the UI.
# setup.sh does not run this step. Create the clients in your provider first (the page lists them).
# Values from https://docs.solo.io/kagent/latest/security/idp/generic-oidc/ (secretRef variant).
#
#   export OIDC_ISSUER=https://idp.example.com/realms/kagent
#   export CONTROLLER_CLIENT_ID=kagent-enterprise   CONTROLLER_CLIENT_SECRET=...
#   export FRONTEND_CLIENT_ID=kagent-ui             OIDC_ALLOWED_AUDIENCE=kagent-enterprise-api
: "${OIDC_ISSUER:?Set OIDC_ISSUER}" "${CONTROLLER_CLIENT_ID:?Set CONTROLLER_CLIENT_ID}"
: "${CONTROLLER_CLIENT_SECRET:?Set CONTROLLER_CLIENT_SECRET}" "${FRONTEND_CLIENT_ID:?Set FRONTEND_CLIENT_ID}"
: "${OIDC_ALLOWED_AUDIENCE:?Set OIDC_ALLOWED_AUDIENCE}"

# The client secret goes in a Secret (key clientSecret) so it stays out of the Helm values.
kapply create secret generic kagent-oidc-secret -n kagent \
  --from-literal=clientSecret="$CONTROLLER_CLIENT_SECRET"

helm upgrade kagent \
  oci://us-docker.pkg.dev/solo-public/kagent-enterprise-helm/charts/kagent-enterprise \
  --version "$(helm get metadata kagent -n kagent -o json | jq -r .version)" \
  --namespace kagent --reuse-values \
  -f - <<YAML
enterprise:
  oidc:
    issuer: ${OIDC_ISSUER}
    clientId: ${CONTROLLER_CLIENT_ID}
    secretRef: kagent-oidc-secret
    allowedAudiences:
    - ${OIDC_ALLOWED_AUDIENCE}
  ui:
    frontend:
      oidc:
        clientId: ${FRONTEND_CLIENT_ID}
YAML

# The controller pod should no longer run the bundled provider: only "controller" is listed.
kubectl get pods -n kagent -l app.kubernetes.io/component=controller \
  -o jsonpath='{.items[*].spec.containers[*].name}'; echo
