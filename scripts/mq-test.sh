#!/usr/bin/env bash
# Smoke test: put a message on DEV.QUEUE.1 and read it back, using the MQ sample
# programs inside the container (local bindings mode — proves the queue manager
# and queue work). CPI exercises the client channel + auth path end to end.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(dirname "$SCRIPT_DIR")"
cd "$ROOT_DIR"
[ -f .env ] && set -a && . ./.env && set +a

QM="${MQ_QMGR_NAME:-QM1}"
QUEUE="DEV.QUEUE.1"
MSG="lab-ibmmq-test-$(date +%s)"

echo "=== mock-ibmmq smoke test (QM=$QM, queue=$QUEUE) ==="

# Put one message (amqsput reads stdin; a blank line ends input).
PUT_OUT="$(printf '%s\n\n' "$MSG" | docker exec -i lab-ibmmq /opt/mqm/samp/bin/amqsput "$QUEUE" "$QM" 2>&1 || true)"
if echo "$PUT_OUT" | grep -q "target queue is $QUEUE"; then
  echo "put: message sent to $QUEUE  OK"
else
  echo "put: FAILED"; echo "$PUT_OUT" | tail -3; exit 1
fi

# Read it back (amqsget prints message bodies, then waits out its interval).
GET_OUT="$(docker exec lab-ibmmq /opt/mqm/samp/bin/amqsget "$QUEUE" "$QM" 2>&1 || true)"
if echo "$GET_OUT" | grep -q "$MSG"; then
  echo "get: message consumed from $QUEUE  OK"
else
  echo "get: FAILED (message not found)"; echo "$GET_OUT" | tail -3; exit 1
fi

echo ""
echo "All IBM MQ smoke tests PASSED."
