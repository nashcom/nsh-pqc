# ACME

A post-quantum certificate from a test certificate authority, all the way to a web server:

1. lego (ACME client) asks Pebble (a test ACME server) for an ML-DSA-65 certificate.
2. The whole chain (leaf, intermediate, root) is shown and verified.
3. nginx serves the certificate under its real name, `pqc.example.com`.
4. Clients check it against the root of the test CA, with a modern and with an old client.

lego is taken from the Nash!Com image (`/lego`, version 5.9.0 when this was written). Everything
runs on the `pqc-lab` network.

## Purpose

Step 2 only works at scale if certificates are issued and renewed automatically. This area shows
ACME producing a post-quantum chain from a test CA, served by nginx, and what an old client sees.
It is preparation and testing, not a call to switch production: a new key means a new certificate,
and a new CA has to be trusted by every client. Step 1 comes first.

## Quick start

```
./run.sh
```

`run.sh` explains each step in a header; `./run.sh down` stops the containers. The steps by hand:

| Script         | What it does                                                      |
|----------------|-------------------------------------------------------------------|
| lego_pebble.sh | Starts Pebble and requests the certificate with lego              |
| show_chain.sh  | Prints leaf, intermediate and root and verifies the chain         |
| nginx_lego.sh  | Starts nginx with the certificate and key from `lego-data/`       |
| test_nginx.sh  | Tests nginx with a modern client, curl and an old client          |

The account, the certificate and the keys are written to `lego-data/` (not in git).

## What to know

- ACME uses real FQDNs, never localhost. `example.com` is reserved for documentation, so it is
  safe to use. `LEGO_DOMAINS` can be changed in `.env`, but the name is also in two other
  places that do not read it: the network alias `pqc.example.com` of the nginx service in
  `compose.yml`, and `server_name` plus the two certificate file names in `nginx.conf`. Change all
  three together.
- Pebble runs with `PEBBLE_VA_ALWAYS_VALID=1`: it accepts every challenge without connecting
  anywhere, so the name does not have to resolve and the HTTP-01 listener of lego is not tested.
- lego skips verification of Pebble's own TLS certificate (`LEGO_TLS_SKIP_VERIFY`); Pebble
  uses a test certificate. Pebble's root for trusting issued certificates is at
  `https://localhost:15000/roots/0` when the ports are published; the test scripts fetch it
  inside the network. It is new each time Pebble starts.
- Whether the issued certificate really uses ML-DSA depends on Pebble: `show_chain.sh` shows it.

## The chain

`show_chain.sh` prints the leaf, the intermediate and the root with their public key and
signature algorithms, and verifies the leaf against the root. lego writes the leaf and the
intermediate to `lego-data/certificates/<domain>.crt`; the root comes from Pebble's management
interface. A chain is only post-quantum if every certificate in it is: check the intermediate and
the root too, not only the leaf.

## nginx with the issued certificate

`nginx_lego.sh` starts `nginx-acme-pqc` with the certificate and the key from lego. On the lab
network it has the alias `pqc.example.com`, so a client verifies the real name in the
certificate and not a `localhost` stand-in. `test_nginx.sh` then runs three tests inside the
network, trusting only the root of Pebble:

| Test | Client                                 | Expected result                                  |
|------|----------------------------------------|--------------------------------------------------|
| 1    | openssl s_client, hybrid and ML-DSA    | Verification OK, group `X25519MLKEM768`          |
| 2    | curl                                   | The page with protocol, cipher and group         |
| 3    | openssl s_client, ECDSA only           | Handshake fails: the server has no classic certificate |

Test 3 is the point of [step 2](../docs/two-steps.md): a server with only a post-quantum
certificate cannot serve old clients. The `https` area shows the way out: two certificates.

## Results

Every test prints `[ PASSED ]` or `[ FAILED ]`, and `./run.sh` ends with a summary and exits with 1 if
anything FAILED. A test that is meant to fail is PASSED when it is refused. The helpers are in
[testlib.sh](../testlib.sh).

## Options

Set in `.env` (see `.env.example`); every setting has a default:

| Setting       | Default                                | Meaning                                |
|---------------|----------------------------------------|----------------------------------------|
| LEGO_IMAGE    | ghcr.io/nashcom/domino-nrpc-proxy      | Image that provides lego (/lego)       |
| NGINX_IMAGE   | ghcr.io/nashcom/domino-nrpc-proxy      | Image for nginx                        |
| LEGO_EMAIL    | pqc@example.com                        | ACME account e-mail address            |
| LEGO_DOMAINS  | pqc.example.com                        | Name(s) in the certificate, a real FQDN |
| LEGO_KEY_TYPE | MLDSA65                                | Key type lego requests                 |
| COMPOSE_FILE  | compose.yml                            | Add compose.ports.yml to publish ports |
| BIND_ADDRESS  | 127.0.0.1                              | Address of published ports             |

Containers and ports:

| Container       | Role        | Published with compose.ports.yml       |
|-----------------|-------------|----------------------------------------|
| pebble-pqc      | ACME server | 14000 (ACME directory), 15000 (management) |
| lego-pqc        | ACME client | none (started by `lego_pebble.sh`)     |
| nginx-acme-pqc  | Web server  | none (alias `pqc.example.com`, port 8443) |
