#!/bin/sh
# Starts nginx with the certificate lego got from Pebble (run lego_pebble.sh first).
. "$(dirname "$0")/env.sh"

DOMAIN="${LEGO_DOMAINS:-pqc.example.com}"
DOMAIN="${DOMAIN%%,*}"

print_header \
  "Serve the certificate with nginx" \
  "What happens: nginx starts and uses the certificate and key that lego created." \
  "On the lab network the server has the name $DOMAIN, the same name that is in" \
  "the certificate. This is the whole path: a test CA issued the certificate," \
  "and a web server now uses it."

if [ ! -f "lego-data/certificates/$DOMAIN.crt" ]
then
  echo "No certificate for $DOMAIN in lego-data/certificates. Run ./lego_pebble.sh first." >&2
  exit 1
fi

docker compose --profile nginx up -d nginx
RC=$?
verdict ok $RC "Start nginx with the certificate from lego"

sleep 3

echo
exit $RC
