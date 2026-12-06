#!/bin/bash
# ACME lab: a post-quantum certificate from a test ACME server, served by nginx.
# Each script prints its own header; run.sh adds a header only for what it does itself.
# At the end a summary lists the result of every test (see testlib.sh).
# Usage: run.sh        run the lab
#        run.sh down   stop and remove the containers
. "$(dirname "$0")/env.sh"

if [ "$1" = "down" ]
then
  print_header "Stop the containers"
  docker compose --profile lego --profile nginx down
  exit $?
fi

run_all()
{
  sh ./lego_pebble.sh || return 1
  sh ./show_chain.sh
  sh ./nginx_lego.sh || return 1
  sh ./test_nginx.sh
}

run_with_summary run_all
RC=$?

print_runtime

print_header "Done. Stop with: ./run.sh down"
exit $RC
