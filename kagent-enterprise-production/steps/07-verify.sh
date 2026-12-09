curl -s -o /dev/null -w "http://127.0.0.1:${UI_PORT}/agents returned %{http_code}\n" "http://127.0.0.1:${UI_PORT}/agents"
