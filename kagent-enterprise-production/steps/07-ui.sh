pidfile="run/ui-forward.pid"
if [ -f "$pidfile" ] && kill -0 "$(cat "$pidfile")" 2>/dev/null; then
  echo "UI forward already running (pid $(cat "$pidfile"))"
else
  nohup kubectl port-forward -n kagent --address 127.0.0.1 service/kagent-ui "${UI_PORT}:8080" > run/ui-forward.log 2>&1 &
  echo $! > "$pidfile"; sleep 3
fi
echo "This forward only checks the lab on kind. Production publishes the UI through a Gateway (step 8)."
echo "Open http://127.0.0.1:${UI_PORT}/agents"
