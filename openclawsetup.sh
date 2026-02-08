#!/bin/bash

# Ensure running as openclaw-user
if [ "$(whoami)" != "openclaw-user" ]; then
  echo "Run as openclaw-user."
  exit 1
fi

# Backup config
cp ~/.openclaw/config.yaml ~/.openclaw/config.yaml.bak

# Add multi-model routing (escalate from cheap/local to expensive)
cat << EOF >> ~/.openclaw/config.yaml
routing:
  default: ollama/qwen2:7b  # Local for basic/heartbeats
  escalation:
    - anthropic/claude-3-haiku-20240307  # 85% tasks
    - anthropic/claude-3-5-sonnet-20240620  # 10-15%
    - anthropic/claude-3-opus-20240229  # 3-5%, complex only
  heartbeat_model: ollama/qwen2:7b  # Free local heartbeats
  rate_limits:
    tokens_per_minute: 30000  # Respect Anthropic limits
EOF

# Optimize session history (prevent bloat; add 'new session' command)
cat << EOF >> ~/.openclaw/skills/session.yaml  # Custom skill for session dump
name: new_session
description: Dump and clear session history to avoid token bloat
script: |
  openclaw session dump --save history.log
  openclaw session clear
EOF

# Disable context load on every message/heartbeat
sed -i 's/load_context_on_every: true/load_context_on_every: false/' ~/.openclaw/config.yaml

# Enable token auditing (run daily)
crontab -e  # Add this line to crontab (open editor manually or automate if preferred):
0 0 * * * openclaw audit tokens > ~/token-audit.log

# Restart OpenClaw to apply
openclaw restart

echo "Optimizations applied. Review token-audit.log daily. For caching, add 'cache: true' under providers in config.yaml."