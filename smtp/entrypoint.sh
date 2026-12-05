#!/bin/sh
# Creates a self-signed certificate (new for each container), applies the TLS group list
# and runs Postfix in the foreground.

SMTP_KEY_TYPE="${SMTP_KEY_TYPE:-ecdsa}"
SMTP_GROUPS="${SMTP_GROUPS:-X25519MLKEM768 X25519 prime256v1 secp384r1}"

TLS_DIR=/etc/postfix/tls

mkdir -p "$TLS_DIR"

case "$SMTP_KEY_TYPE" in

  ecdsa)
    openssl genpkey -algorithm EC -pkeyopt ec_paramgen_curve:P-384 -out "$TLS_DIR/server.key" || exit 1
    ;;

  mldsa65)
    openssl genpkey -algorithm ML-DSA-65 -out "$TLS_DIR/server.key" || exit 1
    ;;

  *)
    echo "Invalid SMTP_KEY_TYPE [$SMTP_KEY_TYPE]: use ecdsa or mldsa65" >&2
    exit 1
    ;;
esac

chmod 600 "$TLS_DIR/server.key"

openssl req -new -x509 -key "$TLS_DIR/server.key" -out "$TLS_DIR/server.crt" -days 365 \
  -subj "/CN=postfix-pqc" -addext "subjectAltName=DNS:postfix-pqc,DNS:localhost" || exit 1

postconf -e "tls_eecdh_auto_curves = $SMTP_GROUPS"

echo "Certificate:"
openssl x509 -in "$TLS_DIR/server.crt" -noout -subject -ext subjectAltName
echo "TLS groups: $SMTP_GROUPS"

exec postfix start-fg
