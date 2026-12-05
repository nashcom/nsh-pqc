# S/MIME

Signed and encrypted e-mail with `openssl cms`, with classic and post-quantum certificates side
by side. S/MIME is the hardest case of the migration (see [../docs/smime.md](../docs/smime.md)):
this lab shows why, with real output. The two steps of [the migration](../docs/two-steps.md) are
kept apart, and every header says which one it belongs to:

| Step | S/MIME function                                | Why it matters                                   |
|------|------------------------------------------------|--------------------------------------------------|
| 1    | Encryption: the content key is wrapped         | Urgent: stored mail can be decrypted later       |
| 2    | Signatures, certificates, CAs                  | New keys and trust; less urgent                  |

## Purpose

S/MIME is persistent message encryption: stored mail stays exposed for as long as it is kept. It
needs its own migration strategy and is not part of the core scope; this area explores what
the tools can do today, and where they cannot yet.

In the lab:

1. Setup: two test CAs (RSA and ML-DSA-65) and three certificates for Alice: RSA (signs and
   encrypts), ML-DSA-65 (signs) and ML-KEM-768 (encrypts).
2. Step 1: a message is encrypted to the RSA and to the ML-KEM certificate and decrypted.
3. Step 2: a message is signed with each signing certificate and verified, then changed, then
   verified against the wrong CA.

S/MIME is different from TLS in one point: the post-quantum version of step 1 also needs new keys
and certificates (ML-KEM), so there is no "software update only" shortcut. A post-quantum
recipient needs two certificates, one to encrypt to and one to sign with.

Result with OpenSSL 3.5.10:

| Step | Function                | Result                                                  |
|------|-------------------------|---------------------------------------------------------|
| 1    | Encrypt, RSA            | Works                                                   |
| 1    | Encrypt, ML-KEM         | Not possible: `cms` has no KEM recipient (RFC 9629)     |
| 2    | Sign and verify, RSA    | Works                                                   |
| 2    | Sign and verify, ML-DSA | Works with `-md sha512`; message 13156 against 3089 bytes |

## Quick start

```
./run.sh
```

`run.sh` explains each step in a header; `./run.sh down` deletes the keys. The steps by hand:

| Script             | Step  | What it does                                                    |
|--------------------|-------|-----------------------------------------------------------------|
| create_ca.sh       | Setup | Creates the RSA CA and the ML-DSA-65 CA                         |
| create_users.sh    | Setup | Creates Alice's RSA, ML-DSA-65 and ML-KEM-768 certificates      |
| encrypt_decrypt.sh | 1     | Encrypts to RSA and to ML-KEM, and decrypts                     |
| sign_verify.sh     | 2     | Signs and verifies, and shows a changed message and the wrong CA |

## Results

Every test prints `[ PASSED ]` or `[ FAILED ]`, and `./run.sh` ends with a summary and exits with 1 if
anything FAILED. A test that is meant to fail (a changed message, the wrong CA) is PASSED when it is
refused. The ML-KEM encryption is a known limit of OpenSSL 3.5, checked as a test that is expected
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
|-------------|------------------------------------|---------------------------------|
| SMIME_IMAGE | ghcr.io/nashcom/domino-nrpc-proxy  | Image that provides openssl 3.5 |

| Container  | Role                                  | Ports |
|------------|---------------------------------------|-------|
| smime-pqc  | Runs the openssl commands, then exits | none  |
