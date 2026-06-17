#!/usr/bin/env bash
# Generates a self-signed RSA cert for the queue manager so CPI's IBM MQ adapter
# (which requires TLS) can connect. The private key stays gitignored; the public
# cert (tls/tls.crt) is what you import into CPI's keystore.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(dirname "$SCRIPT_DIR")"
cd "$ROOT_DIR"

HOST="${1:-ibmmq-lab}"
mkdir -p tls

if [ -f tls/tls.crt ] && [ -f tls/tls.key ]; then
  echo "tls/ already has a cert — delete tls/ to regenerate. Skipping."
  exit 0
fi

# CN matches the Cloud Connector virtual host. IBM MQ does not do hostname
# verification by default, so CN alone is sufficient.
openssl req -x509 -newkey rsa:2048 -days 825 -nodes \
  -keyout tls/tls.key -out tls/tls.crt \
  -subj "/CN=${HOST}/O=mock-ibmmq-lab" >/dev/null 2>&1

chmod 600 tls/tls.key
echo "Generated:"
echo "  tls/tls.key  (private — gitignored, mounted into the queue manager)"
echo "  tls/tls.crt  (public  — import THIS into CPI Manage Keystore)"
