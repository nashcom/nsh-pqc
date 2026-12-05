# SMTP with STARTTLS

A post-quantum key exchange for SMTP with STARTTLS.

## How it works

SMTP between mail servers starts as plain text on port 25:

1. The sending server connects and the receiving server lists what it supports, including
   `STARTTLS`.
2. The sender issues `STARTTLS` and both sides run a normal TLS handshake: the same key exchange
   groups and the same certificates as in HTTPS.
3. The mail is sent through the encrypted connection.

This is **opportunistic**: if the receiver does not offer STARTTLS, or the handshake fails, mail
usually goes in plain text anyway, and the sender almost never checks the certificate. That
protects against someone who only records traffic (passive), but not against someone who removes
the `STARTTLS` offer or impersonates the server (active). MTA-STS and DANE exist to close that
gap: they tell senders to require TLS and to verify the certificate.

## Where the quantum threat is, and what changes

| Part                  | Classical today | Threat                            | Post-quantum                |
|:----------------------|:----------------|:----------------------------------|:----------------------------|
| Key exchange (step 1) | X25519, ECDH    | Recorded mail decrypted later     | Hybrid `X25519MLKEM768`     |
| Certificate (step 2)  | RSA, ECDSA      | Only where checked: MTA-STS, DANE | ML-DSA, when a CA offers it |

- **The key exchange is what counts here.** Mail is stored for years, and the connection between
  servers is often the only encrypted leg. A hybrid group gives protection against recording on
  the first connection and needs no trust infrastructure. It is negotiated: if the other
  server does not support it, the connection falls back to a classical group.
- **The certificate type hardly matters** for a connection that does not check it. With DANE the
  certificate or key hash is published in DNS, so changing the key means changing the DNS record
  too.
- **Both servers have to support it.** A hybrid connection needs the sender and the receiver to
  offer the group. The sender decides what it offers, so this migrates server by server.

## What to check in your own environment

1. Which mail server and which **OpenSSL** does it use? The hybrid needs OpenSSL 3.5 or later.
2. Do the TLS settings of the mail server pin a list of groups? Is the hybrid in it?
3. What does the mail log say about the connections? The lines depend on the version; the
   group the client sees (as in this lab) is the reference.
4. Test from outside: `openssl s_client -starttls smtp -connect host:25 -groups X25519MLKEM768`.

## The lab

A **Postfix** server offers `X25519MLKEM768` first. A client connects twice, once offering only the
hybrid and once only a classical group, and shows what each connection negotiated.

| It shows                                      | It does not show                                 |
|:----------------------------------------------|:-------------------------------------------------|
| The hybrid and the classical group negotiated | Outbound connections of Postfix: only receiving  |
| What the server offers first                  | MTA-STS and DANE, where certificates are checked |
|                                               | Domino and other mail servers                    |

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
  classic exchange. Postfix accepts both, so this is how a client without **ML-KEM** looks.
- No ports are published by default. The container is `postfix-pqc`, the client `smtp-client-pqc`.

## Results

Every test prints `[ PASSED ]` or `[ FAILED ]`, and `./run.sh` ends with a summary and exits with 1 if
anything FAILED. Here a test is passed when the group that was offered is the group negotiated; the
helpers are in [testlib.sh](../testlib.sh).

## Options

Set in `.env` (see `.env.example`):

| Setting        | Default                                | Meaning                               |
|:---------------|:---------------------------------------|:--------------------------------------|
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
