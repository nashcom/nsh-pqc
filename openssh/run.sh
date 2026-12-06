#!/bin/bash
# OpenSSH lab: post-quantum key exchange and key types.
# Each script prints its own header; run.sh adds a header only for what it does itself.
# At the end a summary lists the result of every test (see verdict in ../lib.sh).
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
  sh ./create_keys.sh
  verdict ok $? "Create the user key and the CA key" || return 1

  print_header \
    "Start sshd" \
    "What happens: an image based on Alpine Linux is built and the SSH server" \
    "starts. It creates server keys of every type it supports, including the" \
    "post-quantum one. The fingerprints are in the log: docker logs sshd-pqc."
  docker compose --progress plain up -d --build
  verdict ok $? "Build and start sshd" || return 1
  sleep 3

  sh ./ssh_info.sh
  sh ./ssh_login.sh
  sh ./sign_verify.sh
  sh ./ssh_cert.sh
}

run_with_summary run_all
RC=$?

print_runtime

print_header "Done. Stop with: ./run.sh down"
exit $RC
