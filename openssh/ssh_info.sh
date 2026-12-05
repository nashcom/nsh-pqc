#!/bin/sh
# Shows what the OpenSSH in the image supports.
. "$(dirname "$0")/env.sh"

print_header \
  "OpenSSH version" \
  "What happens: the version of OpenSSH is shown, then the key types and the" \
  "key exchange methods it supports." \
  "What to look for: ssh-mldsa44-ed25519 (a post-quantum key type) and" \
  "mlkem768x25519-sha256 (a post-quantum key exchange)."
run_tool ssh -V

print_header "Key types (ssh -Q key)"
run_tool ssh -Q key

print_header "Key exchange algorithms (ssh -Q kex)"
run_tool ssh -Q kex

echo
