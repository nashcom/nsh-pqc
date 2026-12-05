#!/bin/sh
# Encrypts a message to the RSA certificate and to the ML-KEM certificate. The ML-KEM check is a
# known limit of the tested OpenSSL: PASSED while it cannot encrypt to ML-KEM, FAILED once it can.
. "$(dirname "$0")/env.sh"

run_lab '
[ -f msg.txt ] || printf "Hello Bob,\nthe meeting is at ten.\nAlice\n" > msg.txt

print_header "Step 1: Encrypt to the RSA certificate and decrypt" \
  "What happens: the sender encrypts to the public key of the RSA certificate. The" \
  "message key is wrapped with RSA, which a quantum computer can break later. This is" \
  "the S/MIME part that is urgent: encrypted mail is stored for years." \
  "What to look for: decryption returns the original text."
openssl cms -encrypt -aes-256-cbc -in msg.txt -out enc-rsa.msg alice-rsa.crt 2>&1
verdict ok $? "Encrypt to the RSA certificate"
openssl cms -cmsout -inform SMIME -in enc-rsa.msg -print 2>&1 | grep -E "d.ktri|d.kari|d.kemri|keyEncryptionAlgorithm" -A1 | grep -E "algorithm|d\."
openssl cms -decrypt -in enc-rsa.msg -recip alice-rsa.crt -inkey alice-rsa.key -out dec.txt 2>&1
cat dec.txt
tr -d "\r" < dec.txt | cmp -s - msg.txt
verdict ok $? "Decryption returns the original text"

print_header "Step 1: Encrypt to a signing-only certificate (ML-DSA)" \
  "What happens: the sender picks the post-quantum certificate that Alice uses for" \
  "signing. ML-DSA cannot encrypt, so this has to fail." \
  "What to look for: an error. A sender must choose the right certificate of a user."
openssl cms -encrypt -aes-256-cbc -in msg.txt -out enc-bad.msg alice-pq.crt 2>&1
verdict fail $? "Encrypting to a signing-only certificate is refused"

print_header "Step 1: Encrypt to the ML-KEM certificate" \
  "What happens: openssl cms tries to encrypt to the ML-KEM-768 certificate. S/MIME" \
  "needs the CMS method for key encapsulation (RFC 9629) for this." \
  "What to look for: an error means this version of OpenSSL cannot do it yet. That is" \
  "a known limit and counts as PASSED. If it works, the check FAILS on purpose: the" \
  "limit is gone and the documentation has to be updated."
openssl cms -encrypt -aes-256-cbc -in msg.txt -out enc-kem.msg alice-kem.crt 2>&1
KEM_RC=$?
verdict fail "$KEM_RC" "Known limit: this OpenSSL cannot encrypt to ML-KEM (FAILED means it can now: update the docs)"

if [ "$KEM_RC" = "0" ]
then
  print_header "Step 1: Decrypt with the ML-KEM key" \
    "What happens: Alice decrypts with the ML-KEM private key." \
    "What to look for: the original text, and a KEM recipient type in the message."
  openssl cms -cmsout -inform SMIME -in enc-kem.msg -print 2>&1 | grep -i "kem" | head -5
  openssl cms -decrypt -in enc-kem.msg -recip alice-kem.crt -inkey alice-kem.key -out dec-kem.txt 2>&1
  tr -d "\r" < dec-kem.txt | cmp -s - msg.txt
  verdict ok $? "Decryption with the ML-KEM key returns the original text"
fi
echo
'
