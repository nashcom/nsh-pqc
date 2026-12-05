#!/bin/sh
# Prints every certificate of the issued chain (leaf, intermediate, root) and verifies it.
# LEGO writes leaf + intermediate; the root is fetched from Pebble's management interface
# (new for each start of Pebble). Runs in the LEGO container, so Pebble has to be running.
# Usage: show_chain.sh [domain]   (default: first of LEGO_DOMAINS)
. "$(dirname "$0")/env.sh"

DOMAIN="${1:-${LEGO_DOMAINS:-pqc.example.com}}"
DOMAIN="${DOMAIN%%,*}"

# The container has no copy of the libraries: the functions it needs are sent along
HEADER_FUNCTION=$(function_source print_header verdict check_grep)

BODY='
  DOMAIN="$1"
  cd /tmp || exit 1

  show()
  {
    openssl x509 -in "$1" -noout -text | grep -E "Subject:|Issuer:|Not (Before|After)|Signature Algorithm|Public Key Algorithm|DNS:"
  }

  # pqcheck file "name": the key and the signature of the certificate are ML-DSA
  pqcheck()
  {
    openssl x509 -in "$1" -noout -text > /tmp/cert.txt
    grep -q "Public Key Algorithm: ML-DSA" /tmp/cert.txt && grep -q "Signature Algorithm: ML-DSA" /tmp/cert.txt
    verdict ok $? "$2"
  }

  awk "/BEGIN CERTIFICATE/ {n++} {print > (\"chain\" n \".pem\")}" "/lego-data/certificates/$DOMAIN.crt"
  curl -sk https://pebble-pqc:15000/roots/0 > root.pem

  print_header "Chain 1 of 3: the certificate for $DOMAIN" \
    "What happens: the certificate that was issued is shown, then the CAs above it." \
    "What to look for: Public Key Algorithm and Signature Algorithm should be" \
    "ML-DSA-65 on all three certificates, or the chain is not fully post-quantum."
  show chain1.pem
  pqcheck chain1.pem "The certificate for $DOMAIN uses ML-DSA (key and signature)"

  if [ -f chain2.pem ]
  then
    print_header "Chain 2 of 3: the intermediate CA" \
      "It signed the certificate above and is signed by the root. If it were" \
      "classic, the chain would only be as strong as this weakest link."
    show chain2.pem
    pqcheck chain2.pem "The intermediate CA uses ML-DSA (key and signature)"
  fi

  print_header "Chain 3 of 3: the root CA" \
    "The starting point of trust, fetched from Pebble (it is new each time Pebble" \
    "starts). It signs itself: Issuer and Subject are the same."
  show root.pem
  pqcheck root.pem "The root CA uses ML-DSA (key and signature)"

  print_header "Verify the chain" \
    "OpenSSL checks the certificate against the root, through the intermediate." \
    "What to look for: OK means the whole chain is valid."
  openssl verify -CAfile root.pem -untrusted chain2.pem chain1.pem 2>&1
  verdict ok $? "The whole chain verifies against the root"
  echo
'

docker compose --profile lego run --rm -T --no-deps --name lego-pqc --entrypoint sh lego -c "$HEADER_FUNCTION
$BODY" sh "$DOMAIN"
