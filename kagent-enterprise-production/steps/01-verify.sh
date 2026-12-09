kubectl config current-context   # kind-kagent-prod, in the lab kubeconfig
kubectl wait --for=condition=Ready nodes --all --timeout=180s
kubectl get nodes
kubectl api-resources --api-group=certificates.k8s.io
