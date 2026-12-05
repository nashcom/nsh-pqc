#!/bin/sh
# Requests a certificate from Pebble with lego (from the Nash!Com image).
# Result and keys are written to lego-data/ (not in git).
# Settings: LEGO_EMAIL, LEGO_DOMAINS, LEGO_KEY_TYPE in .env
. "$(dirname "$0")/env.sh"

DOMAIN="${LEGO_DOMAINS:-pqc.example.com}"

print_header \
  "Request a certificate for $DOMAIN" \
  "What happens: lego, an ACME client, asks Pebble, a test certificate authority," \
  "for a certificate. It asks for a post-quantum key (${LEGO_KEY_TYPE:-MLDSA65})." \
  "Pebble accepts every request without checking, so the name need not exist." \
  "Real certificates always need a real domain name; example.com is reserved" \
  "for documentation. The result is stored in lego-data/."

mkdir -p lego-data

docker compose --profile lego run --rm --name lego-pqc lego run
RC=$?
verdict ok $RC "lego gets a certificate from Pebble"

echo
exit $RC
