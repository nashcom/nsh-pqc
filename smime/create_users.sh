#!/bin/sh
# Creates the S/MIME certificates of one user, Alice: RSA, ML-DSA (signing), ML-KEM (encryption).
. "$(dirname "$0")/env.sh"

run_lab '
SUBJ="/CN=Alice Example/emailAddress=alice@example.com"
printf "basicConstraints=CA:FALSE\nkeyUsage=digitalSignature,keyEncipherment\nextendedKeyUsage=emailProtection\nsubjectAltName=email:alice@example.com\n" > rsa.ext
printf "basicConstraints=CA:FALSE\nkeyUsage=digitalSignature,nonRepudiation\nextendedKeyUsage=emailProtection\nsubjectAltName=email:alice@example.com\n" > sign.ext
printf "basicConstraints=CA:FALSE\nkeyUsage=keyEncipherment\nextendedKeyUsage=emailProtection\nsubjectAltName=email:alice@example.com\n" > kem.ext

print_header "Setup: Alice, classic: one RSA certificate" \
  "What happens: today one RSA certificate does both jobs, signing and encryption." \
  "What to look for: one key for both; key usage digitalSignature and keyEncipherment."
run_quiet openssl req -new -newkey rsa:3072 -noenc -keyout alice-rsa.key -out alice-rsa.csr -subj "$SUBJ"
run_quiet openssl x509 -req -in alice-rsa.csr -CA ca-rsa.crt -CAkey ca-rsa.key -CAcreateserial -days 365 -extfile rsa.ext -out alice-rsa.crt
verdict ok $? "Create the RSA certificate"
show_cert alice-rsa.crt

print_header "Setup: Alice, post-quantum: an ML-DSA certificate for signing" \
  "What happens: ML-DSA can only sign. It is the replacement for the signing half of" \
  "the RSA key. The CA signs it with ML-DSA as well." \
  "What to look for: key ML-DSA-65, key usage digitalSignature only."
run_quiet openssl req -new -newkey ML-DSA-65 -noenc -keyout alice-pq.key -out alice-pq.csr -subj "$SUBJ"
run_quiet openssl x509 -req -in alice-pq.csr -CA ca-pq.crt -CAkey ca-pq.key -CAcreateserial -days 365 -extfile sign.ext -out alice-pq.crt
verdict ok $? "Create the ML-DSA certificate for signing"
show_cert alice-pq.crt

print_header "Setup: Alice, post-quantum: an ML-KEM certificate for encryption" \
  "What happens: ML-KEM can only encrypt, not sign. So a post-quantum user needs a" \
  "second certificate, and so does the sender: this is the S/MIME version of the" \
  "\"more than one certificate\" problem. A key that cannot sign cannot make a" \
  "certificate request, so the CA is given the public key directly." \
  "What to look for: key ML-KEM-768, signed by the ML-DSA CA, key usage keyEncipherment."
run_quiet openssl genpkey -algorithm ML-KEM-768 -out alice-kem.key
run_quiet openssl pkey -in alice-kem.key -pubout -out alice-kem.pub
run_quiet openssl x509 -new -force_pubkey alice-kem.pub -subj "$SUBJ" -CA ca-pq.crt -CAkey ca-pq.key -CAcreateserial -days 365 -extfile kem.ext -out alice-kem.crt
verdict ok $? "Create the ML-KEM certificate for encryption"
show_cert alice-kem.crt
echo
'
