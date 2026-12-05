#!/bin/sh
# Shows how the two servers are set up: the s_server command line and the nginx settings.
# Run it after the containers are up (docker compose up -d).
. "$(dirname "$0")/env.sh"

print_header \
  "How openssl s_server is started" \
  "What happens: this command runs inside the container openssl-pqc." \
  "Each option in plain words:" \
  "  -tls1_3          only the newest TLS version" \
  "  -groups          the key exchange methods it offers: the post-quantum hybrid" \
  "  -cert / -key     the post-quantum certificate (ML-DSA-65) and its private key" \
  "  -dcert / -dkey   a second, classic certificate (ECDSA) for older clients" \
  "  -www             answer every request with a page about the connection"

docker inspect --format '{{join .Config.Entrypoint " "}} {{join .Config.Cmd " "}}' openssl-pqc || exit 1

print_header \
  "How nginx is configured" \
  "What happens: these lines of nginx.conf decide what nginx offers." \
  "  ssl_protocols       the TLS versions it accepts" \
  "  ssl_ecdh_curve      the key exchange methods, in order: the hybrid comes first" \
  "  ssl_certificate     the certificates; the server picks one by what the client" \
  "                      supports: ML-DSA (post-quantum) or ECDSA (classic)"

grep -E "^ *(listen|ssl_protocols|ssl_ecdh_curve|ssl_certificate|ssl_certificate_key) " nginx.conf

echo
