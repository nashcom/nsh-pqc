#!/bin/bash
# S/MIME lab: signing and encryption with RSA and post-quantum certificates, using openssl cms.
# Each script prints its own header; run.sh adds a header only for what it does itself.
# At the end a summary lists the result of every test (see testlib.sh).
# Usage: run.sh        run the lab
#        run.sh down   remove the volume with the keys and certificates
. "$(dirname "$0")/env.sh"

if [ "$1" = "down" ]
then
  print_header "Remove the keys and certificates" \
    "The lab keys live in the Docker volume smime-pqc-data. They are deleted now."
  docker compose down -v
  exit $?
fi

run_all()
{
  sh ./create_ca.sh
  sh ./create_users.sh
  sh ./encrypt_decrypt.sh
  sh ./sign_verify.sh
}

run_with_summary run_all
RC=$?

print_runtime

print_header "Done. Remove the keys with: ./run.sh down"
exit $RC
