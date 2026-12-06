# ACME

Automatic certificates from a certificate authority, with post-quantum keys: from the request to a
web server that uses the result.

## How it works

ACME (**RFC 8555**) is the protocol that issues and renews certificates without a person in the loop.
Let's Encrypt made it common; other CAs and products speak it as well. A client such as certbot or
**LEGO** does this for each certificate:

1. **Account.** The client creates a key pair and registers it with the CA as its account. All
   later messages to the CA are signed with this account key.
2. **Order.** The client asks for a certificate for one or more names.
3. **Challenge.** The CA gives the client something to prove it controls the name: a file on the
   web server (`HTTP-01`), a DNS record (`DNS-01`) or a TLS handshake (`TLS-ALPN-01`).
4. **Request.** The client generates a new key for the certificate and sends a certificate
   signing request (CSR) signed with it.
5. **Certificate.** The CA signs the certificate, with its own key, and the client installs it. A
   few weeks or months later the client does the same again: renewal is the same flow.

## Where the quantum threat is, and what changes

ACME itself carries no secrets that need post-quantum protection: it is a way of getting
certificates. What changes is in the keys and in the CA:

- **The certificate key** is chosen by the client when it makes the CSR. A post-quantum key, such
  as **ML-DSA**, is a parameter of the request (`LEGO_KEY_TYPE`), not a new protocol.
- **The CA** has to sign with a post-quantum key as well, and the whole chain has to be
  post-quantum: a post-quantum leaf under a classical intermediate or root is only as strong as the
  classical link. Which keys a CA accepts and signs with is the CA's decision.
- **The account key and the signed messages** are, in the protocol as defined, classical (RSA or
  ECDSA). That is separate from the certificate key, and not what step 2 is about, but it is a
  place to look.
- **Automation is what makes step 2 possible at scale.** New keys mean new certificates
  everywhere, and certificate lifetimes keep getting shorter. The more often certificates renew, the
  less a change of key type is a project of its own.

## What to check in your own environment

1. Does your CA offer post-quantum keys, and for which certificate types?
2. Can your ACME client ask for them (for LEGO: `LEGO_KEY_TYPE`)?
3. Is the whole chain post-quantum, not only the leaf?
4. Which systems get certificates by ACME, and which do not? The second group will need a plan.

## The lab

LEGO asks **Pebble**, a small test CA with a post-quantum chain, for an ML-DSA-65 certificate. The
chain is shown and verified, and nginx serves the certificate under its real name. A modern and an
old client then check it.

| It shows                                                | It does not show                                       |
|:--------------------------------------------------------|:-------------------------------------------------------|
| An ML-DSA-65 certificate issued through ACME            | A public CA: none issues post-quantum certificates     |
| The whole chain, leaf, intermediate and root, in ML-DSA | Real validation: Pebble accepts every challenge        |
| nginx serving it under its real name                    | The algorithm of the ACME account key and its messages |
| A modern and an old client checking it                  | Production advice: step 1 comes first                  |

This is preparation and testing, not a call to switch production: a new key means a new
certificate, and a new CA has to be trusted by every client. The public path (Merkle Tree
Certificates) is not in **OpenSSL** yet, see [../docs/public-ca.md](../docs/public-ca.md). A test CA is
the only way to try this flow today. The account key is in `lego-data/accounts` if you want to
look at it.

LEGO is taken from the Nash!Com image (`/lego`, version 5.9.0 when this was written).
Everything runs on the `pqc-lab` network.

## Quick start

```
./run.sh
```

`run.sh` explains each step in a header; `./run.sh down` stops the containers. The steps by hand:

| Script         | What it does                                                      |
|:---------------|:------------------------------------------------------------------|
| lego_pebble.sh | Starts Pebble and requests the certificate with LEGO              |
| show_chain.sh  | Prints leaf, intermediate and root and verifies the chain         |
| nginx_lego.sh  | Starts nginx with the certificate and key from `lego-data/`       |
| test_nginx.sh  | Tests nginx with a modern client, curl and an old client          |

The account, the certificate and the keys are written to `lego-data/` (not in git).

LEGO runs with your user and group id, so the files in `lego-data/` belong to you, and `lego-data/` must
be writable for you. If it belongs to someone else (a failed run as root, say), `lego_pebble.sh` says so
and shows the `chown` that fixes it. After a successful run the certificate, its key and
`lego-data/certificates` are made readable for everybody, because nginx in its container runs as another
user and has to read the key. The account key stays private. These are throwaway test keys.

## What to know

- ACME uses real FQDNs, never localhost. `example.com` is reserved for documentation, so it is
  safe to use. `LEGO_DOMAINS` can be changed in `.env`, but the name is also in two other
  places that do not read it: the network alias `pqc.example.com` of the nginx service in
  `compose.yml`, and `server_name` plus the two certificate file names in `nginx.conf`. Change all
  three together.
- Pebble runs with `PEBBLE_VA_ALWAYS_VALID=1`: it accepts every challenge without connecting
  anywhere, so the name does not have to resolve and the HTTP-01 listener of LEGO is not tested.
- LEGO skips verification of Pebble's own TLS certificate (`LEGO_TLS_SKIP_VERIFY`); Pebble
  uses a test certificate. Pebble's root for trusting issued certificates is at
  `https://localhost:15000/roots/0` when the ports are published; the test scripts fetch it
  inside the network. It is new each time Pebble starts.
- Whether the issued certificate really uses **ML-DSA** depends on Pebble: `show_chain.sh` shows it.

## The chain

`show_chain.sh` prints the leaf, the intermediate and the root with their public key and
signature algorithms, and verifies the leaf against the root. LEGO writes the leaf and the
intermediate to `lego-data/certificates/<domain>.crt`; the root comes from Pebble's management
interface. A chain is only post-quantum if every certificate in it is: check the intermediate and
the root too, not only the leaf.

## NGINX with the issued certificate

`nginx_lego.sh` starts `nginx-acme-pqc` with the certificate and the key from LEGO. On the lab
network it has the alias `pqc.example.com`, so a client verifies the real name in the
certificate and not a `localhost` stand-in. `test_nginx.sh` then runs three tests inside the
network, trusting only the root of Pebble:

| Test | Client                                 | Expected result                                        |
|:-----|:---------------------------------------|:-------------------------------------------------------|
| 1    | openssl s_client, hybrid and ML-DSA    | Verification OK, group `X25519MLKEM768`                |
| 2    | curl                                   | The page with protocol, cipher and group               |
| 3    | openssl s_client, ECDSA only           | Handshake fails: the server has no classic certificate |

Test 3 is the point of [step 2](../docs/two-steps.md): a server with only a post-quantum
certificate cannot serve old clients. The `https` area shows the way out: two certificates.

## Results

Every test prints `[ PASSED ]` or `[ FAILED ]`, and `./run.sh` ends with a summary and exits with 1 if
anything FAILED. A test that is meant to fail is PASSED when it is refused. The helpers are in
[testlib.sh](../testlib.sh).

## Options

Set in `.env` (see `.env.example`); every setting has a default:

| Setting       | Default                                | Meaning                                 |
|:--------------|:---------------------------------------|:----------------------------------------|
| LEGO_IMAGE    | ghcr.io/nashcom/domino-nrpc-proxy      | Image that provides LEGO (/lego)        |
| NGINX_IMAGE   | ghcr.io/nashcom/domino-nrpc-proxy      | Image for nginx                         |
| LEGO_EMAIL    | pqc@example.com                        | ACME account e-mail address             |
| LEGO_DOMAINS  | pqc.example.com                        | Name(s) in the certificate, a real FQDN |
| LEGO_KEY_TYPE | MLDSA65                                | Key type LEGO requests                  |
| COMPOSE_FILE  | compose.yml                            | Add compose.ports.yml to publish ports  |
| BIND_ADDRESS  | 127.0.0.1                              | Address of published ports              |

Containers and ports:

| Container       | Role        | Published with compose.ports.yml           |
|:----------------|:------------|:-------------------------------------------|
| pebble-pqc      | ACME server | 14000 (ACME directory), 15000 (management) |
| lego-pqc        | ACME client | none (started by `lego_pebble.sh`)         |
| nginx-acme-pqc  | Web server  | none (alias `pqc.example.com`, port 8443)  |
