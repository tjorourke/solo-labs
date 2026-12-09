helm list -A
kubectl get pods -n kagent
kubectl get workerpools -n kagent
kubectl get harnesses,modelconfigs,remotemcpservers -n kagent
# The licence state is only in the controller log. A missing or invalid key does not stop the install.
# Read every controller pod, oldest first, so the newest pod's state prints last during a rollout.
for pod in $(kubectl get pods -n kagent -l app.kubernetes.io/component=controller \
    --sort-by=.metadata.creationTimestamp -o name); do
  echo "$pod: $(kubectl logs -n kagent "$pod" -c controller | grep "SOLO LICENSE" | tail -1)"
done
