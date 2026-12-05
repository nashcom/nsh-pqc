#!/bin/sh
# Sourced by all scripts: works from any directory and reads .env.
# run_lab "<shell script>" [arguments]: runs the script inside the tools container, in /work.

SCRIPT_DIR=$(cd "$(dirname "$0")" && pwd)

# print_header, ensure_network
. "$SCRIPT_DIR/../lib.sh"

# verdict, check_ok, check_fail, check_grep, run_with_summary, function_source
TESTLIB_FUNCTION_FILES="$SCRIPT_DIR/../lib.sh $SCRIPT_DIR/../testlib.sh"
. "$SCRIPT_DIR/../testlib.sh"

cd "$SCRIPT_DIR" || exit 1

ensure_network

if [ -f .env ]
then
  set -a
  . ./.env
  set +a
fi

# Shell functions sent into the container, together with print_header and verdict
LAB_FUNCTIONS='
# show_cert file: who, issued by, which key and which signature
show_cert()
{
  openssl x509 -in "$1" -noout -subject -issuer
  openssl x509 -in "$1" -noout -text | grep -E "Public Key Algorithm|Signature Algorithm" | awk "!seen[\$0]++"
  echo "certificate size: $(openssl x509 -in "$1" -outform DER | wc -c) bytes"
}

# run_quiet command...: prints the command, hides its output, shows it only if the command fails
run_quiet()
{
  echo "+ $*"
  QUIET_OUT=$("$@" 2>&1)
  QUIET_RC=$?
  if [ "$QUIET_RC" != "0" ]
  then
    echo "$QUIET_OUT"
    echo "exit code: $QUIET_RC"
  fi
  return $QUIET_RC
}

'

run_lab()
{
  HEADER_FUNCTION=$(function_source print_header verdict)
  BODY="$1"
  shift
  docker compose run --rm -T --no-deps tools -c "$HEADER_FUNCTION
$LAB_FUNCTIONS
cd /work || exit 1
$BODY" sh "$@"
}
