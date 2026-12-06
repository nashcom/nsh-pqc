#!/bin/sh
# Usage: check_distro.sh ID   (ids are in env.sh: rhel10, rocky10, alma10, sles16, ubuntu2604, debian13, alpine)
# Starts the container of one distribution, installs the OpenSSL and OpenSSH client packages, checks
# what they offer, updates all packages and checks again. Needs Docker and an internet connection.
. "$(dirname "$0")/env.sh"

ID="$1"
LINE=$(distro_line "$ID")

if [ -z "$LINE" ]
then
  echo "Unknown distribution: $ID. Known: $(distro_ids | tr '\n' ' ')" >&2
  exit 1
fi

TITLE=$(echo "$LINE" | cut -d'|' -f2)
IMAGE=$(echo "$LINE" | cut -d'|' -f3)
PKG=$(echo "$LINE" | cut -d'|' -f4)

print_header "$TITLE" \
  "What happens: the container $IMAGE is started and thrown away afterwards." \
  "Nothing is changed on your machine."

# The repository is mounted read-only: the script in the container uses lib.sh and testlib.sh from it
REPO_DIR=$(cd .. && pwd)

LOG=$(mktemp)
docker run --rm -v "$REPO_DIR:/pqc:ro" "$IMAGE" sh /pqc/distros/check_in_container.sh "$PKG" "$TITLE" 2>&1 | tee "$LOG"

# No result line at all means the container did not run (image not found, no network)
if ! grep -q '^\[ ' "$LOG"
then
  verdict ok 1 "$TITLE: the container ran (image $IMAGE)"
fi

# The versions of this distribution for the table at the end of run.sh. The container prints one line:
#   after the update : Release name | OpenSSL | OpenSSH | libc | Step 1 TLS | Step 1 SSH | Step 2 TLS | Step 2 SSH | curl and its TLS library | Step 1 curl
if [ -n "$DISTROS_VERSIONS" ]
then
  grep '^  after the update :' "$LOG" | while IFS= read -r VLINE
  do
    echo "$VLINE" | cut -d: -f2- | sed 's/ *| */|/g; s/^ *//; s/ *$//' >> "$DISTROS_VERSIONS"
  done
fi

rm -f "$LOG"
