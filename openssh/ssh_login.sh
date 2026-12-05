#!/bin/sh
# Usage: ssh_login.sh [remote command]   (default: uname -a)
# Logs in to sshd-pqc and shows the negotiated key exchange and host key.
# SSH_KEX and SSH_HOSTKEY (default ssh-mldsa44-ed25519) in .env force algorithms. FULL=1 prints the complete ssh -v output.
. "$(dirname "$0")/env.sh"

OPTS=""

[ -n "$SSH_KEX" ] && OPTS="$OPTS -o KexAlgorithms=$SSH_KEX"
[ -n "$SSH_HOSTKEY" ] && OPTS="$OPTS -o HostKeyAlgorithms=$SSH_HOSTKEY"

ERR=$(mktemp)

print_header \
  "Log in to sshd-pqc" \
  "What happens: the client logs in with the new key and runs a command on the" \
  "server (${1:-uname -a}). The answer of the server is shown below."

# OPTS is split on purpose: it only holds -o options without spaces
run_tool ssh -v -o UserKnownHostsFile=/tmp/known_hosts -o StrictHostKeyChecking=accept-new -i /keys/id_mldsa44_ed25519 $OPTS demo@sshd-pqc "${1:-uname -a}" 2> "$ERR"
RC=$?

if grep -q "not accessible" "$ERR"
then
  echo
  echo "The user key is missing. Create it first with: ./create_keys.sh"
fi

verdict ok "$RC" "Login with the ML-DSA hybrid user key"

print_header \
  "Negotiated algorithms (ssh -v)" \
  "Only the important lines of the detailed output are shown; FULL=1 shows all." \
  "What to look for: 'kex: algorithm: mlkem768x25519-sha256' is the post-quantum" \
  "key exchange. 'Server host key' is the one asked for by SSH_HOSTKEY: the" \
  "post-quantum ssh-mldsa44-ed25519 by default. Set SSH_HOSTKEY= (empty) in .env" \
  "to let ssh choose; it then takes ssh-ed25519."

if [ "$FULL" = "1" ]
then
  cat "$ERR"
else
  grep -iE 'kex:|host key|authenticat|cipher|offering|skipping|identity|will attempt|pubkey|permission denied' "$ERR"
fi

check_grep "Key exchange is the post-quantum mlkem768x25519-sha256" "$ERR" "kex: algorithm: mlkem768x25519-sha256"

if [ -n "$SSH_HOSTKEY" ]
then
  check_grep "Host key is $SSH_HOSTKEY" "$ERR" "Server host key: $SSH_HOSTKEY"
fi

rm -f "$ERR"

echo
exit $RC
