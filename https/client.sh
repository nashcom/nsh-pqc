#!/bin/sh
# Runs any command in the client container on the network pqc-lab (openssl, curl, sh, ...).
# The servers are reachable as nginx-pqc:8443 and openssl-pqc:8443; the certificates are in /tls.
# Usage: client.sh <command> [arguments]
# With RUN_MODE=host in .env the command runs locally instead.
. "$(dirname "$0")/env.sh"

if [ $# -eq 0 ]
then
  echo "Usage: $0 <command> [arguments]" >&2
  exit 1
fi

run_tool "$@"
RC=$?

echo
exit $RC
