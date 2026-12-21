# Laptop client setup (agent-launcher)

Route Claude Code, OpenCode and Codex from macOS laptops through one Solo Enterprise for agentgateway endpoint over Tailscale.

## Claude Code with OAuth passthrough

```bash
unset ANTHROPIC_AUTH_TOKEN ANTHROPIC_API_KEY
export ANTHROPIC_BASE_URL="https://gateway.example.ts.net:8448"
claude -p "List active models"
```

## Using agent-launcher

```bash
~/.local/bin/agent-launcher --prefer claude --no-picker "Fix the failing test and run the suite"
~/.local/bin/agent-launcher --prefer claude --claude-profile work --no-picker "Review this diff"
opencode run -m agentgateway/tools-medium "Check the build"
AGW_KEY=gateway codex exec --model responses-medium "Check the build"
```

Full launcher script and bridge source live in https://github.com/tjorourke/subscription-model-gateway.
