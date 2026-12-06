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
  "The OpenSSL of the Nash!Com image does the work in a throwaway container:" \
  "nothing is needed on this computer except Docker."

# tls/ must belong to you (the container writes as you) and be enterable by the other users that
# read the keys in the labs (nginx, ...), whatever your umask was.
umask 022
mkdir -p tls

if [ ! -w tls ]
then
  echo "tls/ is not writable for you (owner: $(ls -ld tls | awk '{print $3}')). Remove it or fix the owner, then run again:" >&2
  echo "  sudo chown -R $(id -u):$(id -g) tls" >&2
  exit 1
fi

chmod 755 tls

# The files must belong to you, not to root: the container runs with your user and group id.
# A native path for the volume (on Windows with Git Bash the Unix style path does not work)
TLS_HOST_DIR=$(cd tls && { pwd -W 2> /dev/null || pwd; })
MAKE_HOST_FILE=$(cd "$SCRIPT_DIR" && { pwd -W 2> /dev/null || pwd; })/make_key_cert.sh

docker run --rm --entrypoint sh --user "$(id -u):$(id -g)" \
  -v "$TLS_HOST_DIR:/out" -v "$MAKE_HOST_FILE:/make_key_cert.sh:ro" \
  -w /out "${OPENSSL_IMAGE:-ghcr.io/nashcom/domino-nrpc-proxy:latest}" /make_key_cert.sh

[ -s tls/mldsa65.crt ] && [ -s tls/ecdsa384.crt ]
verdict ok $? "Create the ML-DSA-65 and the ECDSA P-384 certificate"

echo
