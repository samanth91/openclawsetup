#!/bin/bash

# Run as root/sudo for initial setup
if [ "$EUID" -ne 0 ]; then
  echo "Run as sudo for initial setup."
  exit 1
fi

# Create non-root user for least privilege if it doesn't exist
if ! id "openclaw-user" &>/dev/null; then
  useradd -m -s /bin/bash openclaw-user
  echo "openclaw-user:password" | chpasswd  # Change password immediately after
  usermod -aG sudo openclaw-user  # Temp sudo for setup; remove after
fi

# Give Docker access (assuming Docker is installed)
usermod -aG docker openclaw-user

# Install system dependencies if needed (Node.js setup will handle its part)
apt update
apt install -y curl ufw  # Ensure UFW and curl are available

# Switch to non-root user for rest of setup
su - openclaw-user -c "
  # Install Node.js (v20+ required for OpenClaw)
  curl -fsSL https://deb.nodesource.com/setup_20.x | sudo -E bash -
  sudo apt install -y nodejs

  # Install OpenClaw
  curl -fsSL https://openclaw.ai/install.sh | bash

  # Onboard OpenClaw (interactive; choose local gateway, Node runtime, generate auth token)
  openclaw onboard --install-daemon

  # Install Ollama for local models
  curl -fsSL https://ollama.com/install.sh | sh

  # Pull a recommended model (e.g., qwen2:7b for coding/basic tasks)
  ollama pull qwen2:7b

  # Configure OpenClaw to use Ollama (auto-configures gateway)
  ollama launch openclaw --config

  # Setup UFW firewall (whitelist API endpoints, Telegram, etc.)
  sudo ufw allow 18789/tcp  # OpenClaw gateway default
  sudo ufw allow out to api.anthropic.com port 443
  sudo ufw allow out to localhost port 11434  # Ollama
  sudo ufw --force enable  # Enable if not already; use --force to skip prompt

  # Enable logging/monitoring
  mkdir -p ~/.openclaw/logs
  echo 'log_level: debug' >> ~/.openclaw/config.yaml  # Assuming YAML config; adjust if JSON

  # Remove temp sudo from user
  sudo deluser openclaw-user sudo

  echo 'Setup complete. Add API keys via openclaw config edit, then start with openclaw start.'
"

echo "User created and setup done. Log in as openclaw-user to run optimizations or start OpenClaw."