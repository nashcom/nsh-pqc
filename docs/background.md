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

Which OpenSSL version? The post-quantum support (**ML-KEM**, **ML-DSA**, **SLH-DSA** and the hybrid
default groups) arrived with 3.5.0. The later 3.5.x releases are patch releases: their notes list no
fix specific to these algorithms, so any current 3.5.x is fine, and the patch level mostly matters for
security fixes. If a server sets its TLS groups with the `DEFAULT` keyword, use 3.5.6 or later (CVE-2026-2673).
The labs ran on 3.5.10 (see the [release notes](https://openssl-library.org/news/openssl-3.5-notes)).

## Other software

Not everything you run is **OpenSSL** or **OpenSSH**. The programming languages, runtimes and
browsers that talk to your servers matter as well: a client that does not offer the hybrid group
is simply negotiated down to a classic one. Support comes in levels, and one does not imply the
next: the hybrid TLS key exchange (Step 1), ML-DSA in the crypto library, and ML-DSA certificates
for authentication in TLS (Step 2).

The table is based on upstream documentation, checked on 2026-12-06. It was not tested in the
labs: check your version and configuration.

| Software      | Step 1: TLS key exchange                             | Step 2: signatures and authentication                          |
|:--------------|:-----------------------------------------------------|:---------------------------------------------------------------|
| **Go**        | `X25519MLKEM768` by default since Go 1.24            | ML-DSA in `crypto/mldsa`, `x509` and `tls` since Go 1.27       |
| **Java**      | Hybrid TLS 1.3 groups in JDK 27 (JEP 527)            | ML-DSA API since JDK 24 (JEP 497); TLS use not confirmed       |
| **Chrome**    | `X25519MLKEM768` since Chrome 131                    | Public Web PKI transition pending                              |
| **Safari**    | Default on Apple OS 26 platforms (Safari 26)         | Public Web PKI transition pending                              |
| **Rustls**    | `X25519MLKEM768` first with the `aws-lc-rs` provider | -                                                              |
| **BoringSSL** | `X25519MLKEM768` supported                           | ML-DSA primitives (`mldsa.h`); TLS use not confirmed           |
| **wolfSSL**   | Hybrid ML-KEM groups since wolfSSL 5.8.0             | ML-DSA server certificates, build option `--enable-mldsa`      |

How to check such a client: let it connect to a server that shows the negotiated group, such as the
`nginx` of the [https](../https) lab, and look for `X25519MLKEM768`.

- **Go:** rebuild the program with Go 1.24 or later for the hybrid key exchange (Go 1.27 or later for
  ML-DSA in TLS). `go version <binary>` shows what an existing binary was built with.
- **Java:** `-Djdk.tls.namedGroups` lists the groups a program may use.
- **curl with wolfSSL:** needs a curl built with wolfSSL as its TLS backend (`curl -V` shows it);
  `curl --curves X25519MLKEM768 https://example.com` then forces the hybrid group.
- **Browsers:** update the browser and the operating system; there is nothing to configure.

Go: `GODEBUG=tlsmlkem=0` turns the hybrid groups off in the default list only. Since Go 1.27 a
program that names them in `tls.Config.CurvePreferences` still gets them. A statically linked program
has to be rebuilt: updating the system library does not change it.

Sources: [Go 1.24](https://go.dev/doc/go1.24) and [Go 1.27](https://go.dev/doc/go1.27) release notes,
[JEP 527](https://openjdk.org/jeps/527), [JEP 497](https://openjdk.org/jeps/497),
[Chrome and ML-KEM](https://security.googleblog.com/2024/09/a-new-path-for-kyber-on-web.html),
[Cloudflare PQC support](https://developers.cloudflare.com/ssl/post-quantum-cryptography/pqc-support/),
[Rustls defaults](https://rustls.dev/docs/rustls/manual/_05_defaults/index.html),
[BoringSSL mldsa.h](https://boringssl.googlesource.com/boringssl/+/refs/heads/main/include/openssl/mldsa.h),
[wolfSSL 5.8.0](https://www.wolfssl.com/?p=45711), [wolfSSL PQC in curl](https://www.wolfssl.com/pqc-in-curl/).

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
| RFC 10024                 | Hybrid key exchange for TLS 1.3 (X25519MLKEM768)  | https://www.rfc-editor.org/rfc/rfc10024   |
| RFC 8555                  | ACME                                              | https://www.rfc-editor.org/rfc/rfc8555                    |
| RFC 5652                  | CMS, the format behind S/MIME                     | https://www.rfc-editor.org/rfc/rfc5652                    |
| RFC 8551                  | S/MIME 4.0                                        | https://www.rfc-editor.org/rfc/rfc8551                    |
| RFC 9629                  | KEMs in CMS (not yet in OpenSSL 3.5 cms)          | https://www.rfc-editor.org/rfc/rfc9629                    |

Check the NIST and IETF pages for the current state: drafts and dates change.

