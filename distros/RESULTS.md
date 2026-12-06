# Distributions: result of the last run

Run on 2026-12-06 01:22 UTC. Distributions: rhel10 rocky10 alma10 centos10 oracle10 amazon2023 photon5 azure3 sles16 leap16 ubuntu2604 debian13 fedora kali wolfi alpine

All 192 tests passed

| Distribution                             | OpenSSL | OpenSSH | libc       | Step 1 TLS | Step 1 SSH | Step 2 TLS | Step 2 SSH |
|:-----------------------------------------|:--------|:--------|:-----------|:-----------|:-----------|:-----------|:-----------|
| Red Hat Enterprise Linux 10.3 (Coughlan) | 3.5.9   | 9.9p1   | glibc 2.39 | yes        | yes        | yes        | no         |
| Rocky Linux 10.3 (Red Quartz)            | 3.5.9   | 9.9p1   | glibc 2.39 | yes        | yes        | yes        | no         |
| AlmaLinux 10.3 (Mauve Lion)              | 3.5.9   | 9.9p1   | glibc 2.39 | yes        | yes        | yes        | no         |
| CentOS Stream 10 (Coughlan)              | 3.5.9   | 9.9p1   | glibc 2.39 | yes        | yes        | yes        | no         |
| Oracle Linux Server 10.3                 | 3.5.9   | 9.9p1   | glibc 2.39 | yes        | yes        | yes        | no         |
| Amazon Linux 2023.12.20261127            | 3.5.8   | 9.9p1   | glibc 2.34 | yes        | yes        | no         | no         |
| VMware Photon OS/Linux                   | 3.5.10  | 10.6p2  | glibc 2.43 | yes        | yes        | yes        | yes        |
| Microsoft Azure Linux 3.0                | 3.3.7   | 9.8p1   | glibc 2.38 | no         | no         | no         | no         |
| SUSE Linux Enterprise Server 16.0        | 3.5.0   | 10.0p2  | glibc 2.40 | yes        | yes        | yes        | no         |
| openSUSE Leap 16.0                       | 3.5.0   | 10.0p2  | glibc 2.40 | yes        | yes        | yes        | no         |
| Ubuntu 26.04.1 LTS                       | 3.5.5   | 10.2p1  | glibc 2.43 | yes        | yes        | yes        | no         |
| Debian GNU/Linux 13 (trixie)             | 3.5.10  | 10.0p2  | glibc 2.41 | yes        | yes        | yes        | no         |
| Fedora Linux 45 (Container Image)        | 4.0.3   | 10.6p1  | glibc 2.44 | yes        | yes        | yes        | yes        |
| Kali GNU/Linux Rolling                   | 3.6.5   | 10.6p2  | glibc 2.43 | yes        | yes        | yes        | yes        |
| Wolfi                                    | 4.0.4   | 10.6p2  | glibc 2.44 | yes        | yes        | yes        | yes        |
| Alpine Linux v3.25                       | 3.5.10  | 10.6p2  | musl 1.2.6 | yes        | yes        | yes        | yes        |

OpenSSL and OpenSSH after updating all packages, with the name the system gives itself.
Step 1 is the hybrid key exchange in TLS and in SSH, step 2 the ML-DSA key types in SSH.
Produced by `./run.sh` (a run of all distributions); see [README.md](README.md).

