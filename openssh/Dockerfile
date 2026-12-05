# OpenSSH with post-quantum key exchange and key types, on Alpine.
# alpine:latest currently ships OpenSSH 10.6 (Ubuntu: 10.2). Pin ALPINE_TAG to freeze the demo.

ARG ALPINE_TAG=latest
FROM alpine:${ALPINE_TAG}

RUN apk add --no-cache openssh \
 && adduser -D -s /bin/sh demo \
 && sed -i 's/^demo:!/demo:*/' /etc/shadow

COPY sshd_config /etc/ssh/sshd_config
COPY entrypoint.sh /entrypoint.sh

ENTRYPOINT ["/entrypoint.sh"]
