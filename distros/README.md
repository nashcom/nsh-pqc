# Distributions: what do they ship?

The post-quantum key exchange (step 1) is a software update: **OpenSSL** 3.5 or later and
**OpenSSH** 10 or later (9.9 offers it, 10 makes it the default). Whether you get it depends on
the distribution you run, because the distribution decides which versions its packages have, and
some add or remove features on top (Red Hat and SUSE keep an old version number and backport
changes). A version number alone does not tell you what a package offers.

This area asks the packages directly. For each distribution it installs the OpenSSL and OpenSSH
client packages, asks them what they offer, updates all packages and asks again. The answer is a
table you can read in a minute.

## Result

The result of the last run is in [RESULTS.md](RESULTS.md): the date and time of the run, the totals
and one table with a row per distribution, after updating all packages. A run of all distributions
writes it:

```bash
./run.sh
```

A run with named distributions does not touch the file, because a table with a few rows would
replace the full one.

Windows cannot run in a container, so it is not in the table. Its versions are stated by hand in
[WINDOWS.md](WINDOWS.md).

A second table says which **OpenJDK** packages (17, 21 and 25) each distribution offers, with the exact
version. It asks the package manager and installs nothing; a run of all distributions writes
[JAVA_PACKAGES.md](JAVA_PACKAGES.md):

```bash
./java_packages.sh
```

A package that is available says nothing about post-quantum features: what Java runtimes offer is
measured in the [java](../java) area.

The table shows what the packages of the distribution offer. `Yes` means the test ran and the
feature works, `-` means the test ran and the feature is not there:

| Column      | Meaning                                                                                         |
|:------------|:------------------------------------------------------------------------------------------------|
| libc        | The C library: `glibc 2.39` or `musl 1.2.5` (information, not a check)                          |
| Step 1 TLS  | A TLS handshake on localhost negotiates the hybrid group `X25519MLKEM768`                       |
| Step 1 SSH  | OpenSSH offers the key exchange `mlkem768x25519-sha256`                                         |
| Step 2 TLS  | A TLS handshake on localhost works with an ML-DSA-65 certificate                                |
| Step 2 SSH  | OpenSSH has ML-DSA key types (`ssh-mldsa44-ed25519`)                                            |
| curl        | The version of curl and the TLS library it reports (`OpenSSL/3.5.1`, `GnuTLS`, ...)             |
| Step 1 curl | `curl --curves X25519MLKEM768` completes a handshake with a server that accepts only that group |

What the run of 2026-12-06 showed (16 distributions):

- **Step 1 works with the stock packages almost everywhere.** 15 of 16 distributions negotiate the
  hybrid group in a TLS handshake, and the same 15 offer the hybrid key exchange in OpenSSH. The
  exception is Azure Linux 3.0 (OpenSSL 3.3.7, OpenSSH 9.8p1), which is older than the first
  releases with it. It is a software update, as the [background](../docs/background.md) says.
- **Step 2 for TLS is nearly as common.** 14 of 16 complete a handshake with an ML-DSA-65
  certificate: everything with OpenSSL 3.5 or later except Amazon Linux 2023. Its OpenSSL
  3.5.8 does not (the lab does not say why; check the Amazon Linux release notes).
- **Step 2 for SSH is only in OpenSSH 10.6.** Every system with OpenSSH 10.6 (Photon OS, Fedora,
  Kali, Wolfi, Alpine) has the ML-DSA key types, and none with an older OpenSSH does. The
  enterprise distributions (the RHEL family, SUSE, Ubuntu LTS, Debian) do not have it yet.
- **The RHEL family is uniform.** RHEL, Rocky, AlmaLinux, CentOS Stream and Oracle Linux all have
  OpenSSL 3.5.9, OpenSSH 9.9p1 and glibc 2.39, and the same answers.
- **The OpenSSL versions differ a lot**, from 3.3 (Azure Linux) and 3.5.0 (SUSE) to 4.0 (Fedora,
  Wolfi) and 3.6 (Kali). That is not a verdict: vendors backport security fixes into an old
  version number, so check the vendor's security page, not the number, before you decide a
  package is too old.
- **Azure Linux lists the groups but the handshake shows `-`.** Its OpenSSL lists
  `X25519MLKEM768` from Microsoft's SymCrypt provider, yet the test handshake did not negotiate
  it. The table shows what the test saw; why is not yet explained.

## Quick start

```bash
./run.sh
```

This runs all distributions one after the other. Each one needs a download of its container image
and of the package updates, so the first run takes a few minutes. Nothing is installed on your
machine: every container is removed when it ends.

To test one or two distributions, name them:

```bash
./run.sh alpine
./run.sh rhel10 ubuntu2604
```

The distributions, with the id you give, the container image and the package manager, are listed
in [distros.list](distros.list). To add one, add a line there. Change an image name there if it
moves or if you want another release. Fedora, Kali Linux and Wolfi are rolling or fast-moving:
they show where step 2 may appear first. They are not recommendations for production.

## What it does

For each distribution:

1. A container of the distribution is started. The repository is mounted read-only, and one script,
   `check_in_container.sh`, does everything inside.
2. The script installs the OpenSSL and OpenSSH client packages with the package manager of the
   distribution (`dnf`, `tdnf`, `apt`, `zypper` or `apk`).
3. It asks the tools what they offer. No connection is made.
4. It updates all packages and asks again, so you see what an update changes.
5. The script prints the versions and what they offer. The host collects them into one table.
   A run of all distributions also writes the table to [RESULTS.md](RESULTS.md), with the date and
   time of the run (the file is overwritten; git keeps the earlier versions).

Two kinds of lines come out of a run, and they mean different things:

| Kind   | Shown as                    | What it says                                               |
|:-------|:----------------------------|:-----------------------------------------------------------|
| Checks | `[ PASSED ]` / `[ FAILED ]` | Whether the result can be trusted (see below)              |
| Result | The table                   | What the distribution offers: `Yes` or `-` for each column |

The checks are: the container started, the packages installed and updated, the tools are there,
and OpenSSL and OpenSSH answered when asked. A distribution without a feature is a `-` in the
table (the test ran and the feature is not there), not a failed check. `[ FAILED ]` always means something is wrong with the run itself.

The answers in the table come from these tests:

| Column      | How it is found                                                                              |
|:------------|:---------------------------------------------------------------------------------------------|
| Step 1 TLS  | `openssl s_server` and `s_client` on localhost with `-groups X25519MLKEM768`                 |
| Step 1 SSH  | `ssh -Q kex`, looking for `mlkem768x25519-sha256`                                            |
| Step 2 TLS  | The same pair with an ML-DSA-65 test certificate and `-sigalgs mldsa65`                      |
| Step 2 SSH  | `ssh -Q key`, looking for `mldsa` in a key type                                              |
| curl        | `curl -V`: the version and the TLS library of libcurl; curl follows that library             |
| Step 1 curl | `curl --curves X25519MLKEM768` against `openssl s_server` that accepts only the hybrid group |

The TLS tests are real connections: a classical handshake first (it proves that the test itself
works, and it is a check), then the hybrid one and the ML-DSA one (they are results). The test
certificates are made in the container for `localhost` and removed with it; nothing leaves the
container.

At the end the summary lists every check, and then the table is printed. The table is Markdown, so
you can paste it into a document.

## Notes

- **UBI is not RHEL.** The Red Hat container image (UBI) only sees a part of the RHEL package
  repositories. A real RHEL system with a subscription can have other versions. The result says UBI.
- **Backports.** A distribution may add a feature to an old version number. Believe the table,
  not the version number.
- **Docker needed.** Run the script where Docker works (Linux, WSL, macOS). On Windows without
  WSL, Git Bash needs the repository path in the form that Docker accepts for a bind mount.
- **A new version of a distribution** may use another image tag or package name. A failed install
  shows up as `[ FAILED ]` with the last lines of the package manager output.

Back to the [overview](../README.md).

