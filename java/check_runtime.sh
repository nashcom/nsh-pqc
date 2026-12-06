#!/bin/sh
# Usage: check_runtime.sh ID   (ids are in runtimes.list: semeru17, semeru21, semeru25, ...)
# Starts the container of one Java runtime on the lab network and runs the tests of
# check_in_container.sh against the test server (started by run.sh). Needs Docker and an internet connection.
. "$(dirname "$0")/env.sh"

ID="$1"
LINE=$(runtime_line "$ID")

if [ -z "$LINE" ]
then
  echo "Unknown runtime: $ID. Known: $(runtime_ids | tr '\n' ' ')" >&2
  exit 1
fi

TITLE=$(echo "$LINE" | cut -d'|' -f2)
IMAGE=$(echo "$LINE" | cut -d'|' -f3)
PKG=$(echo "$LINE" | cut -d'|' -f4)
JDK_PACKAGE=$(echo "$LINE" | cut -d'|' -f5)
JAVA_COMMAND=$(echo "$LINE" | cut -d'|' -f6)
WORK_DIR=$(echo "$LINE" | cut -d'|' -f7)

print_header "$TITLE" \
  "What happens: the container $IMAGE is started, its packages are updated (where the runtime" \
  "comes from a package manager) and the tests run. The container is thrown away afterwards." \
  "Nothing is changed on your machine."

# The repository is mounted read-only: the scripts, the Java programs and the test certificates are in it
REPO_DIR=$(cd .. && pwd)

# A tag like open-25-jdk moves: pull first, so the newest image of the tag is tested. If the pull
# fails (offline, rate limit) the local copy is used; the exact Java version in the table says which.
# A runtime with the package manager "none" (Domino) is a local product image: it is used as it is,
# a pull could replace the tag of your own build with another image.
if [ "$PKG" = "none" ]
then
  echo "Local image, no pull: $IMAGE"
else
  echo "Pull the image: $IMAGE"
  if ! docker pull "$IMAGE"
  then
    echo "The pull failed. A local copy of the image, if there is one, is used."
  fi
fi
echo

LOG=$(mktemp)
docker run --rm --network pqc-lab --entrypoint sh -v "$REPO_DIR:/pqc:ro" "$IMAGE" /pqc/java/check_in_container.sh "$TITLE" "$SERVER_NAME" "$PKG" "$JDK_PACKAGE" "$JAVA_COMMAND" "$WORK_DIR" 2>&1 | tee "$LOG"

# No result line at all means the container did not run (image not found, no network)
if ! grep -q '^\[ ' "$LOG"
then
  verdict ok 1 "$TITLE: the container ran (image $IMAGE)"
fi

# The results of this runtime for the table at the end of run.sh. The container prints one line:
#   result : Runtime | Java | JVM | Default hybrid | Forced hybrid | ML-DSA TLS | ML-KEM API | ML-DSA API
if [ -n "$JAVA_RESULTS" ]
then
  grep '^  result :' "$LOG" | while IFS= read -r VLINE
  do
    echo "$VLINE" | cut -d: -f2- | sed 's/ *| */|/g; s/^ *//; s/ *$//' >> "$JAVA_RESULTS"
  done
fi

rm -f "$LOG"
