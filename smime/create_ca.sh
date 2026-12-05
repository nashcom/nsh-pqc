#!/bin/sh
# Creates two small test CAs: a classic RSA one and a post-quantum ML-DSA-65 one.
# Keys and certificates are stored in the Docker volume smime-pqc-data (not in git).
. "$(dirname "$0")/env.sh"

run_lab '
print_header "Setup: Create the RSA test CA" \
  "What happens: a certificate authority with a classic RSA-3072 key signs the" \
  "S/MIME certificates of the RSA user. This is how nearly all S/MIME works today." \
  "What to look for: key rsaEncryption, signature sha256WithRSAEncryption."
run_quiet openssl req -x509 -newkey rsa:3072 -noenc -keyout ca-rsa.key -out ca-rsa.crt -days 365 -subj "/CN=PQC Lab RSA CA"
verdict ok $? "Create the RSA CA"
show_cert ca-rsa.crt

print_header "Setup: Create the post-quantum test CA" \
  "What happens: a second certificate authority with an ML-DSA-65 key. It signs" \
  "the post-quantum certificates of the user, for signing and for encryption." \
  "What to look for: key and signature are ML-DSA-65, and the certificate is much" \
  "larger than the RSA one."
run_quiet openssl req -x509 -newkey ML-DSA-65 -noenc -keyout ca-pq.key -out ca-pq.crt -days 365 -subj "/CN=PQC Lab ML-DSA CA"
verdict ok $? "Create the ML-DSA CA"
show_cert ca-pq.crt
echo
'
