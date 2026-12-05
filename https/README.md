# HTTPS

TLS 1.3 with post-quantum algorithms, in containers on the `pqc-lab` network:

- Key exchange: hybrid `X25519MLKEM768`
- Certificate: ML-DSA-65, with an ECDSA P-384 certificate as fallback for clients without ML-DSA

Two servers use the same certificates: nginx and `openssl s_server`.

## Purpose

Shows both steps on the protocol most administrators run first. Step 1: the hybrid key exchange
protects traffic against recording today; you check which group is really negotiated. Step 2: an
ML-DSA certificate, and why a server still needs a classical certificate for the clients that
cannot verify it. The servers are tested with `openssl s_client`, `curl` and `testssl.sh`.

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

- `create_key_cert.sh` generates the keys and certificates in `tls/` (not in git). It needs
  OpenSSL 3.5 or later on the host; run it in a container of your OpenSSL image if you have none.
- `openssl_client.sh` runs in a container, connects to nginx (or `openssl` for the s_server
  container) and prints the answer: protocol, cipher and key exchange group.
- No host ports are published. Everything runs on the `pqc-lab` network.

## Containers

| Container    | Service  | What it does                                               |
|--------------|----------|------------------------------------------------------------|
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
|--------------------|----------------------------------------------------------------|
| create_key_cert.sh | Creates the ML-DSA-65 and ECDSA P-384 keys and certificates    |
| openssl_client.sh  | `openssl s_client` with `X25519MLKEM768` and `mldsa65`         |
| test_curl.sh       | curl with the ML-DSA certificate as trusted root               |
| test_ssl.sh        | testssl.sh against the server, extra options are passed on     |
| show_servers.sh    | Shows how s_server is started and the nginx TLS settings       |
| client.sh          | Runs any command in the client container (see the examples)    |

## Examples

[EXAMPLES.md](EXAMPLES.md) has commands to run against the lab with `openssl s_client`, `curl`
and `testssl.sh`: what was negotiated, a client without ML-KEM, the groups the server accepts,
the ML-DSA certificate and the ECDSA fallback, and how to see the hybrid in the nginx log.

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
|---------------------|---------------------------|------------------------------------------|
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
  offers `mldsa65` gets the ML-DSA certificate, others get ECDSA. `openssl_client.sh` forces
  `mldsa65`, so it does not exercise the fallback.
- `openssl s_server` uses `-cert` for ML-DSA and `-dcert` for the ECDSA certificate.

## Limits and open points

- Verified: `s_server` accepts `-dcert` together with an ML-DSA primary certificate, and both
  servers negotiate `X25519MLKEM768` with an ML-DSA-65 certificate. testssl.sh (`test_ssl.sh`) is a tool
  for you to run and read: its output is not checked by `run.sh`, and testssl 3.2 may not name the
  post-quantum groups and certificates. Check `docker logs openssl-pqc` if a server does not start.
- The ECDSA fallback is configured but there is no script that tests it yet.
- `test_ssl.sh` in container mode connects to a container name; the certificate names
  `localhost`, so testssl may report a name mismatch.
- The keys are demo keys, valid 365 days, with no passphrase. Never use them elsewhere.
