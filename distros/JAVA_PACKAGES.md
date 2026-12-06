# Distributions: OpenJDK packages

Run on 2026-12-06 12:01 UTC. Distributions: rhel10 ubuntu2604 sles16 leap16 alpine rocky10 alma10 centos10 fedora debian13 photon5 oracle10 amazon2023 azure3 kali wolfi

Completed in 3 minutes and 56 seconds

All 32 tests passed

| Distribution             | OpenJDK 17               | OpenJDK 21                  | OpenJDK 25                 |
|:-------------------------|:-------------------------|:----------------------------|:---------------------------|
| RHEL 10 (UBI)            | -                        | 21.0.13.1.2-1.2.el10        | 25.0.5.1.2-1.1.el10        |
| Ubuntu 26.04 LTS         | 17.0.21.1+2-1~26.04.1    | 21.0.13.1+2-1~26.04.1       | 25.0.5.1+2-1~26.04.1       |
| SLES 16 (BCI)            | 17.0.21.1-160000.1.1     | 21.0.13.1-160000.1.1        | 25.0.5.1-160000.1.1        |
| openSUSE Leap 16         | 17.0.21.1-160000.1.1     | 21.0.13.1-160000.1.1        | 25.0.5.1-160000.1.1        |
| Alpine (the labs)        | 17.0.21.1_p2-r0          | 21.0.13.1_p2-r0             | 25.0.5.1_p2-r1             |
| Rocky Linux 10           | -                        | 21.0.13.1.2-1.2.el10        | 25.0.5.1.2-1.1.el10        |
| AlmaLinux 10             | -                        | 21.0.13.1.2-1.2.el10.alma.1 | 25.0.5.1.2-1.1.el10.alma.1 |
| CentOS Stream 10         | -                        | 21.0.12.1.1-2.1.el10        | 25.0.4.1.1-2.1.el10        |
| Fedora (current release) | -                        | -                           | 25.0.5.1.2-1.1.fc45        |
| Debian 13                | -                        | 21.0.13.1+2-1~deb13u1       | 25.0.5.1+2-1~deb13u1       |
| Photon OS 5              | 17.0.21.1-1.ph5          | 21.0.13.1-1.ph5             | 25.0.5.1-1.ph5             |
| Oracle Linux 10          | -                        | 21.0.13.1.2-1.2.0.1.el10    | 25.0.5.1.2-1.1.0.1.el10    |
| Amazon Linux 2023        | 17.0.21.1.2-1.amzn2023.1 | 21.0.13.1.2-1.amzn2023.1    | 25.0.5.1.2-1.amzn2023.1    |
| Azure Linux 3.0          | 17.0.21.1-2              | 21.0.13.1-2                 | 25.0.5.1-2                 |
| Kali Linux (rolling)     | -                        | 21.0.13.1+2-1               | 25.0.5.1+2-1               |
| Wolfi (rolling)          | 17.0.21.1-r2             | 21.0.13.1-r2                | 25.0.5.1-r3                |

## Legend

| Column                             | Meaning                                                                                                                 |
|:-----------------------------------|:------------------------------------------------------------------------------------------------------------------------|
| Distribution                       | The system image the package lists were read from                                                                       |
| OpenJDK 17, OpenJDK 21, OpenJDK 25 | The version of the OpenJDK package in the repositories the image is configured with, after refreshing the package lists |

`-` = the distribution has no such package. `ERROR` = the query failed.
Nothing was installed. A package that is available says nothing about post-quantum features: see [java](../java).

Produced by `./java_packages.sh` (a run of all distributions); see [README.md](README.md).

