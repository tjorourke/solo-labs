k8s_issuer="$(kubectl get --raw /.well-known/openid-configuration | jq -r .issuer)"
echo "$k8s_issuer"

kubectl create configmap ate-api-authentication -n ate-system --from-literal=authentication.yaml="jwtProviders:
- name: kubernetes
  issuer: ${k8s_issuer}
  audiences: [api.ate-system.svc]
  certificateAuthorityFile: /var/run/secrets/kubernetes.io/serviceaccount/ca.crt
  discoveryTokenFile: /var/run/secrets/kubernetes.io/serviceaccount/token
"
