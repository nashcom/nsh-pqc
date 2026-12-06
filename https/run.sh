#!/bin/bash
# HTTPS lab: TLS 1.3 with a post-quantum key exchange and certificate.
# Each script prints its own header; run.sh adds a header only for what it does itself.
# At the end a summary lists the result of every test (see testlib.sh).
# Usage: run.sh        run the lab
#        run.sh down   stop and remove the containers
. "$(dirname "$0")/env.sh"

if [ "$1" = "down" ]
then
  print_header "Stop the containers"
  docker compose down
  exit $?
fi

run_all()
{
  if [ ! -f tls/mldsa65.key ]
  then
    sh ./create_key_cert.sh
    [ -s tls/mldsa65.crt ] || return 1
  fi

  print_header \
    "Start the servers" \
    "What happens: two web servers start on a private Docker network: nginx and" \
    "openssl s_server. Both use the same two certificates and offer the hybrid" \
    "post-quantum key exchange X25519MLKEM768. No ports are opened on your computer."
  docker compose --progress plain up -d
  verdict ok $? "Start nginx and openssl s_server" || return 1
  sleep 3

  sh ./show_servers.sh

  sh ./openssl_client.sh
  sh ./test_curl.sh
}

run_with_summary run_all
RC=$?

print_runtime

print_header "Done. Stop with: ./run.sh down"
exit $RC
