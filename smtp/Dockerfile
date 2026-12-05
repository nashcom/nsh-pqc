# Postfix with post-quantum key exchange for STARTTLS, on Alpine. The same image also serves
# as the test client (openssl s_client). Needs OpenSSL 3.5 or later (alpine:latest has it).
# Pin ALPINE_TAG to freeze the demo.

ARG ALPINE_TAG=latest
FROM alpine:${ALPINE_TAG}

RUN apk add --no-cache postfix openssl

COPY main.cf /etc/postfix/main.cf
COPY entrypoint.sh /entrypoint.sh

EXPOSE 25

ENTRYPOINT ["/entrypoint.sh"]
