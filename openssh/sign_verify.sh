#!/bin/sh
# Signs a file with the ML-DSA hybrid user key (ssh-keygen -Y sign) and verifies it, including
# three failures. Runs in the client container; the key comes from the volume ssh-keys.
# If this version of ssh-keygen cannot sign with the key type, that is reported and the rest skipped.
. "$(dirname "$0")/env.sh"

# The container has no copy of the libraries: the functions it needs are sent along
HEADER_FUNCTION=$(function_source print_header verdict)

BODY='
  KEY=/keys/id_mldsa44_ed25519
  cd /tmp || exit 1

  if [ ! -f "$KEY" ]
  then
    echo "The user key is missing. Create it first with: ./create_keys.sh"
    exit 1
  fi

  printf "Release 1.0\nsha256 of the files follows here\n" > document.txt
  cp document.txt document-ed.txt
  ssh-keygen -q -t ed25519 -N "" -f /tmp/id_ed25519
  PRINCIPAL="alice@example.com"
  echo "$PRINCIPAL $(cut -d" " -f1,2 "$KEY.pub")" > allowed_signers
  echo "$PRINCIPAL $(cut -d" " -f1,2 /tmp/id_ed25519.pub)" > allowed_signers_ed

  print_header "Step 2: Sign a file with the ML-DSA hybrid key" \
    "What happens: ssh-keygen -Y sign signs document.txt with the same key that is used" \
    "to log in. This is the signature used for git commits and for signed releases." \
    "The namespace (-n file) says what the signature is for, so it cannot be reused." \
    "What to look for: a signature file, or an error: then this version of OpenSSH" \
    "cannot sign with this key type yet."
  ssh-keygen -Y sign -f "$KEY" -n file document.txt 2>&1
  SIGN_RC=$?
  verdict ok "$SIGN_RC" "Sign a file with the ML-DSA hybrid key"

  if [ "$SIGN_RC" != "0" ]
  then
    print_header "Step 2: not possible with this OpenSSH" \
      "ssh-keygen could not sign with the ML-DSA hybrid key, so there is nothing to verify." \
      "This is the result for this version. Check again with a newer OpenSSH."
    exit 0
  fi

  print_header "Step 2: Compare the size with a classic key" \
    "What happens: the same file is signed with a plain Ed25519 key." \
    "What to look for: the post-quantum signature is much larger. Where signatures are" \
    "stored or sent (git, releases), this size is carried along."
  ssh-keygen -Y sign -f /tmp/id_ed25519 -n file document-ed.txt 2>&1
  echo "ML-DSA hybrid signature: $(wc -c < document.txt.sig) bytes"
  echo "Ed25519 signature:       $(wc -c < document-ed.txt.sig) bytes"

  print_header "Step 2: Verify the signature" \
    "What happens: the receiver has a list of allowed signers (name and public key)." \
    "ssh-keygen -Y verify checks the file, the signature, the namespace and the signer." \
    "What to look for: Good signature for alice@example.com with the MLDSA44-ED25519 key."
  ssh-keygen -Y verify -f allowed_signers -I "$PRINCIPAL" -n file -s document.txt.sig < document.txt 2>&1
  verdict ok $? "Verify the signature with the allowed signer"

  print_header "Step 2: Failure: the file was changed" \
    "What happens: one line of the file is added after it was signed." \
    "What to look for: the verification fails. This is what a signature is for."
  { cat document.txt; echo "extra line"; } | ssh-keygen -Y verify -f allowed_signers -I "$PRINCIPAL" -n file -s document.txt.sig 2>&1
  verdict fail $? "A changed file is rejected"

  print_header "Step 2: Failure: another purpose" \
    "What happens: the signature was made for the namespace file, and is checked for git." \
    "What to look for: the verification fails: a signature cannot be reused elsewhere."
  ssh-keygen -Y verify -f allowed_signers -I "$PRINCIPAL" -n git -s document.txt.sig < document.txt 2>&1
  verdict fail $? "A signature for another purpose is rejected"

  print_header "Step 2: Failure: a receiver that does not know the new key" \
    "What happens: the list of allowed signers has only the classic Ed25519 key of alice." \
    "Every receiver has to be given the new public key: this is the trust problem of" \
    "step 2, in its simplest form (no CA needed, but a list to maintain)." \
    "What to look for: the verification fails because no signer matches."
  ssh-keygen -Y verify -f allowed_signers_ed -I "$PRINCIPAL" -n file -s document.txt.sig < document.txt 2>&1
  verdict fail $? "A receiver that does not know the key rejects it"
  echo
'

run_tool sh -c "$HEADER_FUNCTION
$BODY" sh
