# Run the weather MCP server: isdaniel/mcp_weather_server 0.6.1 (Open-Meteo, no API key).
# The published image pulls MCP SDK 2.x and fails at import, so this installs 0.6.1 with the
# SDK pinned below 2.0 on python:3.12-slim when the pod starts. The cluster needs to reach PyPI.
kubectl apply -f - <<'EOF'
apiVersion: v1
kind: Namespace
metadata:
  name: weather-mcp
---
apiVersion: apps/v1
kind: Deployment
metadata:
  name: weather-mcp
  namespace: weather-mcp
  labels: {app: weather-mcp}
spec:
  replicas: 1
  selector: {matchLabels: {app: weather-mcp}}
  template:
    metadata:
      labels: {app: weather-mcp}
    spec:
      securityContext: {runAsNonRoot: true, runAsUser: 65532}
      containers:
        - name: server
          image: python:3.12-slim
          env:
            - {name: HOME, value: /tmp}
            - {name: PYTHONPATH, value: /tmp/pkgs}
          command: ["sh", "-c"]
          args:
            - >-
              pip install --quiet --no-cache-dir --target /tmp/pkgs
              "mcp_weather_server==0.6.1" "mcp>=1.25,<2" starlette uvicorn &&
              exec python -m mcp_weather_server --mode streamable-http
              --host 0.0.0.0 --port 8080 --stateless
          ports: [{containerPort: 8080, name: http}]
          readinessProbe:
            tcpSocket: {port: 8080}
            periodSeconds: 5
            failureThreshold: 60
          resources:
            requests: {cpu: 50m, memory: 128Mi}
            limits: {memory: 512Mi}
---
apiVersion: v1
kind: Service
metadata:
  name: weather-mcp
  namespace: weather-mcp
spec:
  selector: {app: weather-mcp}
  ports: [{name: http, port: 8080, targetPort: 8080}]
EOF
kubectl rollout status deployment/weather-mcp -n weather-mcp --timeout=180s
