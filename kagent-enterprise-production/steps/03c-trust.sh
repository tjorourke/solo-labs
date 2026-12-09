mkdir -p certs
# The issuer's serving certificate. Keep the first one if it is already in the cluster.
if ! kubectl get secret ate-ca-server-tls -n podcertificate-controller-system >/dev/null 2>&1; then
  openssl req -x509 -newkey rsa:2048 -nodes -days 365 \
    -keyout certs/ate-ca-tls.key -out certs/ate-ca-tls.crt \
    -subj '/CN=ate-ca.podcertificate-controller-system.svc' \
    -addext 'subjectAltName=DNS:ate-ca.podcertificate-controller-system.svc,DNS:ate-ca.podcertificate-controller-system.svc.cluster.local'
  chmod 600 certs/ate-ca-tls.key
  kubectl create secret tls ate-ca-server-tls -n podcertificate-controller-system \
    --cert=certs/ate-ca-tls.crt --key=certs/ate-ca-tls.key
fi
kubectl get secret ate-ca-server-tls -n podcertificate-controller-system -o jsonpath='{.data.tls\.crt}' \
  | base64 --decode > certs/ate-ca-tls.crt

for pool in pod-identity-ca-pool service-dns-ca-pool; do
  kubectl get secret "${pool}" -n podcertificate-controller-system -o jsonpath='{.data.pool}' \
    | base64 --decode | jq -r '.CAs[0].RootCertificateDER' | base64 --decode \
    | openssl x509 -inform der -outform pem > "certs/${pool}.pem"
done

for ns in podcertificate-controller-system ate-system kagent; do
  kapply create namespace "${ns}"
  kapply create configmap ate-ca-server-ca -n "${ns}" --from-file=ca.crt=certs/ate-ca-tls.crt
  kapply create configmap ate-ca-podidentity-trust -n "${ns}" --from-file=trust-bundle.pem=certs/pod-identity-ca-pool.pem
  kapply create configmap ate-ca-servicedns-trust -n "${ns}" --from-file=trust-bundle.pem=certs/service-dns-ca-pool.pem
done
