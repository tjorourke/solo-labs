kubectl port-forward -n kagent --address 127.0.0.1 service/kagent-controller 18183:8083 &
sleep 2

export KAGENT_LOGIN_FILE=$PWD/.kagent-login.json
KA="kagent --api-url http://127.0.0.1:18183 --gateway-url http://127.0.0.1:18183"
$KA auth login
SESSION=$($KA agent session create --agent weather-agent -o json | jq -r .session.id)
$KA agent invoke --session "$SESSION" --task "What's the weather in Warlingham, Surrey right now?"
