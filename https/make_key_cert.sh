#!/bin/sh
# Runs INSIDE a container (create_key_cert.sh starts it with the Nash!Com image) and writes the keys,
# certificates and their text dumps into the current directory, which is the directory tls/ of the host.
# The names and the commands are the ones the lab has always used.
SAN="subjectAltName=DNS:localhost,IP:127.0.0.1,IP:::1"

umask 022

openssl version || exit 1

openssl genpkey -algorithm ML-DSA-65 -out mldsa65.key || exit 1
openssl req -new -x509 -key mldsa65.key -out mldsa65.crt -days 365 -subj "/CN=localhost" -addext "$SAN" || exit 1

openssl pkey -in mldsa65.key -text -noout > mldsa65_key.txt
openssl x509 -in mldsa65.crt -text -noout > mldsa65_crt.txt

openssl genpkey -algorithm EC -pkeyopt ec_paramgen_curve:P-384 -out ecdsa384.key || exit 1
openssl req -new -x509 -key ecdsa384.key -sha384 -out ecdsa384.crt -days 365 -subj "/CN=localhost" -addext "$SAN" || exit 1

openssl pkey -in ecdsa384.key -text -noout > ecdsa384_key.txt
openssl x509 -in ecdsa384.crt -text -noout > ecdsa384_crt.txt

cat mldsa65.crt ecdsa384.crt > trust.pem

# The umask above makes the certificates and dumps readable for everybody, but openssl asks for 0600
# for a private key whatever the umask is. The labs mount this directory into containers that run as
# another user (nginx, Postfix, ...), which then cannot read the keys on Linux. These are throwaway
# localhost test keys, so they are made readable for everybody.
chmod 644 mldsa65.key ecdsa384.key
