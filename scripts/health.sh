#!/usr/bin/env bash
# Shows queue manager status and the listener.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(dirname "$SCRIPT_DIR")"
cd "$ROOT_DIR"
[ -f .env ] && set -a && . ./.env && set +a
QM="${MQ_QMGR_NAME:-QM1}"

echo "=== IBM MQ health ($QM) ==="
docker exec lab-ibmmq dspmq 2>/dev/null || { echo "Queue manager not reachable — is the container up?"; exit 1; }
echo ""
echo "-- listener --"
docker exec lab-ibmmq bash -c "echo 'DISPLAY LSSTATUS(*) STATUS' | runmqsc $QM" 2>/dev/null | grep -iE "LSSTATUS|STATUS\(" | head -4 || true
