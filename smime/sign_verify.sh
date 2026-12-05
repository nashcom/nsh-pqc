#!/bin/sh
# Signs a message with the RSA and the ML-DSA certificate and verifies it, including two failures.
# If this version of openssl cannot sign with ML-DSA, that is reported and the rest is skipped.
. "$(dirname "$0")/env.sh"

run_lab '
printf "Hello Bob,\nthe meeting is at ten.\nAlice\n" > msg.txt

print_header "Step 2: Sign with RSA" \
  "What happens: openssl cms signs the message with the classic RSA certificate. The" \
  "result is a signed e-mail in S/MIME format. The message text stays readable." \
  "What to look for: the algorithms in the signature and the size of the result."
openssl cms -sign -in msg.txt -signer alice-rsa.crt -inkey alice-rsa.key -out signed-rsa.msg 2>&1
verdict ok $? "Sign with RSA"
openssl cms -cmsout -inform SMIME -in signed-rsa.msg -print 2>&1 | grep "algorithm:" | sort -u
echo "signed message size: $(wc -c < signed-rsa.msg) bytes"

print_header "Step 2: Sign with ML-DSA-65" \
  "What happens: the same, with the post-quantum certificate. OpenSSL 3.5 does not pick" \
  "a digest for ML-DSA by itself, so it is named: -md sha512." \
  "What to look for: an ML-DSA algorithm and a much larger signed message. Mail" \
  "systems and mobile clients have to carry this size."
rm -f signed-pq.msg
openssl cms -sign -md sha512 -in msg.txt -signer alice-pq.crt -inkey alice-pq.key -out signed-pq.msg 2>&1
PQ_RC=$?
verdict ok "$PQ_RC" "Sign with ML-DSA-65 (needs -md sha512)"
if [ "$PQ_RC" = "0" ]
then
  openssl cms -cmsout -inform SMIME -in signed-pq.msg -print 2>&1 | grep "algorithm:" | sort -u
  echo "signed message size: $(wc -c < signed-pq.msg) bytes (RSA: $(wc -c < signed-rsa.msg))"
fi

print_header "Step 2: Verify the RSA signature" \
  "What happens: Bob checks the signature against the CA that issued the certificate." \
  "What to look for: Verification successful."
openssl cms -verify -in signed-rsa.msg -CAfile ca-rsa.crt -out /dev/null 2>&1
verdict ok $? "Verify the RSA signature"

print_header "Step 2: Failure: the RSA message was changed" \
  "What happens: one word of the signed message is altered on the way." \
  "What to look for: the verification fails. This is what a signature is for."
sed "s/at ten./at nine./" signed-rsa.msg > tampered.msg
openssl cms -verify -in tampered.msg -CAfile ca-rsa.crt -out /dev/null 2>&1
verdict fail $? "A changed message is rejected"

if [ "$PQ_RC" != "0" ]
then
  print_header "Step 2: ML-DSA: not possible with this OpenSSL" \
    "openssl cms could not sign with the ML-DSA certificate, so there is nothing to" \
    "verify. This is the result: the certificates exist, but this OpenSSL cannot use" \
    "them for S/MIME. Check again with a newer OpenSSL (SMIME_IMAGE in .env)."
  echo
  exit 0
fi

print_header "Step 2: Verify the ML-DSA signature" \
  "What happens: the same check against the post-quantum CA." \
  "What to look for: Verification successful."
openssl cms -verify -in signed-pq.msg -CAfile ca-pq.crt -out /dev/null 2>&1
verdict ok $? "Verify the ML-DSA signature"

print_header "Step 2: Failure: a client that only trusts the RSA CA" \
  "What happens: a receiver that has not been given the post-quantum CA verifies the" \
  "ML-DSA signed message. Every receiver needs the new CA, not only new software." \
  "What to look for: the verification fails because the certificate is not trusted."
openssl cms -verify -in signed-pq.msg -CAfile ca-rsa.crt -out /dev/null 2>&1
verdict fail $? "A receiver that trusts only the RSA CA rejects the ML-DSA signature"
echo
'
