#!/bin/sh
# Sourced by all scripts: works from any directory and reads .env.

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
