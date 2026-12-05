# Background

Why post-quantum cryptography, what replaces RSA and elliptic curves, and where to start.

## Why

- Shor's algorithm on a large enough quantum computer breaks RSA and elliptic curve cryptography.
  Estimates of the machine size needed for RSA-2048 keep falling, but such a machine does not exist yet.
- Harvest now, decrypt later: traffic recorded today can be read once that machine exists.
  This matters for key exchange first, because it protects data that has a long lifetime.
- Signatures matter later: they only need to be safe when they are checked.

## What replaces it

Standardized by NIST in August 2024 (**FIPS 203**, 204 and 205):

| Purpose            | Algorithm | Note                                        |
|:-------------------|:----------|:--------------------------------------------|
| Key exchange       | ML-KEM    | Runs on normal computers, not "quantum"     |
| Signatures         | ML-DSA    | Lattice based, the general purpose choice   |
| Signatures         | SLH-DSA   | Hash based, a different mathematical basis  |

Hybrids combine a classic and a post-quantum algorithm, so an attacker has to break both:

- TLS: `X25519MLKEM768` key exchange
- **OpenSSH**: `mlkem768x25519-sha256` key exchange (default in OpenSSH 10)

## First steps

1. TLS: with **OpenSSL 3.5** or later, `openssl s_client -connect yoursite:443 -brief` shows the
   negotiated group. Look for `X25519MLKEM768`. (`https/` does this in the lab.)
2. nginx on OpenSSL 3.5 offers it by default. If `ssl_ecdh_curve` pins a list, put
   `X25519MLKEM768` first.
3. OpenSSH 10 uses `mlkem768x25519-sha256` by default; newer clients warn when a connection is
   not post-quantum. (`openssh/` does this in the lab.)
4. List every RSA and elliptic curve key you have. Key exchange first, signatures next.

## Status of the standards and dates

NIST has drafted a plan to deprecate RSA and elliptic curves after 2030 and disallow them after
2035 (**NIST IR 8547**, draft at the time of writing). Check the current text before you rely on a date.

## References

NIST standards and plans:

| Document                  | Subject                                           | Link                                                      |
|:--------------------------|:--------------------------------------------------|:----------------------------------------------------------|
| FIPS 203                  | ML-KEM, key encapsulation                         | https://csrc.nist.gov/pubs/fips/203/final                 |
| FIPS 204                  | ML-DSA, signatures                                | https://csrc.nist.gov/pubs/fips/204/final                 |
| FIPS 205                  | SLH-DSA, hash-based signatures                    | https://csrc.nist.gov/pubs/fips/205/final                 |
| NIST IR 8547 (draft)      | Transition away from RSA and elliptic curves      | https://csrc.nist.gov/pubs/ir/8547/ipd                    |
| NIST PQC project          | Overview of the standardization                   | https://csrc.nist.gov/projects/post-quantum-cryptography  |

IETF RFCs for the protocols used in the labs:

| Document                  | Subject                                           | Link                                                      |
|:--------------------------|:--------------------------------------------------|:----------------------------------------------------------|
| RFC 8446                  | TLS 1.3                                           | https://www.rfc-editor.org/rfc/rfc8446                    |
| RFC 8555                  | ACME                                              | https://www.rfc-editor.org/rfc/rfc8555                    |
| RFC 5652                  | CMS, the format behind S/MIME                     | https://www.rfc-editor.org/rfc/rfc5652                    |
| RFC 8551                  | S/MIME 4.0                                        | https://www.rfc-editor.org/rfc/rfc8551                    |
| RFC 9629                  | KEMs in CMS (not yet in OpenSSL 3.5 cms)          | https://www.rfc-editor.org/rfc/rfc9629                    |

Check the NIST and IETF pages for the current state: drafts and dates change.

