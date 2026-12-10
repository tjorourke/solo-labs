# Add a second worker pool, lab-pool, with two workers, and lab-pool-harness, a Harness that
# runs agents on it. Same sandbox class, worker image and ServiceAccount as kagent-default.
kubectl apply -f - <<'EOF'
apiVersion: ate.dev/v1
kind: WorkerPool
metadata:
  name: lab-pool
  namespace: kagent
  labels:
    kagent.dev/worker-pool-name: lab-pool
    kagent.dev/worker-pool-namespace: kagent
spec:
  replicas: 2
  sandboxClasses:
  - name: gvisor
    configRef:
      name: gvisor-default
  workerImage: us-docker.pkg.dev/solo-public/substrate-enterprise/ateworker-gvisor:v1.1.0-alpha2-c5e788ef
  template:
    serviceAccountName: kagent-default
    resources:
      requests: {cpu: 100m, memory: 256Mi}
      limits: {cpu: "1", memory: 2Gi}
---
apiVersion: api.kagent.dev/v1alpha3
kind: Harness
metadata:
  name: lab-pool-harness
  namespace: kagent
spec:
  kagent: {}
  substrate:
    snapshotPolicy:
      location: s3://ate-snapshots/kagent/
    workerPoolRef:
      name: lab-pool
EOF
kubectl wait workerpool/lab-pool -n kagent --for=jsonpath='{.status.readyReplicas}'=2 --timeout=180s
kubectl get workerpools,harnesses -n kagent
