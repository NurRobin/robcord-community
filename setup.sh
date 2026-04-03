#!/usr/bin/env bash
set -euo pipefail

# Robcord Community Edition — Interactive Setup
# Generates .env and livekit.yaml from user input.

echo "=== Robcord Setup ==="
echo ""

if [ -f .env ]; then
    echo ".env already exists. Overwrite? [y/N]"
    read -r overwrite
    if [ "$overwrite" != "y" ] && [ "$overwrite" != "Y" ]; then
        echo "Aborted."
        exit 0
    fi
fi

# Generate secrets
JWT_SECRET=$(openssl rand -hex 32)
LK_KEY="LK_$(openssl rand -hex 8)"
LK_SECRET=$(openssl rand -hex 32)
ADMIN_PWD=$(openssl rand -hex 16)

echo "Choose deployment mode:"
echo "  1) Full Stack (Zentrale + Workspace + SFU)"
echo "  2) Workspace + SFU (external Zentrale)"
echo "  3) Workspace only (external Zentrale + SFU)"
echo ""
read -rp "Mode [1]: " mode
mode=${mode:-1}

ZENTRALE_URL=""
LIVEKIT_URL=""

case "$mode" in
    2)
        read -rp "Zentrale URL (e.g. https://zentrale.example.com): " ZENTRALE_URL
        ;;
    3)
        read -rp "Zentrale URL: " ZENTRALE_URL
        read -rp "LiveKit URL (e.g. wss://livekit.example.com): " LIVEKIT_URL
        ;;
esac

cat > .env << EOF
ROBCORD_VERSION=latest

ZENTRALE_JWT_SECRET=${JWT_SECRET}
WORKSPACE_ADMIN_PASSWORD=${ADMIN_PWD}
LIVEKIT_API_KEY=${LK_KEY}
LIVEKIT_API_SECRET=${LK_SECRET}
EOF

if [ -n "$ZENTRALE_URL" ]; then
    echo "ZENTRALE_URL=${ZENTRALE_URL}" >> .env
fi
if [ -n "$LIVEKIT_URL" ]; then
    echo "LIVEKIT_URL=${LIVEKIT_URL}" >> .env
fi

# Generate LiveKit config (only needed for modes 1 and 2)
if [ "$mode" != "3" ]; then
    cat > livekit.yaml << YAML
port: 7880
rtc:
  tcp_port: 7881
  port_range_start: 50000
  port_range_end: 50100
  use_external_ip: false
keys:
  ${LK_KEY}: ${LK_SECRET}
logging:
  level: info
room:
  max_participants: 50
  empty_timeout: 300
YAML
    echo "Generated livekit.yaml"
fi

echo ""
echo "=== Setup Complete ==="
echo ""
echo "Generated .env with:"
echo "  Admin Password: ${ADMIN_PWD}"
echo ""

case "$mode" in
    1) echo "Start with: docker compose up -d" ;;
    2) echo "Start with: docker compose -f compose.workspace.yml up -d" ;;
    3) echo "Start with: docker compose -f compose.minimal.yml up -d" ;;
esac
