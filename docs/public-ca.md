# Public CAs and post-quantum certificates

No publicly trusted certificate authority issues post-quantum certificates today (December 2026).
This page explains why, what is planned instead, and what an administrator can do while the public path is built.
Checked 2026-12-05; every date below moves, so check again before you rely on it.

## Three gates, all closed

- **Baselines.** The CA/Browser Forum Baseline Requirements do not allow post-quantum
  algorithms in publicly trusted TLS certificates. A proposal to add pure **ML-DSA**
  chains (ballot SC-106) was closed without a merge in October 2026.

- **Browsers.** Chrome has stated it has "no immediate plan" to accept post-quantum
  X.509 certificates in its root store. A certificate that no client validates is
  not worth issuing, so the CAs wait for the browsers.

- **Size.** An ML-DSA-44 signature is **2420 bytes**, an ECDSA P-256 signature is **64**.
  In a TLS handshake with certificate and chain, this adds kilobytes to every new
  connection. At web scale this is the reason the public web PKI prefers a
  different certificate form (below).

## The public path is Merkle Tree Certificates, not ML-DSA X.509

**Merkle Tree** Certificates (MTC, draft-ietf-plants-merkle-tree-certs) put each certificate in a public log.
A browser that has the log's landmark verifies a short inclusion proof instead of carrying a large signature in every handshake.
**Let's Encrypt**, **Google Trust Services** and **Cloudflare** all plan MTCs with **ML-DSA**.

This matters for **OpenSSL** users: MTC is not in OpenSSL.
OpenSSL has announced it will implement the specification, without a timeline;
the work sits in a feature branch (openssl/openssl pull request 33014,
with proof-of-concept patches for nginx, Apache httpd and HAProxy),
and the prerequisite (porting SSL_CREDENTIAL from BoringSSL, issue 32231) is open with no milestone.
**NGINX**, **Curl** and `openssl s_client` cannot validate an MTC certificate today, and the ACME client **LEGO** cannot request one either.

| Who           | What                                                       | When            | State                            |
|:--------------|:-----------------------------------------------------------|:----------------|:---------------------------------|
| Let's Encrypt | MTCs with ML-DSA, general availability target              | early Feb 2027  | announced 2026-12-03             |
| GTS           | MTC test endpoint for ACME client maintainers              | Jan 2027        | announced 2026-12-03             |
| GTS           | ML-DSA ACME account keys (certificates stay classic)       | prod: week of 2026-12-07 | tested 2026-12-05, LEGO 5.9: not working yet |
| Cloudflare    | First production MTCs                                      | Q1 2027         | announced                        |
| OpenSSL       | MTC support                                                | no timeline     | feature branch (PR 33014)        |
| Chrome        | Quantum-resistant root program for MTCs                    | ~Q3 2027        | draft policy                     |

"Tested" means the author tried it and it failed. An announcement is not a result; such a row flips to verified on the day it works.

## What to do

1. Public certificates: change nothing. Keep classic keys, certificates and ACME
   automation. When MTC arrives you need three pieces at once: a CA that issues
   MTCs, OpenSSL with MTC support, and an ACME client that can request them.
   That is why "ask your CA" still has no answer for production.
2. Test the flow now with a test CA: the [acme](../acme) area requests an
   **ML-DSA-65** certificate from **Pebble** with LEGO, shows the whole chain and serves it with NGINX.
   The mechanics do not change when the CA changes.
3. Internal TLS: a private CA can issue **ML-DSA** certificates today, and where you control both ends that is step 2 you can start
   (see [two-steps.md](two-steps.md)). OpenSSL 3.5 handles the certificates; what is
   missing is public trust, which internal TLS does not need.
4. ACME account keys: LEGO 5.7 and later can register accounts with ML-DSA keys(**RFC 9964**).
   GTS announced support (see the table); test again when production goes live.
   This protects your ACME account, not your certificates.

## What to check again

- GTS updates page: **ML-DSA** account keys in production, MTC test endpoint (Jan 2027).
- Let's Encrypt blog: MTC general availability (target early Feb 2027).
- OpenSSL: pull request 33014 merged, and nginx picking up multi-credential support.
- CA/Browser Forum: the baseline requirements and any new ballot for post-quantum algorithms.

S/MIME is ahead of TLS here: ML-DSA has been allowed in S/MIME certificates since
August 2025, and the [smime](../smime) area tests what OpenSSL can do with it.
