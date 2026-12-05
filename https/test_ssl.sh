#!/bin/sh
# Usage: test_ssl.sh [nginx|openssl] [testssl options]   (default: nginx, no options)
# Runs testssl.sh (Docker image). The host needs Docker only, not OpenSSL.
# Example: test_ssl.sh nginx -p     protocols only
HOST_OPENSSL_CHECK=0
. "$(dirname "$0")/env.sh"

select_target "$1"

if [ $# -gt 0 ]
then
  shift
fi

print_header \
  "testssl.sh -> $TARGET" \
  "What happens: testssl.sh, a well-known scanner, checks the protocols, the" \
  "ciphers and the certificate of the server." \
  "Note: this version may not list the post-quantum groups and certificates" \
  "correctly yet. The openssl s_client output is the reference." \
  "A warning about the host name is expected: the certificate is for localhost."

if [ "$RUN_MODE" = "container" ]
then
  docker compose run --rm -T --name testssl-pqc testssl --add-ca /tls/trust.pem "$@" "$CONNECT_HOST:$CONNECT_PORT"
else
  docker run --rm --network host -v "$PWD/tls:/tls:ro" "$TESTSSL_IMAGE" --add-ca /tls/trust.pem "$@" "$CONNECT_HOST:$CONNECT_PORT"
fi
RC=$?

echo
exit $RC
