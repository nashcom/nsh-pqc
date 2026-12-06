#!/bin/bash
# SMTP lab: post-quantum key exchange for STARTTLS.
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
  print_header \
    "Start Postfix" \
    "What happens: an image based on Alpine Linux is built and the mail server" \
    "Postfix starts. It makes its own certificate when it starts. Mail servers" \
    "rarely check certificates, so the certificate type hardly matters: what" \
    "counts is the key exchange. Postfix offers X25519MLKEM768 first."
  docker compose --progress plain up -d --build
  verdict ok $? "Build and start Postfix" || return 1
  sleep 3

  sh ./smtp_check.sh X25519MLKEM768
  sh ./smtp_check.sh X25519
}

run_with_summary run_all
RC=$?

print_runtime

print_header "Done. Stop with: ./run.sh down"
exit $RC
