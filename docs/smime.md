# S/MIME

S/MIME is the most complex case: mail is stored for years, nearly all deployed certificates are RSA,
and the whole chain (clients, CAs, gateways, archives) has to move together. This page collects
what matters and what to check. The [smime](../smime) lab shows what **OpenSSL 3.5** can do today;
the results are below.

## What S/MIME uses

- Messages are CMS structures (**RFC 5652**), profiled for mail by S/MIME 4.0 (**RFC 8551**).
- Two functions, with different quantum exposure:
  - Encryption: a random content key is wrapped for each recipient with the recipient's public
    key (RSA today). Anyone who stores the message can attack the wrapped key later.
  - Signatures: made with the sender's private key and checked with the certificate. A forged
    signature is only useful if it can be made while the certificate is trusted.

## Where post-quantum matters first

- Encryption first. Mail is stored for years in mailboxes, archives and backups, so recorded
  messages are exposed to harvest now, decrypt later. This is the same argument as for TLS key exchange.
- Signatures second. Long-lived signed documents and the certificate hierarchy (CA keys) are the
  exceptions that need early planning.

## Standards

The IETF LAMPS working group defines the building blocks:

- Key encapsulation (KEMs) in CMS: **RFC 9629** defines how a KEM such as **ML-KEM** wraps the content key.
- ML-KEM, **ML-DSA** and **SLH-DSA** in X.509 certificates and in CMS: published or in progress
  as LAMPS documents. Check the current status and RFC numbers before you rely on them.
- Composite and hybrid certificates (a classic and a post-quantum key combined) are being
  specified so that mixed environments can be bridged.

## What makes it difficult

- Customers still use RSA certificates from commercial CAs, and CAs do not yet issue
  post-quantum S/MIME certificates in volume.
- Both sides have to support the algorithm. A message encrypted to a recipient needs the
  recipient's certificate to carry a key the sender's client understands. Mail clients, mobile
  clients, gateways, DLP and archives all parse CMS.
- Certificate and key sizes of **ML-DSA** and **ML-KEM** are larger than RSA-2048 or P-256, which affects
  certificate directories, LDAP, and message size.
- Policy and compliance (S/MIME baseline requirements of the CA/Browser Forum, internal PKI) move slowly.

## What to do now

1. Inventory: which users, groups and gateways have S/MIME certificates, which CA, which key type
   and validity.
2. Treat encryption as the priority. Ask vendors (mail client, gateway, archive) for their
   post-quantum CMS support and dates.
3. Plan the PKI: a private CA can issue post-quantum or composite certificates for tests today.
4. Test in a lab before production, for example with the [smime](../smime) lab.

## What the lab shows (OpenSSL 3.5.10)

The measured result of `openssl cms` with a private RSA CA and a private ML-DSA-65 CA:

| Step | Function                | Result                                                   |
|:-----|:------------------------|:---------------------------------------------------------|
| 1    | Encrypt, RSA            | Works (key transport, `ktri`)                            |
| 1    | Encrypt, ML-KEM         | Not possible: `operation not supported for this keytype` |
| 2    | Sign and verify, RSA    | Works                                                    |
| 2    | Sign and verify, ML-DSA | Works, but the digest has to be named: `-md sha512`      |

- S/MIME differs from TLS: step 1 (encryption) also needs new keys and certificates, because the
  wrapped content key goes to an **ML-KEM** key. There is no "software update only" shortcut here.
- The encryption result matters most. Encryption is the urgent part, and `openssl cms` in 3.5 has
  no KEM recipient type (**RFC 9629**), so it cannot encrypt to an ML-KEM certificate. A post-quantum
  key exchange for S/MIME is not testable with this tool yet; check newer OpenSSL versions.
- ML-KEM and **ML-DSA** are separate keys: ML-KEM only encrypts and ML-DSA only signs, so a
  post-quantum user needs two certificates where one RSA certificate did both. The lab issues both.
- Size: the ML-DSA signed message was 13156 bytes against 3089 for RSA, and the certificates
  were 5616 (ML-DSA) and 4848 (ML-KEM) bytes against 1140 for RSA; the CAs 5526 against 1047.
- A receiver needs the new CA in its trust store: an ML-DSA signature fails against the RSA CA.
- These are results of one tool and version, not of mail clients; clients are untested.

## Open items for this repository

- Encryption to **ML-KEM**, as soon as a tool supports it.
- Interoperability notes for mail clients.
