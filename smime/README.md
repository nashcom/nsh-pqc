# S/MIME

Signing and encrypting e-mail with classic and post-quantum certificates.

## How it works

S/MIME is the standard for signing and encrypting individual e-mail messages. It uses the X.509
certificate of each person, issued by a CA, and the CMS message format (**RFC 5652**, profiled in
**RFC 8551**). The protection stays with the message, not with the connection, for as long as the
message exists.

- **Signing.** The sender calculates a hash of the message and signs it with the private key of
  their certificate. The message carries the certificate. The receiver checks the signature
  and checks that the certificate chains to a CA they trust.
- **Encrypting.** The sender encrypts the message with a random key (AES), and then wraps that
  key once for each recipient with the public key from the recipient's certificate. That
  needs the certificate of every recipient before sending: from a directory, or from a mail
  they signed earlier. Today the wrapping uses RSA (or elliptic curve key agreement).

## Where the quantum threat is, and what changes

| Part                      | Classical today | Threat                         | Post-quantum                |
|:--------------------------|:----------------|:-------------------------------|:----------------------------|
| Wrapping the key (step 1) | RSA, ECDH       | Stored mail opened later       | ML-KEM, in CMS via RFC 9629 |
| Signature (step 2)        | RSA, ECDSA      | Forged signature (while valid) | ML-DSA                      |

- **Encryption is the urgent part**, and for S/MIME it is also the hard part. Mail is kept for years
  in mailboxes and archives, so a recording is a stored copy. And unlike TLS, there is no
  "update the software" shortcut: a post-quantum recipient needs a new key (**ML-KEM**) and a
  certificate for it, and the sender needs that certificate.
- **Two certificates per person.** ML-KEM can only encrypt and **ML-DSA** can only sign, so where one
  RSA certificate did both, a post-quantum user has two.
- **The sizes grow**, see the results below: a signed message is several times larger, and so
  are certificates and directories.
- **Everything has to move together.** Mail clients, mobile devices, gateways, archives and DLP
  all parse CMS, and every receiver needs the new CA. Most deployed certificates are still RSA,
  and this is why S/MIME is the most complex case (see [../docs/smime.md](../docs/smime.md)). It
  needs its own migration strategy and is not part of the core scope of this repository.

## What to check in your own environment

1. Who has an S/MIME certificate, from which CA, with which key type and validity?
2. Do your mail clients, mobile devices, gateways and archives have a date for post-quantum CMS
   support? Ask the vendors.
3. Where do mails need to stay readable for years (archive, legal hold)? They come first.

## The lab

`openssl cms` signs and encrypts with a classic RSA certificate and with post-quantum
certificates side by side. The two steps of [the migration](../docs/two-steps.md) are kept apart,
and every header says which one it belongs to:

| Step | S/MIME function                        | Why it matters                             |
|:-----|:---------------------------------------|:-------------------------------------------|
| 1    | Encryption: the content key is wrapped | Urgent: stored mail can be decrypted later |
| 2    | Signatures, certificates, CAs          | New keys and trust; less urgent            |

1. Setup: two test CAs (RSA and ML-DSA-65) and three certificates for Alice: RSA (signs and
   encrypts), ML-DSA-65 (signs) and ML-KEM-768 (encrypts).
2. Step 1: a message is encrypted to the RSA and to the **ML-KEM** certificate and decrypted.
3. Step 2: a message is signed with each signing certificate and verified, then changed, then
   verified against the wrong CA.

Result with **OpenSSL 3.5.10**:

| Step | Function                | Result                                                    |
|:-----|:------------------------|:----------------------------------------------------------|
| 1    | Encrypt, RSA            | Works                                                     |
| 1    | Encrypt, ML-KEM         | Not possible: `cms` has no KEM recipient (RFC 9629)       |
| 2    | Sign and verify, RSA    | Works                                                     |
| 2    | Sign and verify, ML-DSA | Works with `-md sha512`; message 13156 against 3089 bytes |

## Quick start

```
./run.sh
```

`run.sh` explains each step in a header; `./run.sh down` deletes the keys. The steps by hand:

| Script             | Step  | What it does                                                    |
|:-------------------|:------|:----------------------------------------------------------------|
| create_ca.sh       | Setup | Creates the RSA CA and the ML-DSA-65 CA                         |
| create_users.sh    | Setup | Creates Alice's RSA, ML-DSA-65 and ML-KEM-768 certificates      |
| encrypt_decrypt.sh | 1     | Encrypts to RSA and to ML-KEM, and decrypts                     |
| sign_verify.sh     | 2     | Signs and verifies, and shows a changed message and the wrong CA |

## Results

Every test prints `[ PASSED ]` or `[ FAILED ]`, and `./run.sh` ends with a summary and exits with 1 if
anything FAILED. A test that is meant to fail (a changed message, the wrong CA) is PASSED when it is
refused. The **ML-KEM** encryption is a known limit of OpenSSL 3.5, checked as a test that is expected
to fail: PASSED today, and FAILED on the day a newer OpenSSL can do it, as the signal to update
the docs. The helpers are in [testlib.sh](../testlib.sh).

## What to know

- These are lab keys without a password, in the Docker volume `smime-pqc-data`, never in git.
- Real S/MIME needs a CA that your mail clients trust, and clients that understand the new
  algorithms. The lab shows the cryptography, not what Outlook, Notes or a phone will do with it.
- Who signed is the certificate (`emailProtection`, the address in the subject alternative name);
  the lab certificates use `alice@example.com`.

## Options

Set in `.env` (see `.env.example`); every setting has a default:

| Setting     | Default                            | Meaning                         |
|:------------|:-----------------------------------|:--------------------------------|
| SMIME_IMAGE | ghcr.io/nashcom/domino-nrpc-proxy  | Image that provides openssl 3.5 |

| Container  | Role                                  | Ports |
|:-----------|:--------------------------------------|:------|
| smime-pqc  | Runs the openssl commands, then exits | none  |
