#!/bin/sh
# SSH certificates: a CA key signs a user key, and sshd accepts it with no authorized_keys entry.
# Runs in the client container; the CA key comes from the volume ssh-keys. sshd must have been
# built with TrustedUserCAKeys (docker compose up -d --build, or ./run.sh).
. "$(dirname "$0")/env.sh"

# The container has no copy of the libraries: the functions it needs are sent along
HEADER_FUNCTION=$(function_source print_header verdict)

BODY='
  CA=/keys/ca_mldsa44_ed25519
  cd /tmp || exit 1

  if [ ! -f "$CA" ]
  then
    echo "The CA key is missing. Create it first with: ./create_keys.sh"
    exit 1
  fi

  # try_login keyfile: log in as demo with this key only, show the lines that matter
  try_login()
  {
    ssh -v -o BatchMode=yes -o IdentitiesOnly=yes -o UserKnownHostsFile=/tmp/known_hosts -o StrictHostKeyChecking=accept-new -i "$1" demo@sshd-pqc uname -a 2> /tmp/ssh.err
    RC=$?
    grep -E "Offering public key|Server accepts key|Authenticated to|Permission denied" /tmp/ssh.err
    return $RC
  }

  # new_key name: a key pair that is not in authorized_keys
  new_key()
  {
    ssh-keygen -q -t mldsa44-ed25519 -N "" -C "$1" -f "/tmp/$1"
  }

  print_header "Step 2: Log in with a key the server does not know" \
    "What happens: a new key pair (bob) is created. It is not in authorized_keys, so" \
    "sshd has never seen it, and no certificate exists yet." \
    "What to look for: Permission denied."
  new_key bob
  try_login /tmp/bob
  verdict fail $? "A key the server does not know is refused"

  print_header "Step 2: The CA signs the key: a certificate" \
    "What happens: the CA key signs bob public key. The certificate says who it is for" \
    "(key id), which user it may log in as (principal demo), and for how long (one hour)." \
    "What to look for: Type user certificate, the CA key, the principal demo, the validity," \
    "and the size of the certificate: a post-quantum CA signature is carried in it."
  ssh-keygen -s "$CA" -I bob@example.com -n demo -V +1h /tmp/bob.pub 2>&1
  ssh-keygen -L -f /tmp/bob-cert.pub 2>&1
  echo "certificate size: $(wc -c < /tmp/bob-cert.pub) bytes"

  print_header "Step 2: Log in with the certificate" \
    "What happens: the same key as before, now with its certificate. sshd trusts the CA" \
    "key (TrustedUserCAKeys), not bob. Nothing was added to authorized_keys." \
    "What to look for: the certificate is offered (…-CERT), the server accepts it, the" \
    "login works. One trusted CA key replaces a list of keys on every server."
  try_login /tmp/bob
  verdict ok $? "Login with the CA-signed certificate"

  print_header "Step 2: Failure: the certificate is for another user" \
    "What happens: a certificate with the principal other, but the login is as demo." \
    "What to look for: Permission denied: the principal has to match the user."
  new_key carol
  ssh-keygen -q -s "$CA" -I carol@example.com -n other -V +1h /tmp/carol.pub 2>&1
  try_login /tmp/carol
  verdict fail $? "A certificate for another user is refused"

  print_header "Step 2: Failure: the certificate has expired" \
    "What happens: a certificate that was valid from two hours to one hour ago." \
    "What to look for: Permission denied: expiry is how certificates limit the damage of" \
    "a stolen key, without touching the servers."
  new_key dave
  ssh-keygen -q -s "$CA" -I dave@example.com -n demo -V -2h:-1h /tmp/dave.pub 2>&1
  try_login /tmp/dave
  verdict fail $? "An expired certificate is refused"
  echo
'

run_tool sh -c "$HEADER_FUNCTION
$BODY" sh
