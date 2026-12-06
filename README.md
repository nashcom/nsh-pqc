# Practical post-quantum cryptography for infrastructure administrators.

**New to this? What happens, and why it matters**

When you open a secure website, read mail from a server or log in over SSH, the two computers first set up a
protected connection. For websites, mail and many other services the protocol that does this is **TLS**; SSH has
its own. Two things happen first:

1. **They agree on a secret key.** This is the *key exchange*. Everything after it is encrypted with that key.
2. **The server proves who it is.** It shows a *certificate*, a kind of ID card with a *signature* that nobody
   else can make. In TLS a *certificate authority* (CA), a trusted issuer, has signed it. SSH usually uses a plain
   key, without a CA.

**The problem:** today's key exchange uses mathematics that a large quantum computer could break. Nobody knows
when one will exist. But someone can *record* your encrypted traffic today and decrypt it years later: "harvest
now, decrypt later". Mail, backups and anything that has to stay secret for years is exposed to it already.

**The fix has two steps:**

- **Step 1, now:** add a new key exchange next to the old one (ML-KEM). It needs a software update and no new
  certificates, and old clients still connect.
- **Step 2, later:** new keys and certificates (ML-DSA). This only becomes a problem once an attacker can fake
  signatures, that is, pretend to be your server. That is further away, but the preparation takes longer, because
  new certificates need CAs and clients that support them.

Start with step 1 and check that it is really used. The rest of this page shows how.

> **In short**
>
> - **Two jobs, two timelines:** keep your data secret today, and prove who you are safely tomorrow.
>   **Start both now.**
> - **Step 1, key exchange (urgent):** update to **OpenSSL 3.5** or later and **OpenSSH 10** or later, the programs
>   most servers use for TLS and SSH. They can then agree on a key that a future quantum computer cannot break, next
>   to the classic one (a "hybrid" key exchange with the NIST standard **ML-KEM**). The two sides choose it
>   themselves, so you only have to check that it is used. No new keys or certificates needed.
> - **Step 2, signatures and certificates (takes longer):** new keys always mean new certificates, and every client
>   has to trust the CA that issued them. SSH can start now: you control both ends and need no CA. For TLS and
>   public certificates, prepare and test now; the CAs and clients decide when you can switch.
> - **Be ready, do not wait for every client:** offer the new algorithms next to the classic ones, and old clients
>   keep working. S/MIME (signed and encrypted mail) and Java are special cases: see the recommendations below.
> - **Try it:** `./setup.sh`, then `cd https && ./run.sh`. Everything runs in containers.

**The terms, in one line each**

| Term             | What it is                                                             | Read more                                             |
|:-----------------|:-----------------------------------------------------------------------|:------------------------------------------------------|
| TLS              | The protocol behind https, secure mail and many other services         | [https](https)                                        |
| CA               | Certificate authority: a trusted issuer that signs certificates        | [two steps](docs/two-steps.md)                        |
| OpenSSL, OpenSSH | The programs most servers use for TLS and for SSH                      | [distros](distros)                                    |
| ML-KEM           | NIST standard to agree on a key quantum computers cannot break         | [FIPS 203][fips203], [background](docs/background.md) |
| ML-DSA           | NIST standard for signatures: certificates and SSH keys                | [FIPS 204][fips204]                                   |
| Hybrid           | The new and the classic algorithm together: at least as safe as today  | [two steps](docs/two-steps.md)                        |
| `X25519MLKEM768` | Name of the hybrid key exchange in TLS: classic X25519 plus ML-KEM-768 | [two steps](docs/two-steps.md)                        |
| Step 1, step 2   | Step 1: key exchange, now. Step 2: signatures and certificates, later  | [two steps](docs/two-steps.md)                        |
| Negotiated       | Client and server agree on the algorithm: you check the result         | [https](https)                                        |

[fips203]: https://csrc.nist.gov/pubs/fips/203/final
[fips204]: https://csrc.nist.gov/pubs/fips/204/final

## Why this repository exists

Post-quantum migration is not simply a matter of replacing cryptographic algorithms. It is two
challenges with two timelines. Both need action now, even though their deployment differs.

### Protect confidentiality today

Encrypted traffic can be recorded now and decrypted later, once
sufficiently capable quantum computers exist: harvest now, decrypt later. Nobody knows the date,
but the confidentiality lifetime of your data starts today. Hybrid key exchange combines proven
classical cryptography with **ML-KEM**; TLS and SSH already offer practical paths with current
open-source software. Verify what is actually negotiated and find the gaps. Your classical
authentication can stay in place for this first step, but it does not protect against an
attacker who can forge classical signatures in real time.

### Build quantum-resistant trust for tomorrow

Authentication is a different challenge:
post-quantum signatures such as **ML-DSA** have to reach root and intermediate CAs, server and user
identities, enrollment and renewal, trust stores, validation, and software and document signing.
That takes coordination between vendors, CAs, administrators, developers and relying parties, and
a post-quantum leaf key alone does not make a classical chain quantum-resistant. It has to begin
well before classical signatures can be forged, because trust infrastructure takes years to
redesign and establish across organizations. Starting now means preparing and testing,
and starting where you control both ends, such as SSH, not replacing every key and certificate
overnight.

The uncertainty of the quantum timeline is a reason to prepare, not a reason to wait, and not a
reason for panic either: 

**What is needed is prioritized, coordinated migration.**

Postponing confidentiality protection is the one choice that can create irreversible exposure.

This repository focuses on actionable infrastructure guidance: TLS/HTTPS, SSH, PKI and ACME,
using existing open-source technology and procedures you can reproduce. Hybrid key exchange is the
immediate priority; post-quantum authentication and automated certificate provisioning are
parallel preparation and testing. Persistent message encryption such as S/MIME needs a separate
migration strategy; the lab explores it, but it is not part of the core scope.

**Protect confidentiality today. Build quantum-resistant trust for tomorrow. Start both now.**

Every part of this repository starts with its purpose, then shows the action.

## How to read it

This repository is more than a lab. It is a guide in three parts, and you can read the first two
without running anything:

1. [The technology and the challenge](#1-the-technology-and-the-challenge): what changes with
   post-quantum cryptography and why it is harder than it sounds.
2. [State and recommendations](#2-state-and-recommendations): where each protocol stands and what
   to do first.
3. [The lab](#3-the-lab): small container demos where you can try it all yourself, against real
   servers, with the tools administrators already use.

## 1. The technology and the challenge

Moving to post-quantum cryptography is not one change but two, and they are very different in
effort and urgency. Most of the confusion comes from mixing them up.

| Step | What changes                              | Effort                       | New identity keys |
|:-----|:------------------------------------------|:-----------------------------|:------------------|
| 1    | Key exchange: secure encryption           | Software update, negotiated  | No                |
| 2    | Signatures: new keys and certificates     | Depends on protocol and CA   | Yes               |

"No new identity keys" for step 1 means no new long-term keys or certificates: the key exchange
uses fresh temporary keys for every connection.

Both steps start now. Step 1 is urgent: recorded traffic can be decrypted later. Step 2 takes
longer to finish, so it has to start early, as preparation and testing, not as an overnight
switch. A new key always means a new certificate, and a new CA has to be trusted by everyone who
checks it. New certificates do not work for old clients, so TLS needs multiple certificates. SSH
is different: it uses plain keys, usually with no CA, so with both ends under your control you
can replace keys now.

[docs/two-steps.md](docs/two-steps.md) explains both in detail,
[docs/background.md](docs/background.md) has the background, and
[docs/smime.md](docs/smime.md) covers S/MIME, the hardest case.

## 2. State and recommendations

Where the protocols stand, as seen in this lab (December 2026), and what to do first.
Check the versions of your own software: support depends on the library
(OpenSSL 3.5 or later, OpenSSH 10 or later) and on the product built on it.

| Protocol          | Step 1: key exchange                                                          | Step 2: keys, certificates          | Lab status                                  |
|:------------------|:------------------------------------------------------------------------------|:------------------------------------|:--------------------------------------------|
| TLS, HTTPS        | `X25519MLKEM768` hybrid                                                       | ML-DSA in lab; public: not yet      | Verified                                    |
| ACME              | As TLS                                                                        | ML-DSA-65 enrollment, test CA       | Verified (test CA)                          |
| OpenSSH           | `mlkem768x25519-sha256`                                                       | ML-DSA hybrid keys, signatures, CA  | Verified                                    |
| SMTP STARTTLS     | `X25519MLKEM768` hybrid                                                       | Rarely checked                      | Verified                                    |
| S/MIME            | ML-KEM: not in OpenSSL 3.5 cms                                                | ML-DSA signing works; mostly RSA    | Step 2 verified, step 1 blocked             |
| Java (TLS client) | `X25519MLKEM768` in OpenJDK 25.0.5.1 and Semeru; not yet in OpenJDK 21 and 17 | ML-DSA in TLS: in no Java tested    | Verified, see [java](java)                  |
| WireGuard         | Classic Curve25519: not quantum-resistant                                     | Classic static keys                 | Assessment only, see [wireguard](wireguard) |
| WireGuard + PSK   | Symmetric pre-shared key protects the session keys, no ML-KEM                 | Classic keys, PSK needed to connect | Assessment only, see [wireguard](wireguard) |

Recommendations, in this order:

1. **Update the software first.** OpenSSL 3.5 or later, OpenSSH 10 or later, and the products on
   top of them. Step 1 needs nothing else, and old clients still connect.

2. **TLS:** make sure the hybrid `X25519MLKEM768` is offered and, if your configuration pins a
   list of groups, that it is in it. Watch which clients use it in the logs
   (`curve=` in the nginx log of the https area). Keep your classic certificates for now.

3. **OpenSSH:** upgrade to version 10 or later: the post-quantum key exchange is then the
   default. New key types for host and user keys are step 2, and SSH is where you can start now:
   you control both ends and need no CA. They need a recent build, so check `ssh -Q key` on
   your version first; keep the classic keys until every client you use supports the new ones.

4. **SMTP:** enable the hybrid key exchange in the mail server (**Postfix**, Domino, others) and do
   not spend effort on the certificate type: servers hardly check it. Opportunistic TLS protects
   against passive interception (recording), not necessarily against an active attacker who
   downgrades or impersonates; where you use DANE or MTA-STS, certificates matter again.

5. **Certificates and ACME:** in production, step 1 comes first: the right software and no new
   keys. A new key always means a new certificate, and a new CA root has to be trusted by every
   client, so keep your classic keys, certificates and ACME automation until your CA and your
   clients support the change. Start step 2 as preparation and testing: the `acme` lab uses a test CA to show what changes (a post-quantum
   chain, several certificates per server). When you want to move, ask your CA what it offers.
   Public CAs do not issue post-quantum certificates yet, and the planned public path
   (Merkle Tree Certificates) is not in OpenSSL yet: see
   [docs/public-ca.md](docs/public-ca.md).

6. **S/MIME:** take stock first, see [docs/smime.md](docs/smime.md). Encryption comes before
   signatures, but in the lab OpenSSL 3.5 can sign with **ML-DSA** and cannot yet encrypt to **ML-KEM**:
   expect this to be the slowest part.

7. **Be ready before your clients are.** Not every client can use the new algorithms yet. Java is the example:
   OpenJDK 21 and 17 and the Java of Domino 14.5.1 FP1 have no hybrid key exchange, and no Java tested can use an
   ML-DSA certificate in TLS. That is no reason to wait. Make your own servers and products able to offer the new
   algorithms, and keep the classic ones beside them: clients that can use the new ones do, and the others keep
   working. Requiring them comes later, and the slowest client sets the date. The [java](java) area shows what to
   expect from Java.

8. **WireGuard:** it has no ML-KEM, but it has a setting that covers step 1 today: a pre-shared key (PSK),
   a different random one for each pair of peers, handed over on a protected path. The PSK also helps against
   impersonation when a tunnel is set up, while the identities stay classic. No new software is needed,
   see [wireguard](wireguard).

9. **Take stock of all RSA and elliptic curve keys.** Key exchange first, signatures next.

"Verified" means the lab was run by the author and works as described.
"Background only" means there is no lab yet: do not take that description as a measured result.

## 3. The lab

Small, self-contained container demos that show post-quantum algorithms working in the tools
administrators already use. Every step prints a header that explains what happens and what to
look for. It is for learning and testing, not a production configuration.

### Areas

| Directory          | What it shows                                                   | Step |
|:-------------------|:----------------------------------------------------------------|:-----|
| [docs](docs)       | Background, first steps, [S/MIME](docs/smime.md)                | 1, 2 |
| [https](https)     | TLS 1.3 with ML-KEM and ML-DSA: nginx, s_server, curl           | 1, 2 |
| [acme](acme)       | ML-DSA certificate with LEGO from Pebble, served by nginx       | 2    |
| [smtp](smtp)       | SMTP STARTTLS: Postfix with the hybrid ML-KEM key exchange      | 1    |
| [openssh](openssh) | OpenSSH 10.x: ML-KEM key exchange, ML-DSA host/user keys, signatures, CA| 1, 2 |
| [smime](smime)     | S/MIME with openssl cms: RSA and ML-DSA; ML-KEM encryption not yet possible | 1, 2 |
| [distros](distros) | 16 Linux distributions: which OpenSSL and OpenSSH do they ship, what do they offer? | 1, 2 |
| [java](java)       | Java runtimes: hybrid TLS and ML-DSA in IBM Semeru, the distributions' OpenJDK and Domino | 1, 2 |
| [wireguard](wireguard) | Documentation only, no code: protection today with a pre-shared key | 1    |

Each area has its own README, `compose.yml` and `.env.example`. The exceptions are
[distros](distros) and [java](java): they have no compose file and nothing to pull in advance, so `setup.sh`
does not cover them. [wireguard](wireguard) has only a README: no code, no `run.sh`, nothing to run.
Run `./run.sh` in the other two directories (Docker needed); Windows is stated by hand in
[distros/WINDOWS.md](distros/WINDOWS.md).
The shell scripts share a few helper functions (the headers, the network, the OpenSSL check) in [lib.sh](lib.sh).

### How containers are used

Containers do two different jobs in this repository:

| Use                        | Areas                                      | How it works                                              |
|:---------------------------|:-------------------------------------------|:----------------------------------------------------------|
| Servers and tools of a lab | https, acme, smtp, openssh, smime          | `docker compose` starts them on the network `pqc-lab`     |
| One container per system   | distros, java                              | `docker run --rm`: started, asked, thrown away            |

The second use is not the same as running a test server. The image of a Linux distribution carries that
distribution's own packages, so a container of it answers what that distribution ships: which OpenSSL,
which OpenSSH, which OpenJDK. There is nothing to install, and the answer is the same on every machine.
The [distros](distros) area does this for 16 distributions, and the [java](java) area for Java runtimes
(IBM Semeru, the OpenJDK of the distributions, and the Java that comes with HCL Domino).

For these runs the repository is mounted read-only into the container, one script does the work inside, and
the container is removed when it ends. Nothing is changed on your computer. A few things to keep in mind:

- **An image is not a full installation.** The Red Hat image (UBI) sees only a part of the RHEL repositories,
  and a container uses the kernel of the host. The result says what the packages offer, not how a
  hardened server is configured.
- **A tag moves.** `alpine:latest` or `open-25-jdk` is a newer image next month, so every result has a date, and
  the exact versions are in the table.
- **Windows cannot be run this way.** It is stated by hand in [distros/WINDOWS.md](distros/WINDOWS.md).

### Requirements

- Docker with Compose 2.20 or later, installed and running (on Windows: Docker in WSL or
  Docker Desktop; the scripts are shell scripts, run them in WSL)
  Git Bash with Docker Desktop is prepared (`lib.sh` switches off its path rewriting) but has not
  been tested; WSL is the tested route on Windows.

- Nothing else: the tools run in containers. OpenSSL 3.5 or later (and OpenSSH 10.x for the
  OpenSSH area) is only needed on the host if you choose to run the tools there.

### Container image

The labs use the Nash!Com image `ghcr.io/nashcom/domino-nrpc-proxy`
([source and Dockerfile](https://github.com/nashcom/domino-nrpc-proxy), by [Nash!Com](https://github.com/nashcom))
wherever they need a recent crypto stack. It is Alpine based and tracks upstream releases closely,
so new algorithms such as **ML-KEM** and **ML-DSA** are available as soon as the libraries ship them.
The image is built for the Domino NRPC SNI proxy, which is its main purpose. It also ships a current
**NGINX**, OpenSSL, curl and **LEGO**, and these are what the labs use.

| Component   | Used for                                  | Version when this was written |
|:------------|:------------------------------------------|:------------------------------|
| **NGINX**   | TLS server in the https area              | 1.31.10                       |
| **OpenSSL** | s_server, s_client, key generation        | 3.5.10                        |
| **curl**    | HTTPS test client (built with OpenSSL)    | 8.23.0                        |
| **LEGO**    | ACME client in the acme area              | 5.9.0                         |

`./setup.sh` pulls the images and then runs `./about.sh`, which prints the versions they contain
(see [Quick start](#quick-start)). You can run `./about.sh` on its own at any time, so the table
above cannot go stale on your machine.

Any image with OpenSSL 3.5 or later can replace it: each area has an `*_IMAGE` setting in
`.env`. The OpenSSH and SMTP areas build their own small Alpine images from a Dockerfile, so
you can see exactly what is installed; `alpine:latest` carries OpenSSH 10.6 and OpenSSL 3.5.

### Conventions

- All containers join the Docker network `pqc-lab` and have fixed names ending in `-pqc`.
  The network is shared by all areas, so it is created once outside the compose projects
  (`external: true`). `setup.sh` and the scripts create it if it is missing; if you use
  `docker compose` directly first, run `docker network create pqc-lab`. `run.sh down` leaves it;
  remove it with `docker network rm pqc-lab` when you are done.
  Because the network is shared, always connect to a container by its fixed name (`nginx-pqc`), never
  by its compose service name (`nginx`): two areas can use the same service name, and the name then
  points to whichever container answers first. The first https run met exactly this.

- No ports are published by default. Each area has a `compose.ports.yml` to publish them
  (bound to 127.0.0.1) when you want to use host tools or a browser.

- Settings are in `.env`, copied from `.env.example`. Every setting has a default.

- Generated keys and certificates are never in git (see `.gitignore`).
- Tests print `[ PASSED ]` or `[ FAILED ]`, and `run.sh` ends with a summary and exits
  non-zero if anything FAILED. This is in every area with a `run.sh`.
  The helpers (`check_ok`, `check_fail`, `check_grep`, `run_with_summary` and others) are in
  [testlib.sh](testlib.sh), which has no dependency on this lab and can be copied elsewhere.

### Quick start

```
./setup.sh
cd https
./run.sh
```

1. `./setup.sh` checks the prerequisites and pulls current images once at the beginning.
2. `./run.sh` in an area (`https`, `acme`, `smtp`, `openssh` or `smime`) goes through the lab and
   explains each step in a header before the output. `./run.sh down` stops the containers.

The READMEs of the areas list the individual scripts if you want to run a step on its own.

### Scripts in the main directory

| Script     | What it does                                                              |
|:-----------|:--------------------------------------------------------------------------|
| setup.sh   | Checks Docker, Compose and OpenSSL, creates the network, pulls the images |
| about.sh   | Prints the versions inside the images; called by setup.sh                 |

Both take an optional area: `./setup.sh https`, `./about.sh openssh`.

| setup.sh checks and does                  | If it fails                                          |
|:------------------------------------------|:-----------------------------------------------------|
| `docker` is installed                     | Stops: install Docker                                |
| Compose 2.20 or later                     | Stops: the acme area needs `include`                 |
| The Docker engine is running              | Stops: start Docker                                  |
| Network `pqc-lab` exists                  | Creates it                                           |
| Pulls images, rebuilds the Alpine images  | Continues, exits with an error at the end            |
| Creates the https test keys if missing    | Continues, exits with an error at the end            |
| Runs `about.sh`                           | Same                                                 |

### Status

Early. The demos are written against OpenSSL 3.5.x and OpenSSH 10.6; what your versions
support is shown by the scripts in each area, and that output is the reference.

### Planned

More areas will follow, each as its own directory: MTA-STS and DANE for SMTP, other MTAs
(for example Domino), and more S/MIME cases (see [docs/smime.md](docs/smime.md)).

## License

Apache 2.0, see [LICENSE](LICENSE).
