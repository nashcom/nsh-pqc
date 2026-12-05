# OpenSSH

Post-quantum OpenSSH in containers: an sshd and a client built on Alpine, on the `pqc-lab` network.

`alpine:latest` has OpenSSH 10.6 with OpenSSL 3.5.10 (Ubuntu is on 10.2). The version this was
written against reports:

```
OpenSSH_10.6p2, OpenSSL 3.5.10 1 Dec 2026
```

and lists the key types `ssh-mldsa44-ed25519` and `ssh-mldsa44-ed25519-cert` in `ssh -Q key`.
Run `./ssh_info.sh` to see what your image supports; that output is the reference, not this text.

## Purpose

Step 1: verify that `ssh` negotiates the post-quantum key exchange `mlkem768x25519-sha256`; with
OpenSSH 10 this is the default. Step 2: try ML-DSA hybrid host and user keys. SSH is the easiest
place to start with new keys: you usually control both ends, and SSH uses plain keys with no CA,
so you can start replacing host and user keys now.

Step 2 also covers signatures: `ssh-keygen -Y sign` signs files (git commits, releases) with the same
key. `sign_verify.sh` tries it with the ML-DSA hybrid key and shows what is checked and what fails.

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
|--------------|-------------------------------------------------------------------|
| `[ PASSED ]` | The lab behaved as expected, also when a test is meant to fail    |
| `[ FAILED ]` | Something did not behave as expected; `run.sh` then exits with 1  |

A test that is meant to fail (a changed file, an expired certificate) is PASSED when it is
refused. Setup steps (keys, start of sshd) are tests too, so a failed setup shows as FAILED in
the summary. The helpers are in [testlib.sh](../testlib.sh).

## Options

Set in `.env` (see `.env.example`):

| Setting       | Meaning                                                      |
|---------------|--------------------------------------------------------------|
| ALPINE_TAG    | Alpine tag the image is built on (default: latest)           |
| SSH_KEX       | Key exchange the client offers, e.g. mlkem768x25519-sha256   |
| SSH_HOSTKEY   | Host key algorithm (default ssh-mldsa44-ed25519; empty: ssh chooses) |
| COMPOSE_FILE  | Add compose.ports.yml to publish sshd on the host            |
| SSH_PORT      | Host port with compose.ports.yml (default 2222)              |

No ports are published by default. Containers and ports:

| Container      | Role   | Published with compose.ports.yml |
|----------------|--------|----------------------------------|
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
