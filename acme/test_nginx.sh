#!/bin/sh
# Connects to nginx with the certificate from lego, verifying it against Pebble's root, with a
# modern client and with an old one. Runs in the lego container: it has openssl and curl.
# Usage: test_nginx.sh [domain]   (default: first of LEGO_DOMAINS)
. "$(dirname "$0")/env.sh"

DOMAIN="${1:-${LEGO_DOMAINS:-pqc.example.com}}"
DOMAIN="${DOMAIN%%,*}"

# The container has no copy of the libraries: the functions it needs are sent along
HEADER_FUNCTION=$(function_source print_header verdict check_grep)

BODY='
  DOMAIN="$1"
  cd /tmp || exit 1

  curl -sk https://pebble-pqc:15000/roots/0 > root.pem

  print_header "Test 1: a modern client (openssl s_client)" \
    "What happens: the client trusts only the root of the test CA (Pebble) and checks" \
    "that the certificate is for $DOMAIN. It offers the post-quantum key exchange" \
    "and signature." \
    "What to look for: Verification: OK, the group X25519MLKEM768 and the certificate" \
    "signed with ML-DSA-65."
  printf "GET / HTTP/1.0\r\n\r\n" | openssl s_client -connect "$DOMAIN:8443" -servername "$DOMAIN" -tls1_3 -groups X25519MLKEM768 -sigalgs mldsa65 -CAfile root.pem -verify_hostname "$DOMAIN" -verify_return_error > t1.out 2>&1
  T1_RC=$?
  cat t1.out
  verdict ok $T1_RC "A modern client connects with X25519MLKEM768 and mldsa65"
  check_grep "The group X25519MLKEM768 is negotiated" t1.out "Negotiated TLS1.3 group: X25519MLKEM768"
  check_grep "The certificate for $DOMAIN is verified against the Pebble root" t1.out "Verification: OK"

  print_header "Test 2: curl" \
    "What happens: curl requests the page with the same trust: only the Pebble root." \
    "What to look for: the answer of nginx at the end names the key exchange group."
  curl -v --cacert root.pem "https://$DOMAIN:8443/" > t2.out 2>&1
  T2_RC=$?
  cat t2.out
  verdict ok $T2_RC "curl gets the page and trusts only the Pebble root"
  check_grep "curl: the connection uses X25519MLKEM768" t2.out "X25519MLKEM768"

  print_header "Test 3: an old client" \
    "What happens: a client that only knows classic signatures (ECDSA) connects." \
    "The server has only a post-quantum certificate, so this has to fail." \
    "What to look for: an error such as no suitable signature algorithm. This is" \
    "why a server needs more than one certificate (see the https area)."
  printf "GET / HTTP/1.0\r\n\r\n" | openssl s_client -connect "$DOMAIN:8443" -servername "$DOMAIN" -groups X25519 -sigalgs ECDSA+SHA256 -CAfile root.pem -brief
  verdict fail $? "An old client (ECDSA only) is refused: the server has no classic certificate"
  echo
'

docker compose --profile lego run --rm -T --no-deps --name lego-pqc --entrypoint sh lego -c "$HEADER_FUNCTION
$BODY" sh "$DOMAIN"
