# Publish the UI on your own domain over HTTPS. This is the route Solo documents for production:
# https://docs.solo.io/kagent/latest/ui/ui-https/ (the resources below are the ones in that guide).
# It needs a Gateway API implementation, a hostname, and a certificate for it, none of which a
# kind cluster on a laptop has. setup.sh does not run this step.
#
#   export UI_HOST=kagent.example.com
#   export GATEWAY_CLASS=agentgateway          # kubectl get gatewayclass
#   export TLS_CERT_FILE=/path/tls.crt  TLS_KEY_FILE=/path/tls.key
: "${UI_HOST:?Set UI_HOST to the hostname for the UI}"
: "${GATEWAY_CLASS:?Set GATEWAY_CLASS (kubectl get gatewayclass)}"
: "${TLS_CERT_FILE:?Set TLS_CERT_FILE}" "${TLS_KEY_FILE:?Set TLS_KEY_FILE}"

kapply create secret tls kagent-ui-tls -n kagent --cert="$TLS_CERT_FILE" --key="$TLS_KEY_FILE"

kubectl apply -f- <<YAML
apiVersion: gateway.networking.k8s.io/v1
kind: Gateway
metadata:
  name: kagent-https
  namespace: kagent
spec:
  gatewayClassName: ${GATEWAY_CLASS}
  listeners:
  - name: https
    protocol: HTTPS
    port: 443
    hostname: ${UI_HOST}
    tls:
      mode: Terminate
      certificateRefs:
        - kind: Secret
          name: kagent-ui-tls
    allowedRoutes:
      namespaces:
        from: Same
YAML

# The chart creates the HTTPRoute from these values. Keep the UI Service as ClusterIP (the default),
# so the gateway is the only way in. The 0s timeouts keep a streaming chat answer from being cut off.
helm upgrade kagent \
  oci://us-docker.pkg.dev/solo-public/kagent-enterprise-helm/charts/kagent-enterprise \
  --version "$(helm get metadata kagent -n kagent -o json | jq -r .version)" \
  --namespace kagent --timeout 12m --reuse-values \
  -f - <<YAML
ui:
  externalUrl: https://${UI_HOST}
  httpRoute:
    enabled: true
    parentRefs:
      - name: kagent-https
        namespace: kagent
        sectionName: https
    hostnames:
      - ${UI_HOST}
    rules:
      - matches:
          - path:
              type: PathPrefix
              value: /
        filters:
          - type: RequestHeaderModifier
            requestHeaderModifier:
              set:
                - name: X-Forwarded-Proto
                  value: https
        timeouts:
          request: "0s"
          backendRequest: "0s"
YAML

# Accepted and Programmed should both be True on the Gateway, and Accepted and ResolvedRefs on the route.
kubectl get gateway kagent-https -n kagent
kubectl get httproute kagent-ui -n kagent
kubectl get gateway kagent-https -n kagent -o jsonpath='{.status.addresses[0].value}'; echo
echo "Point the DNS record for ${UI_HOST} at that address."
