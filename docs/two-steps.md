# Two steps to post-quantum

Moving to post-quantum cryptography is not one change but two, and they are very different in
effort and urgency. Most of the confusion comes from mixing them up.

## Step 1: secure encryption with the right algorithms

Every encrypted connection starts with a key exchange: both sides agree on a fresh session key.
Classic exchanges (X25519, ECDH, RSA) can be recorded today and broken later by a quantum computer.
That is "harvest now, decrypt later", and it is why this step is urgent.

The fix is a new key exchange algorithm, usually a hybrid of a classic one and **ML-KEM**, so an
attacker has to break both:

| Protocol | Hybrid key exchange     |
|:---------|:------------------------|
| TLS      | `X25519MLKEM768`        |
| OpenSSH  | `mlkem768x25519-sha256` |

What makes this step easy:

- No new keys and no new certificates. The session key is new for every connection; your
  existing server certificates and SSH keys stay as they are.
- It is a software update: **OpenSSL 3.5** or later, **OpenSSH** 10 or later, and software built on them.
  Most current browsers already offer the TLS hybrid.
- It is negotiated. A client without ML-KEM and a server with it simply fall back to the classic
  exchange, so nothing breaks. The cost is that such a connection is not protected yet.

## Step 2: new keys for authentication

Certificates and host keys prove who you talk to, with a signature. The post-quantum signature
algorithms (**ML-DSA**, **SLH-DSA**) need new key pairs, which means new certificates, a new chain of CAs
and new trust. A forged signature only matters while it can be used, so this step is less urgent
than step 1, but it takes much longer because everything involved has to change. How hard that is
depends on the protocol and on who controls both ends:

| Protocol      | Effort | Why                                                        |
|:--------------|:-------|:-----------------------------------------------------------|
| OpenSSH       | low    | You control both ends; old keys stay next to the new ones  |
| TLS, internal | medium | You run the CA, but old clients cannot validate new certs  |
| TLS, public   | high   | The CA must issue it; clients need to trust the algorithm  |
| SMTP STARTTLS | low    | Certificates are rarely checked; step 1 is what counts     |
| S/MIME        | high   | Every user's certificate; sender and recipient must agree  |

In more detail:

- **OpenSSH:** generate new host keys and user keys, add them to `authorized_keys` and
  `known_hosts`. Old and new keys can coexist, so you can move host by host.
- **TLS:** the client has to trust the certificate. Inside a company that is your own CA; on the
  public internet it is the CA/browser ecosystem, so you depend on what the CA offers.
- **SMTP:** between servers the certificate is usually not validated (DANE and MTA-STS aside),
  so the key type hardly matters.
- **S/MIME:** the certificate sits in every user's mail client; most customers still use RSA.
  See [smime.md](smime.md).

### Multiple certificates for TLS

A post-quantum certificate does not work for a client that does not know the algorithm. So a
server that wants to serve both old and new clients needs multiple certificates, one per key
type, and picks one by what the client says it supports (the signature algorithms in the TLS
handshake). The [https](../https) area does exactly that: **ML-DSA** and ECDSA side by side.

### The whole chain counts

A certificate is only as post-quantum as the chain behind it. A leaf signed with **ML-DSA** under a
classic intermediate or root is still anchored in classic cryptography: the weakest link decides.
The [acme](../acme) area prints the whole chain (leaf, intermediate, root) for that reason.

## Where each area fits

| Directory                | What it shows                                               | Step |
|:-------------------------|:------------------------------------------------------------|:-----|
| [https](../https)        | TLS 1.3 with ML-KEM and ML-DSA: nginx, s_server, curl       | 1, 2 |
| [acme](../acme)          | ML-DSA certificates with LEGO from Pebble (test ACME)       | 2    |
| [smtp](../smtp)          | SMTP STARTTLS: Postfix with the hybrid ML-KEM key exchange  | 1    |
| [openssh](../openssh)    | OpenSSH 10.x: ML-KEM key exchange, ML-DSA host/user keys    | 1, 2 |
