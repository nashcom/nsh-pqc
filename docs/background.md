# Background

Why post-quantum cryptography, what replaces RSA and elliptic curves, and where to start.

## Why

- Shor's algorithm on a large enough quantum computer breaks RSA and elliptic curve cryptography.
  Estimates of the machine size needed for RSA-2048 keep falling, but such a machine does not exist yet.
- Harvest now, decrypt later: traffic recorded today can be read once that machine exists.
  This matters for key exchange first, because it protects data that has a long lifetime.
- Signatures matter later: they only need to be safe when they are checked.

## What replaces it

Standardized by NIST in August 2024 (FIPS 203, 204 and 205):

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
2035 (NIST IR 8547, draft at the time of writing). Check the current text before you rely on a date.
