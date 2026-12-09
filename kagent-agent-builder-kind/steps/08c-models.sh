kubectl create secret generic kagent-openai -n kagent \
  --from-literal=OPENAI_API_KEY="$OPENAI_API_KEY"
kubectl apply -f seed/10-models.yaml
kubectl get modelconfigs -n kagent
