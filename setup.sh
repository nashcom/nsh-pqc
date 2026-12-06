#!/bin/sh
# Checks the prerequisites and pulls current images for all areas (or one).
# Usage: setup.sh [area]    area: https, acme, smtp, openssh, smime (default: all)

cd "$(dirname "$0")" || exit 1

# print_header
. ./lib.sh

AREAS="https acme smtp openssh smime"
RC=0
RUN_START=$(date +%s)

# Show the full image build output (set BUILDKIT_PROGRESS=auto for the compact view)
export BUILDKIT_PROGRESS="${BUILDKIT_PROGRESS:-plain}"

if [ -n "$1" ]
then
  if [ ! -f "$1/compose.yml" ]
  then
    echo "Unknown area [$1]. Areas: $AREAS" >&2
    exit 1
  fi

  AREAS="$1"
fi

print_header \
  "Step 1: Check Docker" \
  "The labs run in containers: Docker with Compose 2.20 or later, and a running engine."

if ! command -v docker > /dev/null 2>&1
then
  echo "docker not found. Install Docker (Docker Desktop, or Docker Engine in WSL/Linux)." >&2
  exit 1
fi

docker --version

COMPOSE_VERSION=$(docker compose version --short 2>/dev/null)
COMPOSE_VERSION="${COMPOSE_VERSION#v}"

if [ -z "$COMPOSE_VERSION" ]
then
  echo "Docker Compose plugin not found (docker compose). Install Compose 2.20 or later." >&2
  exit 1
fi

echo "Docker Compose $COMPOSE_VERSION"

COMPOSE_MAJOR="${COMPOSE_VERSION%%.*}"
COMPOSE_REST="${COMPOSE_VERSION#*.}"
COMPOSE_MINOR="${COMPOSE_REST%%.*}"

if [ "$COMPOSE_MAJOR" -lt 2 ] || { [ "$COMPOSE_MAJOR" -eq 2 ] && [ "$COMPOSE_MINOR" -lt 20 ]; }
then
  echo "Compose $COMPOSE_VERSION is too old: 'include' in the acme area needs 2.20 or later." >&2
  exit 1
fi

if ! docker info > /dev/null 2>&1
then
  echo "The Docker engine is not running (or this user may not use it). Start Docker and run again." >&2
  exit 1
fi

echo "Docker engine is running"

# All areas share the network pqc-lab (external in the compose files)
if ! docker network inspect pqc-lab > /dev/null 2>&1
then
  docker network create pqc-lab > /dev/null || exit 1
  echo "Created Docker network pqc-lab"
else
  echo "Docker network pqc-lab exists"
fi

print_header \
  "Step 2: Check OpenSSL on the host (optional, not needed for the lab)" \
  "Only for RUN_MODE=host in the https area. The TLS keys are made in a container." \
  "OpenSSL 3.5 or later is required for ML-KEM and ML-DSA."

if command -v openssl > /dev/null 2>&1
then
  openssl version
  V=$(openssl version | awk '{print $2}')
  MAJOR="${V%%.*}"
  REST="${V#*.}"
  MINOR="${REST%%.*}"

  if [ "$MAJOR" -lt 3 ] || { [ "$MAJOR" -eq 3 ] && [ "$MINOR" -lt 5 ]; }
  then
    echo "Warning: older than 3.5, ./https/run.sh cannot run in RUN_MODE=host." >&2
  fi
else
  echo "Warning: openssl not found, ./https/run.sh cannot run in RUN_MODE=host." >&2
fi

print_header \
  "Step 3: Pull current images" \
  "Pulls the images of the areas: $AREAS" \
  "Images built from a Dockerfile (openssh, smtp) are rebuilt with a fresh Alpine base."

for AREA in $AREAS
do
  print_header "Area: $AREA"

  # COMPOSE_PROFILES=* includes the client, LEGO and testssl services
  ( cd "$AREA" && COMPOSE_PROFILES='*' docker compose pull --ignore-buildable ) || RC=1

  if [ -f "$AREA/Dockerfile" ]
  then
    ( cd "$AREA" && COMPOSE_PROFILES='*' docker compose build --pull ) || RC=1
  fi

  echo
done

case " $AREAS " in
  *" https "*)
    print_header \
      "Step 4: Create the test keys" \
      "Makes the TLS keys and certificates of the https lab (also used by the java area) in a throwaway" \
      "container of the image just pulled, so only Docker is needed. Keys that exist are not replaced:" \
      "to make new ones run ./https/create_key_cert.sh."

    if [ -s https/tls/mldsa65.key ] && [ -s https/tls/ecdsa384.key ]
    then
      echo "The keys exist in https/tls, nothing to do."
    else
      sh ./https/create_key_cert.sh || RC=1
    fi
    ;;
esac

sh ./about.sh $AREAS || RC=1

print_runtime $(( $(date +%s) - RUN_START ))

if [ "$RC" = "0" ]
then
  print_header "Ready. Run a lab with: cd <area> && ./run.sh"
else
  print_header "Finished with errors, see above."
fi

exit $RC
