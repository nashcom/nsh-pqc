# SMTP with STARTTLS

Postfix offering a post-quantum key exchange for STARTTLS, on the `pqc-lab` network.

## Purpose: why the key exchange and not the certificate

SMTP between servers uses opportunistic TLS: STARTTLS is offered, and the certificate is almost
never validated. Opportunistic TLS protects against passive interception (recording); an active attacker can still downgrade or impersonate. So the key type of the certificate hardly matters here. The key exchange does:
it protects the mail in transit against recording today and decryption later, and it works without
any trust infrastructure. A hybrid group such as `X25519MLKEM768` gives that protection on the
first connection. (Where certificates are checked, with MTA-STS or DANE, the key type matters
again. That is not part of this area yet.)

## Quick start

```
./run.sh
```

`run.sh` goes through the steps below and explains each one in a header; `./run.sh down` stops
the containers. The same steps by hand:

```
docker compose up -d --build
./smtp_check.sh
./smtp_check.sh X25519
```

- `smtp_check.sh` runs `openssl s_client -starttls smtp` in a client container, offering one
  group, and prints the negotiated TLS parameters and the TLS lines from the Postfix log.
- With `X25519MLKEM768` the output should show that group; with `X25519` it shows the
  classic exchange. Postfix accepts both, so this is how a client without ML-KEM looks.
- No ports are published by default. The container is `postfix-pqc`, the client `smtp-client-pqc`.

## Results

Every test prints `[ PASSED ]` or `[ FAILED ]`, and `./run.sh` ends with a summary and exits with 1 if
anything FAILED. Here a test is passed when the group that was offered is the group negotiated; the
helpers are in [testlib.sh](../testlib.sh).

## Options

Set in `.env` (see `.env.example`):

| Setting        | Default                                | Meaning                               |
|----------------|----------------------------------------|---------------------------------------|
| ALPINE_TAG     | latest                                 | Alpine tag the image is built on      |
| SMTP_KEY_TYPE  | ecdsa                                  | Certificate key: ecdsa or mldsa65     |
| SMTP_GROUPS    | X25519MLKEM768 X25519 prime256v1 ...   | Groups Postfix offers, in order       |
| PQC_GROUP      | X25519MLKEM768                         | Group the test client offers          |
| COMPOSE_FILE   | compose.yml                            | Add compose.ports.yml to publish 25   |
| SMTP_PORT      | 2525                                   | Host port with compose.ports.yml      |

## How it works

- Postfix is configured with `tls_eecdh_auto_curves`, set from `SMTP_GROUPS`. The list must
  include `X25519MLKEM768`; with OpenSSL 3.5 the hybrid is a default group, but a pinned list
  replaces the defaults, so it has to be named.
- The server certificate is self-signed and created when the container starts.
- The server accepts mail for local addresses only and never relays; the Docker network is not
  trusted (`mynetworks = 127.0.0.0/8`).

## Limits and open points

- Verified: Postfix accepts `X25519MLKEM768` in `tls_eecdh_auto_curves` and negotiates it. If a
  Postfix version does not, `docker logs postfix-pqc` shows a warning at startup; the alternative
  is a `Groups` line in an OpenSSL config loaded with `tls_config_file`.
- What the Postfix log line shows for the group depends on the Postfix version. The negotiated
  group in the client output (`Negotiated TLS1.3 group`) is the reference.
- Outbound connections of Postfix (`smtp_tls_*`) are not configured; only the receiving side is shown.
- STARTTLS with Domino or other MTAs, MTA-STS and DANE are not covered yet.
