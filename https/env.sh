#!/bin/sh
# Sourced by all scripts: works from any directory, reads .env, sets defaults.
# Defaults must match compose.yml / .env.example.
#
# RUN_MODE=container (default): tools run in the compose "client" service and reach
#                               the containers nginx-pqc and openssl-pqc on 8443 by name
# RUN_MODE=host                 tools run locally against localhost and the published ports

SCRIPT_DIR=$(cd "$(dirname "$0")" && pwd)

# print_header, ensure_network, check_host_openssl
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

RUN_MODE="${RUN_MODE:-container}"
HTTPS_HOST="${HTTPS_HOST:-localhost}"
HTTPS_PORT="${HTTPS_PORT:-8443}"
OPENSSL_SERVER_PORT="${OPENSSL_SERVER_PORT:-8444}"
PQC_GROUP="${PQC_GROUP:-X25519MLKEM768}"
PQC_SIGALG="${PQC_SIGALG:-mldsa65}"
TESTSSL_IMAGE="${TESTSSL_IMAGE:-drwetter/testssl.sh:3.2}"


# Sets TARGET, CONNECT_HOST, CONNECT_PORT, VERIFY_HOST and TLS_DIR for "nginx" or "openssl"
select_target()
{
  local HOST_PORT

  TARGET="${1:-nginx}"

  case "$TARGET" in

    nginx)
      HOST_PORT="$HTTPS_PORT"
      ;;

    openssl)
      HOST_PORT="$OPENSSL_SERVER_PORT"
      ;;

    *)
      echo "Usage: $0 [nginx|openssl]" >&2
      exit 1
      ;;
  esac

  case "$RUN_MODE" in

    container)
      CONNECT_HOST="$TARGET-pqc" # the container name: the service name "nginx" is also used by the acme lab on the shared network
      CONNECT_PORT=8443
      VERIFY_HOST=localhost # name in the certificates
      TLS_DIR=/tls
      ;;

    host)
      [ "${HOST_OPENSSL_CHECK:-1}" = "1" ] && check_host_openssl

      if ! docker port "$TARGET-pqc" 8443 > /dev/null 2>&1
      then
        echo "Container $TARGET-pqc is not running or its port is not published." >&2
        echo "Host mode needs compose.ports.yml: set COMPOSE_FILE=compose.yml:compose.ports.yml in .env" >&2
        exit 1
      fi

      CONNECT_HOST="$HTTPS_HOST"
      CONNECT_PORT="$HOST_PORT"
      VERIFY_HOST="$HTTPS_HOST"
      TLS_DIR=tls
      ;;

    *)
      echo "Invalid RUN_MODE [$RUN_MODE]: use container or host" >&2
      exit 1
      ;;
  esac
}


# Runs a command in the client container or locally
run_tool()
{
  if [ "$RUN_MODE" = "container" ]
  then
    docker compose run --rm -T --name client-pqc client "$@"
  else
    "$@"
  fi
}
