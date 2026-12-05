#!/bin/sh
# Usage: smtp_check.sh [group]   (default: PQC_GROUP, X25519MLKEM768)
# Connects to Postfix, upgrades with STARTTLS offering only the given group and prints the
# negotiated TLS parameters, then the TLS lines Postfix logged for the connection.
# Try a classic group (X25519) to see the connection without the hybrid.
. "$(dirname "$0")/env.sh"

GROUP="${1:-$PQC_GROUP}"

if [ "$GROUP" = "X25519MLKEM768" ]
then
  NOTE="X25519MLKEM768 is the post-quantum hybrid: recorded mail stays safe."
else
  NOTE="$GROUP is a classic exchange: it works, but a recording could be broken later."
fi

print_header \
  "STARTTLS: the client offers only $GROUP" \
  "What happens: the client connects to Postfix and switches the plain mail" \
  "connection to an encrypted one (STARTTLS). It offers only one key exchange." \
  "$NOTE" \
  "What to look for: 'Negotiated TLS1.3 group' for the hybrid; for a classic group" \
  "openssl shows the same information as 'Peer Temp Key'."

OUT=$(mktemp)
printf 'EHLO smtp-client-pqc\r\nQUIT\r\n' | run_tool openssl s_client -starttls smtp -connect postfix-pqc:25 -groups "$GROUP" -brief 2>&1 | tee "$OUT"
# -brief names the hybrid group as "Negotiated TLS1.3 group" and a classic one as "Peer Temp Key"
if [ "$GROUP" = "X25519MLKEM768" ]
then
  check_grep "STARTTLS negotiates the group $GROUP" "$OUT" "Negotiated TLS1.3 group: $GROUP"
else
  check_grep "STARTTLS negotiates the group $GROUP" "$OUT" "Peer Temp Key: $GROUP,"
fi
rm -f "$OUT"

print_header \
  "Postfix log" \
  "What the server recorded about the same connection (the server's view)."

docker logs --tail 30 postfix-pqc 2>&1 | grep -iE 'tls|warning' | tail -n 5

echo
