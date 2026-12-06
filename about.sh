#!/bin/sh
# Shows which versions the images of the labs contain. The crypto libraries decide which
# post-quantum algorithms are available. Called by setup.sh, can be run on its own.
# Usage: about.sh [area ...]    areas: https, acme, smtp, openssh, smime (default: all)

cd "$(dirname "$0")" || exit 1

# print_header
. ./lib.sh

AREAS="${*:-https acme smtp openssh smime}"
RC=0

# Image of the Nash!Com stack; a different one can be set with NGINX_IMAGE in the environment
NASHCOM_IMAGE="${NGINX_IMAGE:-ghcr.io/nashcom/domino-nrpc-proxy:latest}"

# Runs a command in an image and prints its output; images built by the labs may not exist yet
about_image()
{
  local IMAGE="$1"
  local SCRIPT="$2"

  print_header "$IMAGE"

  if ! docker image inspect "$IMAGE" > /dev/null 2>&1 && [ "${IMAGE#*/}" = "$IMAGE" ]
  then
    echo "not built yet (run the area or ./setup.sh)"
    return
  fi

  docker run --rm --entrypoint sh "$IMAGE" -c "$SCRIPT" || RC=1
}

case " $AREAS " in
  *" https "*|*" acme "*|*" smime "*)
    about_image "$NASHCOM_IMAGE" '
      echo "nginx   : $(/nginx -v 2>&1 | cut -d/ -f2)"
      echo "openssl : $(openssl version | cut -d" " -f2)"
      echo "curl    : $(curl --version | head -n 1 | cut -d" " -f2)"
      echo "LEGO    : $(/lego --version 2>&1 | head -n 1 | cut -d" " -f3)"'
    ;;
esac

case " $AREAS " in
  *" openssh "*)
    about_image "nsh-pqc-openssh:latest" '
      V=$(ssh -V 2>&1)
      echo "ssh     : $(echo "$V" | cut -d, -f1 | cut -d_ -f2)"
      echo "openssl : $(echo "$V" | cut -d, -f2 | cut -d" " -f3)"'
    ;;
esac

case " $AREAS " in
  *" smtp "*)
    about_image "nsh-pqc-smtp:latest" '
      echo "postfix : $(postconf -h mail_version)"
      echo "openssl : $(openssl version | cut -d" " -f2)"'
    ;;
esac

echo
exit $RC
