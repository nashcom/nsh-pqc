#!/bin/sh
# Requests a certificate from Pebble with LEGO (from the Nash!Com image).
# Result and keys are written to lego-data/ (not in git).
# Settings: LEGO_EMAIL, LEGO_DOMAINS, LEGO_KEY_TYPE in .env
. "$(dirname "$0")/env.sh"

DOMAIN="${LEGO_DOMAINS:-pqc.example.com}"

print_header \
  "Request a certificate for $DOMAIN" \
  "What happens: LEGO, an ACME client, asks Pebble, a test certificate authority," \
  "for a certificate. It asks for a post-quantum key (${LEGO_KEY_TYPE:-MLDSA65})." \
  "Pebble accepts every request without checking, so the name need not exist." \
  "Real certificates always need a real domain name; example.com is reserved" \
  "for documentation. The result is stored in lego-data/."

umask 022
mkdir -p lego-data

# The files of lego-data/ must belong to you: LEGO runs with your user and group id, not with the
# user of the image, which cannot write into a directory of yours on Linux.
if [ ! -w lego-data ]
then
  echo "lego-data/ is not writable for you (owner: $(ls -ld lego-data | awk '{print $3}')). Fix the owner, then run again:" >&2
  echo "  sudo chown -R $(id -u):$(id -g) lego-data" >&2
  exit 1
fi

docker compose --profile lego run --rm -u "$(id -u):$(id -g)" --name lego-pqc lego run
RC=$?

# LEGO keeps the private key and the directory for the owner only (0600, 0700). nginx runs as
# another user in its container and has to read both. These are throwaway test keys.
if [ "$RC" = "0" ]
then
  chmod 755 lego-data/certificates
  chmod 644 lego-data/certificates/*
fi

verdict ok $RC "LEGO gets a certificate from Pebble"

echo
exit $RC
