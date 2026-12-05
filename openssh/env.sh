#!/bin/sh
# Sourced by all scripts: works from any directory and reads .env.
# Tools run in the compose "client" container (image built from the Dockerfile).

SCRIPT_DIR=$(cd "$(dirname "$0")" && pwd)

# print_header, ensure_network
. "$SCRIPT_DIR/../lib.sh"

# verdict, check_ok, check_fail, check_grep, run_with_summary, function_source
TESTLIB_FUNCTION_FILES="$SCRIPT_DIR/../lib.sh $SCRIPT_DIR/../testlib.sh"
. "$SCRIPT_DIR/../testlib.sh"

cd "$SCRIPT_DIR" || exit 1

ensure_network

# Show the full image build output (set BUILDKIT_PROGRESS=auto for the compact view)
export BUILDKIT_PROGRESS="${BUILDKIT_PROGRESS:-plain}"

if [ -f .env ]
then
  set -a
  . ./.env
  set +a
fi

SSH_KEX="${SSH_KEX:-}"
# Default: the post-quantum host key; set SSH_HOSTKEY= (empty) in .env to let ssh choose
SSH_HOSTKEY="${SSH_HOSTKEY-ssh-mldsa44-ed25519}"


# Runs a command in the client container
run_tool()
{
  docker compose run --rm -T --name ssh-client-pqc client "$@"
}
