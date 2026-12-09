kapply create namespace podcertificate-controller-system
# The CA pools hold private keys. Make them once: making them again would replace the roots.
for p in service-dns-ca-pool postgres-ca-pool pod-identity-ca-pool; do
  kubectl get secret $p -n podcertificate-controller-system >/dev/null 2>&1 || \
    kubectl ate admin make-ca-pool --ca-id=1 --name=$p --secret-namespace=podcertificate-controller-system
done
kubectl get secret actor-id-jwt-pool -n ate-system >/dev/null 2>&1 || \
  kubectl ate admin make-jwt-pool --key-id=1 --name=actor-id-jwt-pool --secret-namespace=ate-system
kubectl get secret actor-id-ca-pool -n ate-system >/dev/null 2>&1 || \
  kubectl ate admin make-ca-pool --ca-id=1 --name=actor-id-ca-pool --secret-namespace=ate-system
kubectl get secret egress-mitm-ca-pool -n ate-system >/dev/null 2>&1 || \
  kubectl ate admin make-ca-pool --ca-id=1 --name=egress-mitm-ca-pool --secret-namespace=ate-system --key-type=ECDSAP256

actor_id_ca_root="$(kubectl get secret actor-id-ca-pool -n ate-system -o jsonpath='{.data.pool}' \
  | base64 --decode | jq -r '.CAs[0].RootCertificateDER' | base64 --decode \
  | openssl x509 -inform der -outform pem)"
kapply create secret generic actor-id-ca-certs -n ate-system --from-literal=ca.crt="${actor_id_ca_root}"
