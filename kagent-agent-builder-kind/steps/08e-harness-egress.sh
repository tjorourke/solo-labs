kubectl apply -f seed/30-harnesses.yaml -f seed/40-egress.yaml
kubectl get harnesses,egresspolicies -n kagent
