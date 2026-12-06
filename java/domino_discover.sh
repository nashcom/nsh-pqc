#!/bin/sh
# Shows the Java that comes with Domino: /opt/hcl/domino/bin/java, run from the data directory.
# Nothing is installed or changed, and no Domino server is started. It runs on a computer with Domino
# installed (for example in WSL), or inside a Domino container (the entrypoint is replaced).
# Usage (from the repository directory):
#   sh java/domino_discover.sh
#   docker run --rm --entrypoint sh -v "$PWD:/pqc:ro" hclcom/domino:latest /pqc/java/domino_discover.sh
# Java runs as the user notes, never as root. The Domino container already runs as notes; on a
# computer with Domino installed the script starts itself again as notes.
# The data directory is DOMINO_DATA_PATH, or /local/notesdata if that is not set.
. "$(dirname "$0")/../lib.sh"

DOMINO_JAVA=/opt/hcl/domino/bin/java

# Domino is never run as root, and neither is its Java: it runs as the user "notes". In the Domino
# container that is already so. On a computer with Domino installed the script starts itself again
# as notes (from root with runuser or su, from another user with sudo).
if [ "$(id -un)" != "notes" ]
then
  SELF="$(cd "$(dirname "$0")" && pwd)/$(basename "$0")"

  if ! id notes > /dev/null 2>&1
  then
    echo "The user notes does not exist on this computer. Domino runs as notes." >&2
    exit 1
  fi

  echo "You are $(id -un): the script runs again as the user notes."

  if [ "$(id -u)" = "0" ]
  then
    if command -v runuser > /dev/null 2>&1
    then
      exec runuser -u notes -- sh "$SELF"
    fi

    exec su -s /bin/sh notes -c "sh '$SELF'"
  fi

  if command -v sudo > /dev/null 2>&1
  then
    exec sudo -u notes sh "$SELF"
  fi

  echo "No way found to become the user notes (no runuser, su as root, or sudo)." >&2
  exit 1
fi

print_header "The Java of Domino" \
  "What happens: $DOMINO_JAVA is started from the Domino data directory. The version is" \
  "shown, and whether the compiler module is there (without it a program cannot be started from" \
  "its source file). Nothing is installed and no Domino server is started."

# Domino has to be started from its data directory: java is run from there too
DATA_DIR="${DOMINO_DATA_PATH:-/local/notesdata}"

if [ -d "$DATA_DIR" ]
then
  cd "$DATA_DIR" || exit 1
else
  echo "Data directory $DATA_DIR not found: staying in $(pwd)"
fi

# The Domino java wrapper stops without a notes.ini. A container started without the Domino entrypoint
# has none: a minimal file is made (it goes away with the container). An existing one is never touched.
if [ ! -f notes.ini ] && [ -w . ]
then
  printf '[Notes]\nDirectory=%s\n' "$(pwd)" > notes.ini
  echo "No notes.ini here: a minimal one was created in $(pwd) (throwaway container only)."
fi

echo "user      : $(id)"
echo "directory : $(pwd)"
echo "Notes_ExecDirectory : ${Notes_ExecDirectory:-(not set)}"
echo "LOTUS               : ${LOTUS:-(not set)}"
echo "DOMINO_DATA_PATH    : ${DOMINO_DATA_PATH:-(not set)}"
echo "LD_LIBRARY_PATH     : ${LD_LIBRARY_PATH:-(not set)}"
echo

if [ ! -x "$DOMINO_JAVA" ]
then
  echo "$DOMINO_JAVA not found or not executable"
  exit 1
fi

ls -l "$DOMINO_JAVA"
[ -L "$DOMINO_JAVA" ] && echo "link to: $(readlink -f "$DOMINO_JAVA")"

echo
"$DOMINO_JAVA" -version 2>&1 | head -n 5

echo
echo "compiler module:"
"$DOMINO_JAVA" --list-modules 2>&1 | grep -E 'jdk.compiler|java.base' || echo "  (not listed)"

echo
echo "providers and system properties:"
"$DOMINO_JAVA" -XshowSettings:properties -version 2>&1 | grep -E 'java.vendor |java.vm.name|java.runtime.version|java.specification.version|os.arch'

echo

