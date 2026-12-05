#!/bin/sh
# Generates the demo keys and certificates in tls/ (not in git, see .gitignore)
# These are localhost certificates for the examples. ACME (LEGO/Pebble) uses real FQDNs.
. "$(dirname "$0")/env.sh"

print_header \
  "Create keys and certificates" \
  "What happens: two key pairs are created, each with its own certificate." \
  "One is post-quantum (ML-DSA-65), the other is classic (ECDSA P-384)." \
  "Why both: new clients can use the post-quantum one, old clients need the" \
  "classic one. The certificates are for localhost and signed by themselves." \
  "Needs OpenSSL 3.5 or later on this computer."

check_host_openssl

mkdir -p tls

SAN="subjectAltName=DNS:localhost,IP:127.0.0.1,IP:::1"

openssl version

openssl genpkey -algorithm ML-DSA-65 -out tls/mldsa65.key
openssl req -new -x509 -key tls/mldsa65.key -out tls/mldsa65.crt -days 365 -subj "/CN=localhost" -addext "$SAN"

openssl pkey -in tls/mldsa65.key -text -noout > tls/mldsa65_key.txt
openssl x509 -in tls/mldsa65.crt -text -noout > tls/mldsa65_crt.txt

openssl genpkey -algorithm EC -pkeyopt ec_paramgen_curve:P-384 -out tls/ecdsa384.key
openssl req -new -x509 -key tls/ecdsa384.key -sha384 -out tls/ecdsa384.crt -days 365 -subj "/CN=localhost" -addext "$SAN"

openssl pkey -in tls/ecdsa384.key -text -noout > tls/ecdsa384_key.txt
openssl x509 -in tls/ecdsa384.crt -text -noout > tls/ecdsa384_crt.txt

cat tls/mldsa65.crt tls/ecdsa384.crt > tls/trust.pem

[ -s tls/mldsa65.crt ] && [ -s tls/ecdsa384.crt ]
verdict ok $? "Create the ML-DSA-65 and the ECDSA P-384 certificate"

echo
