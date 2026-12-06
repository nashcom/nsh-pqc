#!/bin/sh
# Sourced by all scripts: works from any directory.
# The list of runtimes is in runtimes.list.
# Set RUNTIMES in .env or the environment to a list of ids to test fewer (default: all).

SCRIPT_DIR=$(cd "$(dirname "$0")" && pwd)

# print_header, ensure_network
. "$SCRIPT_DIR/../lib.sh"

# verdict, check_grep, run_with_summary, function_source
TESTLIB_FUNCTION_FILES="$SCRIPT_DIR/../lib.sh $SCRIPT_DIR/../testlib.sh"
. "$SCRIPT_DIR/../testlib.sh"

cd "$SCRIPT_DIR" || exit 1

if [ -f .env ]
then
  set -a
  . ./.env
  set +a
fi

# The test server: the NGINX image of the https lab, started with java/nginx.conf
NGINX_IMAGE="${NGINX_IMAGE:-ghcr.io/nashcom/domino-nrpc-proxy:latest}"
SERVER_NAME="nginx-java-pqc"

# The runtimes are in runtimes.list (id|title|container image), one per line.
# Comment lines and empty lines are left out.
RUNTIME_LIST=$(grep -v '^#' "$SCRIPT_DIR/runtimes.list" | grep -v '^$')

# runtime_ids: the ids of all runtimes, one per line
runtime_ids()
{
  echo "$RUNTIME_LIST" | cut -d'|' -f1
}

# runtime_line id: the line of one runtime; exit code 1 if the id is not known
runtime_line()
{
  echo "$RUNTIME_LIST" | grep "^$1|"
}

