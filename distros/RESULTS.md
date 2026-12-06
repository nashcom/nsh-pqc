# Distributions: result of the last run

Run on 2026-12-06 10:48 UTC. Distributions: rhel10 ubuntu2604 sles16 leap16 alpine rocky10 alma10 centos10 fedora debian13 photon5 oracle10 amazon2023 azure3 kali wolfi

All 224 tests passed

| Distribution                             | OpenSSL | OpenSSH | libc       | Step 1 TLS | Step 1 SSH | Step 2 TLS | Step 2 SSH | curl                     | Step 1 curl |
|:-----------------------------------------|:--------|:--------|:-----------|:-----------|:-----------|:-----------|:-----------|:-------------------------|:------------|
| Red Hat Enterprise Linux 10.3 (Coughlan) | 3.5.9   | 9.9p1   | glibc 2.39 | Yes        | Yes        | Yes        | -          | 8.12.1 OpenSSL/3.5.9     | Yes         |
| Ubuntu 26.04.1 LTS                       | 3.5.5   | 10.2p1  | glibc 2.43 | Yes        | Yes        | Yes        | -          | 8.18.0 OpenSSL/3.5.5     | Yes         |
| SUSE Linux Enterprise Server 16.0        | 3.5.0   | 10.0p2  | glibc 2.40 | Yes        | Yes        | Yes        | -          | 8.14.1 OpenSSL/3.5.0     | Yes         |
| openSUSE Leap 16.0                       | 3.5.0   | 10.0p2  | glibc 2.40 | Yes        | Yes        | Yes        | -          | 8.22.0 OpenSSL/3.5.0     | Yes         |
| Alpine Linux v3.25                       | 3.5.10  | 10.6p2  | musl 1.2.6 | Yes        | Yes        | Yes        | Yes        | 8.23.0 OpenSSL/3.5.10    | Yes         |
| Rocky Linux 10.3 (Red Quartz)            | 3.5.9   | 9.9p1   | glibc 2.39 | Yes        | Yes        | Yes        | -          | 8.12.1 OpenSSL/3.5.9     | Yes         |
| AlmaLinux 10.3 (Mauve Lion)              | 3.5.9   | 9.9p1   | glibc 2.39 | Yes        | Yes        | Yes        | -          | 8.12.1 OpenSSL/3.5.9     | Yes         |
| CentOS Stream 10 (Coughlan)              | 3.5.9   | 9.9p1   | glibc 2.39 | Yes        | Yes        | Yes        | -          | 8.12.1 OpenSSL/3.5.9     | Yes         |
| Fedora Linux 45 (Container Image)        | 4.0.3   | 10.6p1  | glibc 2.44 | Yes        | Yes        | Yes        | Yes        | 8.21.0 OpenSSL/4.0.3     | Yes         |
| Debian GNU/Linux 13 (trixie)             | 3.5.10  | 10.0p2  | glibc 2.41 | Yes        | Yes        | Yes        | -          | 8.14.1 OpenSSL/3.5.10    | Yes         |
| VMware Photon OS/Linux                   | 3.5.10  | 10.6p2  | glibc 2.43 | Yes        | Yes        | Yes        | Yes        | 8.23.0 OpenSSL/3.5.10    | Yes         |
| Oracle Linux Server 10.3                 | 3.5.9   | 9.9p1   | glibc 2.39 | Yes        | Yes        | Yes        | -          | 8.12.1 OpenSSL/3.5.9     | Yes         |
| Amazon Linux 2023.12.20261127            | 3.5.8   | 9.9p1   | glibc 2.34 | Yes        | Yes        | -          | -          | 8.21.0 OpenSSL/3.5.8     | Yes         |
| Microsoft Azure Linux 3.0                | 3.3.7   | 9.8p1   | glibc 2.38 | -          | -          | -          | -          | 8.11.1 OpenSSL/3.3.7     | Yes         |
| Kali GNU/Linux Rolling                   | 3.6.5   | 10.6p2  | glibc 2.43 | Yes        | Yes        | Yes        | Yes        | 8.23.0 OpenSSL/3.6.5     | Yes         |
| Wolfi                                    | 4.0.4   | 10.6p2  | glibc 2.44 | Yes        | Yes        | Yes        | Yes        | 8.23.0-DEV OpenSSL/4.0.4 | Yes         |

## Legend

| Column           | Meaning                                                                                         |
|:-----------------|:------------------------------------------------------------------------------------------------|
| Distribution     | The name the system gives itself, after updating all packages                                   |
| OpenSSL, OpenSSH | The versions of the packages of the distribution                                                |
| libc             | The C library (information, not a check)                                                        |
| Step 1 TLS       | A TLS handshake on localhost negotiates the hybrid group `X25519MLKEM768`                       |
| Step 1 SSH       | OpenSSH offers the key exchange `mlkem768x25519-sha256`                                         |
| Step 2 TLS       | A TLS handshake on localhost works with an ML-DSA-65 certificate                                |
| Step 2 SSH       | OpenSSH has ML-DSA key types                                                                    |
| curl             | The version of curl and the TLS library it reports                                              |
| Step 1 curl      | `curl --curves X25519MLKEM768` completes a handshake with a server that accepts only that group |

`Yes` = the test ran and the feature works. `-` = the test ran and the feature is not there.
`N/A` = the test could not be made (curl is not installed in the image).

Produced by `./run.sh` (a run of all distributions); see [README.md](README.md).

