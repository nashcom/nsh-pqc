# HTTPS examples

Commands to run against the running lab (`docker compose up -d` in this directory, or `./run.sh`).
Each example says what it shows and what to look for. They run in the client container, so the
host needs only Docker.

## How to run them

`./client.sh <command>` runs a command in the client container on the network `pqc-lab`:

| Name in the lab        | What it is                                          |
|:-----------------------|:----------------------------------------------------|
| nginx-pqc:8443         | nginx with the ML-DSA and the ECDSA certificate     |
| openssl-pqc:8443       | `openssl s_server`, same certificates               |
| /tls/mldsa65.crt       | Trust anchor for the ML-DSA certificate             |
| /tls/ecdsa384.crt      | Trust anchor for the ECDSA certificate              |
| /tls/trust.pem         | Both together                                       |

The certificates name `localhost`, so the examples connect to the container name and verify
the name `localhost` (`-servername` and `-verify_hostname` for s_client, `--connect-to` for curl).

All commands read from the terminal if you do not end them with `< /dev/null`.

## openssl s_client

### 1. What did we negotiate?

```
./client.sh openssl s_client -connect nginx-pqc:8443 -servername localhost -brief -CAfile /tls/mldsa65.crt -verify_hostname localhost < /dev/null
```

`-brief` prints the result of the handshake. Look for the protocol (TLSv1.3), the cipher, the
certificate, the signature type, `Verification: OK` and the negotiated group
(`Negotiated TLS1.3 group`). With OpenSSL 3.5 as the client the group is `X25519MLKEM768`:
the client offers it first and nginx accepts it.

### 2. What does a client without ML-KEM get?

```
./client.sh openssl s_client -connect nginx-pqc:8443 -servername localhost -brief -groups X25519 -CAfile /tls/mldsa65.crt -verify_hostname localhost < /dev/null
```

The same server, a client that offers only the classic `X25519`. The handshake works and the
group is `X25519`. That is a connection that can be recorded today and broken later.

### 3. Which groups does the server accept?

```
for G in X25519MLKEM768 X25519 secp384r1 secp256r1 secp521r1
do
  echo "== $G"
  ./client.sh openssl s_client -connect nginx-pqc:8443 -servername localhost -brief -groups $G -CAfile /tls/mldsa65.crt < /dev/null 2>&1 | grep -i "group\|error"
done
```

Offers one group at a time. The groups in the `ssl_ecdh_curve` list of `nginx.conf` work; others
(here `secp521r1`) fail the handshake. This is how you test a server's group list from outside.

### 4. The ML-DSA certificate and the ECDSA fallback

**ML-DSA**, the client says it can verify `mldsa65`:

```
./client.sh openssl s_client -connect nginx-pqc:8443 -servername localhost -brief -sigalgs mldsa65 -CAfile /tls/mldsa65.crt -verify_hostname localhost < /dev/null
```

ECDSA, a client that does not know ML-DSA:

```
./client.sh openssl s_client -connect nginx-pqc:8443 -servername localhost -brief -sigalgs ECDSA+SHA384 -CAfile /tls/ecdsa384.crt -verify_hostname localhost < /dev/null
```

The server holds both certificates and picks one by the signature algorithms the client offers.
Look at `Peer certificate` and `Signature type`: the first connection returns the ML-DSA-65
certificate, the second the ECDSA one. Verify each with its own trust anchor; the ML-DSA
anchor does not validate the ECDSA certificate and the other way round. This is the "multiple
certificates" point of [docs/two-steps.md](../docs/two-steps.md).

### 5. Read the certificate

```
./client.sh sh -c 'openssl s_client -connect nginx-pqc:8443 -servername localhost -sigalgs mldsa65 -showcerts < /dev/null 2>/dev/null | openssl x509 -noout -subject -issuer -dates -ext subjectAltName -text | grep -E "Subject:|Issuer:|Not (Before|After)|Signature Algorithm|Public Key Algorithm|DNS:"'
```

Shows the key and signature algorithm of the certificate the server sent (ML-DSA-65).

### 6. A legacy client: TLS 1.2

```
./client.sh openssl s_client -connect nginx-pqc:8443 -servername localhost -brief -tls1_2 -CAfile /tls/ecdsa384.crt -verify_hostname localhost < /dev/null
```

TLS 1.2 has neither **ML-KEM** nor **ML-DSA**. The server still answers, with a classic key exchange and the
ECDSA certificate. Restricting `ssl_protocols` to TLS 1.3 would stop such clients; that is a
decision for later in a migration, not for step 1.

### 7. The same against openssl s_server

Replace `nginx-pqc` with `openssl-pqc` in any command above. `s_server` shows the same
behavior with the same certificates, and its `-www` page lists the negotiated cipher and group.

## curl

### 8. A normal request

```
./client.sh curl -v --cacert /tls/mldsa65.crt --connect-to localhost:8443:nginx-pqc:8443 https://localhost:8443/
```

The verbose output shows the handshake (protocol, cipher, certificate). The body is the answer of
nginx: protocol, cipher and key exchange group of this connection.

### 9. Choose the group curl offers

```
./client.sh curl -sS --curves X25519MLKEM768 --cacert /tls/mldsa65.crt --connect-to localhost:8443:nginx-pqc:8443 https://localhost:8443/
./client.sh curl -sS --curves X25519 --cacert /tls/mldsa65.crt --connect-to localhost:8443:nginx-pqc:8443 https://localhost:8443/
```

Compare the `Group:` line of the two answers. `--curves` sets the group list of the client.

### 10. Force TLS 1.3 and see what you accept

```
./client.sh curl -sS --tlsv1.3 --cacert /tls/mldsa65.crt --connect-to localhost:8443:nginx-pqc:8443 https://localhost:8443/
```

### 11. Is the server really using the hybrid? The nginx log

```
docker logs nginx-pqc 2>&1 | tail -n 5
```

The access log line of every request ends with `protocol=`, `cipher=` and `curve=`. This is the
admin's view: after enabling the hybrid, `curve=X25519MLKEM768` shows which clients already use it
and which still arrive with `X25519`.

## testssl.sh

`./test_ssl.sh [nginx|openssl] [testssl options]` runs testssl.sh on the lab network.

### 12. The default run

```
./test_ssl.sh nginx
```

A full scan: protocols, ciphers, certificate, vulnerabilities. testssl 3.2 may not name **ML-KEM**
groups or **ML-DSA** correctly yet. Compare what it says with the s_client results above; the
s_client output is the reference.

### 13. Selected checks

```
./test_ssl.sh nginx -p
./test_ssl.sh nginx -f
./test_ssl.sh nginx -S
```

| Option | What it checks                          |
|:-------|:----------------------------------------|
| -p     | Protocols (TLS 1.0 to 1.3)              |
| -f     | Forward secrecy: ciphers and groups     |
| -S     | Server defaults: the certificate        |

testssl connects to the name `nginx-pqc`, the certificate names `localhost`: expect a hostname
mismatch in the certificate part.

## On the host instead of the container

With OpenSSL 3.5 or later on the host, publish the ports (see the README) and set
`RUN_MODE=host`. The same commands then run locally, for example:

```
openssl s_client -connect localhost:8443 -brief -groups X25519MLKEM768 -CAfile tls/mldsa65.crt < /dev/null
```

## Summary

| Question                                     | Example |
|:---------------------------------------------|:--------|
| Which group and certificate did we get?      | 1       |
| What does a client without ML-KEM get?       | 2, 9    |
| Which groups does the server accept?         | 3       |
| Do old clients still work (fallback)?        | 4, 6    |
| What is in the certificate?                  | 5       |
| Which clients use the hybrid? (server side)  | 11      |
| Scan with an external tool                   | 12, 13  |
