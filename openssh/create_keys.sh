#!/bin/sh
# Creates the demo user key and the demo CA key (both ML-DSA-44 + Ed25519 hybrid) in the Docker
# volume "ssh-keys". The user key is authorized for sshd; the CA key is trusted by sshd and signs
# certificates (ssh_cert.sh). The keys are generated inside the container, so the host needs
# no OpenSSH 10.x and the private keys never land in a folder of the host.
. "$(dirname "$0")/env.sh"

print_header \
  "Create the user key and the CA key" \
  "What happens: two key pairs are created with ssh-keygen. The user key is for" \
  "logging in; the CA key signs certificates for other keys. The type" \
  "mldsa44-ed25519 combines a post-quantum and a classic algorithm. The keys are" \
  "made inside a container and stay in a Docker volume, not on your computer."

docker compose run --rm -T --no-deps --name ssh-client-pqc client sh -c '
  if [ -f /keys/id_mldsa44_ed25519 ]
  then
    echo "User key exists in the volume ssh-keys, not overwriting"
  else
    ssh-keygen -q -t mldsa44-ed25519 -N "" -f /keys/id_mldsa44_ed25519 \
      && cp /keys/id_mldsa44_ed25519.pub /keys/authorized_keys \
      && chmod 644 /keys/authorized_keys || exit 1
  fi

  if [ -f /keys/ca_mldsa44_ed25519 ]
  then
    echo "CA key exists in the volume ssh-keys, not overwriting"
  else
    ssh-keygen -q -t mldsa44-ed25519 -N "" -C "pqc-lab-ca" -f /keys/ca_mldsa44_ed25519 || exit 1
  fi

  chmod 644 /keys/*.pub
  echo "user key:"
  ssh-keygen -l -f /keys/id_mldsa44_ed25519.pub
  echo "CA key:"
  ssh-keygen -l -f /keys/ca_mldsa44_ed25519.pub
'
RC=$?

echo
exit $RC
