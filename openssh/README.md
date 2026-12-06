# OpenSSH

Post-quantum **OpenSSH**: key exchange, host and user keys, signatures and certificates.

## How it works

When you log in with SSH:

1. **Negotiation.** Client and server list the algorithms they support for the key exchange, the
   host key, the cipher and the MAC, and agree on one of each.
2. **Key exchange.** They derive a shared session key. After this the connection is encrypted
   with a symmetric cipher such as ChaCha20-Poly1305 or AES-GCM.
3. **Host key.** The server signs the key exchange with its host key. The client compares the
   key with its `known_hosts` file: the first time you accept it, later changes are a warning.
4. **User key.** You prove who you are by signing with your private key. The server checks
   the public key against `authorized_keys`, or against a CA key it trusts, if the key comes with
   a certificate.

SSH can also sign files (`ssh-keygen -Y sign`, used for git commits and releases) with the same
kind of key. Unlike TLS, SSH does not need a certificate authority: trust sits in two lists, the
`known_hosts` of the client and the `authorized_keys` of the server. A CA is an option, for
many servers and users.

## Where the quantum threat is, and what changes

| Part                     | Classical today     | Threat                           | Post-quantum            |
|:-------------------------|:--------------------|:---------------------------------|:------------------------|
| Key exchange (step 1)    | X25519, ECDH        | Recorded session decrypted later | `mlkem768x25519-sha256` |
| Host, user keys (step 2) | Ed25519, ECDSA, RSA | Forged login (live only)         | ML-DSA hybrid key types |

- **The key exchange** combines ML-KEM-768 and X25519 and hashes both secrets with SHA-256, so
  it holds if either one holds. With OpenSSH 10 it is the default: an update is enough, and it
  is negotiated, so older servers still work.
- **The keys are the part you decide.** A new key type means a new host key or a new user key. You
  usually control both ends, there is no CA to ask, and old and new keys can sit next to each other,
  so this is the easiest place to start. The **ML-DSA** key types are newer than the key exchange:
  check `ssh -Q key` on your build.
- **The sizes grow.** An ML-DSA-44 signature is 2420 bytes against 64 for Ed25519, and the keys are
  larger too. For a login this does not matter; for signing many files it is a cost.

## What to check in your own environment

1. `ssh -V`: OpenSSH 10 or later has the post-quantum key exchange as the default.
2. `ssh -Q kex` and `ssh -Q key`: what your build supports (the **ML-DSA** key types are newer).
3. `ssh -v host`: the line `kex: algorithm:` shows what was really negotiated.
4. Which other clients and tools connect (jump hosts, backup, automation)? They need the same
   support before you drop the classic keys.

## The lab

An sshd and a client log in with the post-quantum key exchange, an **ML-DSA** hybrid host key and
user key. The same key signs a file, and a CA key signs a user key into a certificate.

| It shows                                                      | It does not show                                 |
|:--------------------------------------------------------------|:-------------------------------------------------|
| The post-quantum key exchange, negotiated and checked         | Other clients: PuTTY, Windows OpenSSH, libraries |
| An ML-DSA hybrid host key and user key, and a login with them | FIDO (hardware) keys                             |
| File signatures with `ssh-keygen -Y sign`                     | SSH host certificates (only user certificates)   |
| User certificates signed by an ML-DSA hybrid CA key           | Production advice: step 1 comes first            |

## Versions

`alpine:latest` has **OpenSSH 10.6** with **OpenSSL 3.5.10**. The version this was written against
reports:

```
OpenSSH_10.6p2, OpenSSL 3.5.10 1 Dec 2026
```

and lists the key types `ssh-mldsa44-ed25519` and `ssh-mldsa44-ed25519-cert` in `ssh -Q key`.
Run `./ssh_info.sh` to see what your image supports; that output is the reference, not this text.

What this means on Ubuntu:

| What                                         | Ubuntu now (OpenSSH 10.2)  | Lab (OpenSSH 10.6)       |
|:---------------------------------------------|:---------------------------|:-------------------------|
| Step 1: `mlkem768x25519-sha256` key exchange | Yes, default since 10.0    | Yes                      |
| Step 2: **ML-DSA** hybrid host and user keys | Not yet                    | Yes, verified in the lab |

Ubuntu administrators can do step 1 today with the stock package. The **ML-DSA** keys are expected
in Ubuntu 27.04, so they are close. That is an interim release, not an LTS, so a system on an LTS
release will not have them from the stock package at first. Until then use a newer OpenSSH, such as
the container of this lab, to test step 2.

## Step 2 in this lab

`ssh-keygen -Y sign` signs files (git commits, releases) with the same key. `sign_verify.sh`
tries it with the **ML-DSA** hybrid key and shows what is checked and what fails.

SSH certificates are the CA question in its simplest form: a CA key signs a user key, and sshd
trusts the one CA key (`TrustedUserCAKeys`) instead of a list of keys. `ssh_cert.sh` shows it.

Verified in this lab (OpenSSH 10.6): the key exchange `mlkem768x25519-sha256`, the host key
`ssh-mldsa44-ed25519`, a login with an `mldsa44-ed25519` user key, file signatures with
`ssh-keygen -Y sign` and `-Y verify` (5365 bytes against 294 for Ed25519), and user certificates
signed by an ML-DSA hybrid CA key, including the refusal of a wrong user and of an expired
certificate. All checks passed in the run summary.

## Quick start

```
./run.sh
```

`run.sh` goes through the steps below and explains each one in a header; `./run.sh down` stops
the containers. The same steps by hand:

```
./create_keys.sh
docker compose up -d --build
./ssh_login.sh
./sign_verify.sh
./ssh_cert.sh
```

- `create_keys.sh` generates the CA key and the user key with `ssh-keygen -t mldsa44-ed25519` inside the container
  and authorizes it for the user `demo` (the host needs no OpenSSH 10.x). The key is stored in
  the Docker volume `ssh-keys`.
- `ssh_login.sh` logs in from the client container and prints the lines of `ssh -v` that show the
  key exchange and the host key. `FULL=1 ./ssh_login.sh` prints everything.
- `sign_verify.sh` (step 2) signs a file with `ssh-keygen -Y sign` using the user key, checks it
  against a list of allowed signers, compares the size with an Ed25519 signature and shows three
  failures: a changed file, another purpose (namespace) and a receiver that does not know the key.
  It uses the same key and container as the login; there is no separate setup. If this version of
  OpenSSH cannot sign with the key type, the script says so.
- `ssh_cert.sh` (step 2) creates a key that sshd does not know, shows that it is refused, lets the
  CA sign it (`ssh-keygen -s`, `-L` shows the certificate) and logs in with the certificate. It then
  shows two failures: a certificate for another user (principal) and an expired one. sshd needs the
  `TrustedUserCAKeys` line of this version: rebuild with `docker compose up -d --build` (or
  `./run.sh`) and run `./create_keys.sh` once to create the CA key. Host certificates are not
  part of this yet.
- sshd generates all host key types of the installed version with `ssh-keygen -A` at start; the
  fingerprints are in `docker logs sshd-pqc`.

## Results

Every test prints one result line, and `./run.sh` ends with a summary of all of them:

| Result       | Meaning                                                           |
|:-------------|:------------------------------------------------------------------|
| `[ PASSED ]` | The lab behaved as expected, also when a test is meant to fail    |
| `[ FAILED ]` | Something did not behave as expected; `run.sh` then exits with 1  |

A test that is meant to fail (a changed file, an expired certificate) is PASSED when it is
refused. Setup steps (keys, start of sshd) are tests too, so a failed setup shows as FAILED in
the summary. The helpers are in [testlib.sh](../testlib.sh).

## Options

Set in `.env` (see `.env.example`):

| Setting       | Meaning                                                      |
|:--------------|:-------------------------------------------------------------|
| ALPINE_TAG    | Alpine tag the image is built on (default: latest)           |
| SSH_KEX       | Key exchange the client offers, e.g. mlkem768x25519-sha256   |
| SSH_HOSTKEY   | Host key algorithm (default ssh-mldsa44-ed25519; empty: ssh chooses) |
| COMPOSE_FILE  | Add compose.ports.yml to publish sshd on the host            |
| SSH_PORT      | Host port with compose.ports.yml (default 2222)              |

No ports are published by default. Containers and ports:

| Container      | Role   | Published with compose.ports.yml |
|:---------------|:-------|:---------------------------------|
| sshd-pqc       | sshd   | 2222 (to 22 in the container)    |
| ssh-client-pqc | client | none (started by the scripts)    |

## Security notes

- Key login only, no passwords, no root login, one user.
- The user private key is in the Docker volume `openssh_ssh-keys`, not in a folder of the host.
  A bind mount from a Windows drive does not work: sshd refuses `authorized_keys` there
  (`bad ownership or modes`, StrictModes) because the modes are not real. `docker compose down -v`
  removes the volume and with it the key. The host keys are created new whenever the
  container is created, so the client uses a throw-away `known_hosts` with `accept-new`. This is
  a demo shortcut, not a recommendation.
