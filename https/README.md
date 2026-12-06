# HTTPS

TLS 1.3 with post-quantum algorithms: a hybrid key exchange and **ML-DSA** certificates.

## How it works

HTTPS is TLS protecting web traffic. In TLS 1.3 the handshake has three parts:

1. **Offer.** The client lists the key exchange groups it supports (for example `X25519`,
   `X25519MLKEM768`) and sends a key share for the ones it expects the server to pick. It also
   lists the signature algorithms it can verify.
2. **Key exchange.** The server picks one group and answers with its own key share. Both sides
   now have the same secret. Everything after this is encrypted with a symmetric cipher such as
   AES-256-GCM, which is not a quantum problem at this key size.
3. **Authentication.** The server sends its certificate chain and signs the handshake with the
   key of its certificate. The client checks the chain against its trust store and the name,
   and checks the signature.

## Where the quantum threat is, and what changes

| Part                  | Classical today | Threat                                 | Post-quantum            |
|:----------------------|:----------------|:---------------------------------------|:------------------------|
| Key exchange (step 1) | X25519, ECDH    | Recorded traffic decrypted later       | Hybrid `X25519MLKEM768` |
| Signature (step 2)    | RSA, ECDSA      | Server impersonated (only while valid) | ML-DSA                  |

- **The hybrid** sends an X25519 key share and an ML-KEM-768 key share together and combines
  both secrets. It is safe if either one holds. It is negotiated: a client that does not offer
  it gets a classical group, so a software update is enough.
- **The size grows.** The hybrid adds an ML-KEM-768 key of 1184 bytes to the client key share (1088
  bytes to the answer of the server) on top of the 32 bytes of X25519, so the first message of
  the client is larger. An ML-DSA-65 signature is 3309 bytes and its public key 1952, so a
  certificate chain grows by roughly ten kilobytes.
- **Certificates need a second one.** The server may only use a signature algorithm the client
  offered. A client without **ML-DSA** cannot verify the new certificate, so a server keeps a classical
  certificate next to it and presents the one that fits.

## What to check in your own environment

1. Which TLS library terminates TLS, and is it **OpenSSL 3.5** or later (or a product built on it)?
2. Does your configuration list the groups (`ssl_ecdh_curve` in nginx, `Groups` in OpenSSL)? If
   it does, is the hybrid in the list?
3. Which of your clients really use it? Log the group: nginx has `$ssl_curve`, the lab's log
   format shows it as `curve=`.
4. Test from outside: `openssl s_client -groups X25519MLKEM768 -connect host:443`.

## The lab

Two servers, nginx and `openssl s_server`, offer the hybrid key exchange and an ML-DSA-65
certificate with an ECDSA P-384 fallback. They are checked with `openssl s_client`, curl and
testssl.sh, and the negotiated group is shown in the output and in the nginx log.

| It shows                                          | It does not show                                                    |
|:--------------------------------------------------|:--------------------------------------------------------------------|
| The hybrid group negotiated, with the real output | A public post-quantum certificate ([why not](../docs/public-ca.md)) |
| An ML-DSA certificate and a classical fallback    | The ECDSA fallback in a test: it is configured only                 |
| The same checks with three different tools        | Which browsers and clients support it                               |

## Quick start

```
./run.sh
```

`run.sh` goes through the steps below and explains each one in a header; `./run.sh down` stops
the containers. The same steps by hand:

```
./create_key_cert.sh
docker compose up -d
./openssl_client.sh
./openssl_client.sh openssl
```

- `create_key_cert.sh` generates the keys and certificates in `tls/` (not in git). It runs OpenSSL in a
  throwaway container of the Nash!Com image, so the only thing needed on the host is Docker.
  The certificates are valid for 365 days. Run the script again to make new keys and certificates, for
  example when they have expired; `setup.sh` only makes keys that do not exist yet.
- The files belong to you, not to root: the container runs with your user and group id, so `tls/` must be
  writable for you. If it belongs to someone else (it was made with `sudo`, say), the script says so and
  shows the `chown` that fixes it.
- The keys, certificates and `tls/` itself are made readable for everybody (`644`, `755`), whatever
  your umask is. OpenSSL would make a private key `0600`, and on Linux the nginx in its container, which
  runs as another user, could then not read it and would not start. These are throwaway localhost keys.
- `openssl_client.sh` runs in a container, connects to nginx (or `openssl` for the s_server
  container) and prints the answer: protocol, cipher and key exchange group.
- No host ports are published. Everything runs on the `pqc-lab` network.

## Containers

| Container    | Service  | What it does                                               |
|:-------------|:---------|:-----------------------------------------------------------|
| nginx-pqc    | nginx    | nginx with both certificates, answers with the TLS details |
| openssl-pqc  | openssl  | `openssl s_server -www` with both certificates             |
| client-pqc   | client   | Test tools (`openssl s_client`, curl), started by scripts  |
| testssl-pqc  | testssl  | testssl.sh, started by `test_ssl.sh`                       |

nginx and the client containers use the Nash!Com image (`ghcr.io/nashcom/domino-nrpc-proxy`,
OpenSSL 3.5.10, curl built with it). Any image with OpenSSL 3.5 or later works for `OPENSSL_IMAGE`.
Both servers listen on 8443 inside their container.

## Scripts

`openssl_client.sh` and `test_ssl.sh` take an optional target: `nginx` (default) or `openssl`.
`test_curl.sh` without a target tests both servers, each under its own header.

| Script             | What it does                                                   |
|:-------------------|:---------------------------------------------------------------|
| create_key_cert.sh | Creates the ML-DSA-65 and ECDSA P-384 keys and certificates    |
| openssl_client.sh  | `openssl s_client` with `X25519MLKEM768` and `mldsa65`         |
| test_curl.sh       | curl with the ML-DSA certificate as trusted root               |
| test_ssl.sh        | testssl.sh against the server, extra options are passed on     |
| show_servers.sh    | Shows how s_server is started and the nginx TLS settings       |
| client.sh          | Runs any command in the client container (see the examples)    |

## Examples

[EXAMPLES.md](EXAMPLES.md) has commands to run against the lab with `openssl s_client`, `curl`
and `testssl.sh`: what was negotiated, a client without **ML-KEM**, the groups the server accepts,
the **ML-DSA** certificate and the ECDSA fallback, and how to see the hybrid in the nginx log.

The certificates name `localhost`. In container mode the scripts connect to the container name
and verify the name `localhost`, so no certificate warnings appear.

## Run the tools on the host

By default the tools run in the `client` container, so the host needs only Docker. To use your
own `openssl` and `curl` instead:

1. Publish the ports: set `COMPOSE_FILE=compose.yml:compose.ports.yml` in `.env`
   (separator `;` on Windows) and run `docker compose up -d` again.
2. Set `RUN_MODE=host` in `.env`.

The scripts then connect to `localhost:8443` (nginx) and `localhost:8444` (s_server) and stop
with a message if the local OpenSSL is older than 3.5 or the ports are not published.

## Results

Every test prints `[ PASSED ]` or `[ FAILED ]`, and `./run.sh` ends with a summary and exits with 1 if
anything FAILED. A test that is meant to fail is PASSED when it is refused. The helpers are in
[testlib.sh](../testlib.sh).

## Options

Set in `.env` (copy `.env.example`); every setting has a default:

| Setting             | Default                   | Meaning                                  |
|:--------------------|:--------------------------|:-----------------------------------------|
| RUN_MODE            | container                 | Where the scripts run their tools        |
| NGINX_IMAGE         | Nash!Com proxy image      | Image for nginx                          |
| OPENSSL_IMAGE       | Nash!Com proxy image      | Image for s_server and the client        |
| TESTSSL_IMAGE       | drwetter/testssl.sh:3.2   | Image for testssl                        |
| PQC_GROUP           | X25519MLKEM768            | Key exchange group (client and s_server) |
| PQC_SIGALG          | mldsa65                   | Signature algorithm the client requests  |
| COMPOSE_FILE        | compose.yml               | Add compose.ports.yml to publish ports   |
| BIND_ADDRESS        | 127.0.0.1                 | Address of published ports               |
| HTTPS_PORT          | 8443                      | Published port of nginx                  |
| OPENSSL_SERVER_PORT | 8444                      | Published port of s_server               |

## How it works

- nginx offers `X25519MLKEM768` first in `ssl_ecdh_curve`, then classic groups. The log format
  and the response show `$ssl_protocol`, `$ssl_cipher` and `$ssl_curve`.
- Both certificates are configured. The server picks by what the client offers: a client that
  offers `mldsa65` gets the **ML-DSA** certificate, others get ECDSA. `openssl_client.sh` forces
  `mldsa65`, so it does not exercise the fallback.
- `openssl s_server` uses `-cert` for ML-DSA and `-dcert` for the ECDSA certificate.

## Limits and open points

- Verified: `s_server` accepts `-dcert` together with an **ML-DSA** primary certificate, and both
  servers negotiate `X25519MLKEM768` with an ML-DSA-65 certificate. testssl.sh (`test_ssl.sh`) is a tool
  for you to run and read: its output is not checked by `run.sh`, and testssl 3.2 may not name the
  post-quantum groups and certificates. Check `docker logs openssl-pqc` if a server does not start.
- The ECDSA fallback is configured but there is no script that tests it yet.
- `test_ssl.sh` in container mode connects to a container name; the certificate names
  `localhost`, so testssl may report a name mismatch.
- The keys are demo keys, valid 365 days, with no passphrase. Never use them elsewhere.
