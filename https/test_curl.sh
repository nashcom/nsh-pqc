#!/bin/sh
# Usage: test_curl.sh [nginx|openssl]
# Without a target both servers are tested, each under its own header.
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
    "curl -> $WHAT" \
    "What happens: curl, a common command line tool, requests the web page." \
    "It trusts the post-quantum certificate and shows the connection setup." \
    "What to look for: the text at the end is the answer of the server. It" \
    "names the protocol, the cipher and the key exchange group that was used."

  OUT=$(mktemp)
  run_tool curl -v --cacert "$TLS_DIR/mldsa65.crt" --connect-to "$VERIFY_HOST:$CONNECT_PORT:$CONNECT_HOST:$CONNECT_PORT" "https://$VERIFY_HOST:$CONNECT_PORT/" > "$OUT" 2>&1
  CRC=$?
  cat "$OUT"
  verdict ok $CRC "$T: curl gets the page and trusts the certificate" || RC=1
  check_grep "$T: the connection uses $PQC_GROUP" "$OUT" "$PQC_GROUP" || RC=1
  rm -f "$OUT"
done

echo
exit $RC
