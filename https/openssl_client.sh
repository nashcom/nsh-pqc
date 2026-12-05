#!/bin/sh
# Usage: openssl_client.sh [nginx|openssl]
# Without a target both servers are tested, each under its own header.
# Sends a small HTTP request, the answer shows the negotiated protocol, cipher and group.
. "$(dirname "$0")/env.sh"

TARGETS="${1:-nginx openssl}"
RC=0

for T in $TARGETS
do
  select_target "$T"

  case "$T" in
    nginx)   WHAT="nginx" ;;
    openssl) WHAT="openssl s_server (-www)" ;;
  esac

  print_header \
    "openssl s_client -> $WHAT" \
    "What happens: openssl connects like a client that supports post-quantum" \
    "security. It offers only the hybrid key exchange $PQC_GROUP and the" \
    "signature $PQC_SIGALG, so the server has to use the new algorithms." \
    "What to look for: 'Negotiated TLS1.3 group: $PQC_GROUP' and" \
    "'Verification: OK'."

  OUT=$(mktemp)
  printf 'GET / HTTP/1.0\r\n\r\n' | run_tool openssl s_client -connect "$CONNECT_HOST:$CONNECT_PORT" -servername "$VERIFY_HOST" -tls1_3 -groups "$PQC_GROUP" -sigalgs "$PQC_SIGALG" -CAfile "$TLS_DIR/mldsa65.crt" -verify_hostname "$VERIFY_HOST" -verify_return_error > "$OUT" 2>&1
  CRC=$?
  cat "$OUT"
  verdict ok $CRC "$T: the handshake with $PQC_GROUP and $PQC_SIGALG works" || RC=1
  check_grep "$T: the negotiated group is $PQC_GROUP" "$OUT" "Negotiated TLS1.3 group: $PQC_GROUP" || RC=1
  check_grep "$T: the certificate chain is verified" "$OUT" "Verification: OK" || RC=1
  rm -f "$OUT"
done

echo
exit $RC
