#!/usr/bin/env bash
# First-time setup: creates .env from the example.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(dirname "$SCRIPT_DIR")"

echo "=== mock-ibmmq setup ==="

if [ ! -f "$ROOT_DIR/.env" ]; then
  cp "$ROOT_DIR/.env.example" "$ROOT_DIR/.env"
  echo "Created .env from example."
  echo "  -> Set MQ_APP_PASSWORD (CPI connects with user 'app') and MQ_ADMIN_PASSWORD."
else
  echo ".env already exists — skipping."
fi

# Generate the server TLS cert (CPI's IBM MQ adapter requires TLS).
bash "$SCRIPT_DIR/setup-tls.sh"

echo ""
echo "Next steps:"
echo "  1. Edit .env — set MQ_APP_PASSWORD / MQ_ADMIN_PASSWORD"
echo "  2. npm run lab:ibmmq        — start the queue manager (first boot ~1-2 min under emulation)"
echo "  3. npm run lab:ibmmq:test   — put/get a test message"
echo "  4. See CLOUD-CONNECTOR.md   — expose via SAP Cloud Connector"
