# Java: result of the last run

Run on 2026-12-06 10:20 UTC. Runtimes: semeru17 semeru21 semeru25 semeru27 domino ubuntu2604-17 ubuntu2604-21 ubuntu2604-25 debian13-21 debian13-25 kali-21 kali-25 rhel10-21 rhel10-25 rocky10-21 rocky10-25 alma10-21 alma10-25 centos10-21 centos10-25 oracle10-21 oracle10-25 fedora-25 amazon2023-17 amazon2023-21 amazon2023-25 sles16-17 sles16-21 sles16-25 leap16-17 leap16-21 leap16-25 azure3-17 azure3-21 azure3-25 photon5-17 photon5-21 alpine-17 alpine-21 alpine-25 wolfi-17 wolfi-21 wolfi-25

All 373 tests passed

The three Wolfi rows come from a separate run of `./run.sh wolfi-17 wolfi-21 wolfi-25` on the same day (the first run could not find `java` in the Wolfi image: the path is now in runtimes.list). The totals are the sum of both runs.

## OpenJ9 VM: IBM Semeru and the Java of HCL Domino

| Runtime                | Java              | JVM               | Default hybrid | Forced hybrid | ML-DSA TLS | ML-KEM API | ML-DSA API |
|:-----------------------|:------------------|:------------------|:---------------|:--------------|:-----------|:-----------|:-----------|
| IBM Semeru 17          | 17.0.21.0.3+1     | Eclipse OpenJ9 VM | Yes            | Yes           | -          | N/A        | Yes        |
| HCL Domino (container) | 21.0.11+10-LTS    | Eclipse OpenJ9 VM | -              | -             | -          | Yes        | Yes        |
| IBM Semeru 21          | 21.0.13.0.3+1-LTS | Eclipse OpenJ9 VM | Yes            | Yes           | -          | Yes        | Yes        |
| IBM Semeru 25          | 25.0.5.0.3+1-LTS  | Eclipse OpenJ9 VM | Yes            | Yes           | -          | Yes        | Yes        |
| IBM Semeru 27          | 27.0.1.0.3+1      | Eclipse OpenJ9 VM | Yes            | Yes           | -          | Yes        | Yes        |

## HotSpot VM, Java 25: the OpenJDK of the distributions and Oracle JDK

| Runtime                       | Java                        | JVM                      | Default hybrid | Forced hybrid | ML-DSA TLS | ML-KEM API | ML-DSA API |
|:------------------------------|:----------------------------|:-------------------------|:---------------|:--------------|:-----------|:-----------|:-----------|
| AlmaLinux 10 OpenJDK 25       | 25.0.5.1+2-LTS              | OpenJDK 64-Bit Server VM | Yes            | Yes           | -          | Yes        | Yes        |
| Alpine OpenJDK 25             | 25.0.5.1+2-alpine-r1        | OpenJDK 64-Bit Server VM | Yes            | Yes           | -          | Yes        | Yes        |
| Amazon Linux 2023 Corretto 25 | 25.0.5.1+2-LTS              | OpenJDK 64-Bit Server VM | Yes            | Yes           | -          | Yes        | Yes        |
| Azure Linux 3.0 OpenJDK 25    | 25.0.5.1+2-LTS              | OpenJDK 64-Bit Server VM | Yes            | Yes           | -          | Yes        | Yes        |
| CentOS Stream 10 OpenJDK 25   | 25.0.4.1+1-LTS              | OpenJDK 64-Bit Server VM | -              | -             | -          | Yes        | Yes        |
| Debian 13 OpenJDK 25          | 25.0.5.1+2-1-deb13u1-Debian | OpenJDK 64-Bit Server VM | Yes            | Yes           | -          | Yes        | Yes        |
| Fedora OpenJDK 25             | 25.0.5.1+2                  | OpenJDK 64-Bit Server VM | Yes            | Yes           | -          | Yes        | Yes        |
| Kali Linux OpenJDK 25         | 25.0.5.1+2-1-Debian         | OpenJDK 64-Bit Server VM | Yes            | Yes           | -          | Yes        | Yes        |
| Oracle Linux 10 OpenJDK 25    | 25.0.5.1+2-LTS              | OpenJDK 64-Bit Server VM | Yes            | Yes           | -          | Yes        | Yes        |
| RHEL 10 (UBI) OpenJDK 25      | 25.0.5.1+2-LTS              | OpenJDK 64-Bit Server VM | Yes            | Yes           | -          | Yes        | Yes        |
| Rocky Linux 10 OpenJDK 25     | 25.0.5.1+2-LTS              | OpenJDK 64-Bit Server VM | Yes            | Yes           | -          | Yes        | Yes        |
| SLES 16 (BCI) OpenJDK 25      | 25.0.5.1+2-suse-01600-x8664 | OpenJDK 64-Bit Server VM | Yes            | Yes           | -          | Yes        | Yes        |
| Ubuntu 26.04 OpenJDK 25       | 25.0.5.1+2-1-26.04.1-Ubuntu | OpenJDK 64-Bit Server VM | Yes            | Yes           | -          | Yes        | Yes        |
| Wolfi OpenJDK 25              | 25.0.5.1+-wolfi-r3          | OpenJDK 64-Bit Server VM | Yes            | Yes           | -          | Yes        | Yes        |
| openSUSE Leap 16 OpenJDK 25   | 25.0.5.1+2-suse-01600-x8664 | OpenJDK 64-Bit Server VM | Yes            | Yes           | -          | Yes        | Yes        |

## HotSpot VM, Java 21: the OpenJDK of the distributions and Oracle JDK

| Runtime                       | Java                                                  | JVM                      | Default hybrid | Forced hybrid | ML-DSA TLS | ML-KEM API | ML-DSA API |
|:------------------------------|:------------------------------------------------------|:-------------------------|:---------------|:--------------|:-----------|:-----------|:-----------|
| AlmaLinux 10 OpenJDK 21       | 21.0.13.1+2-LTS                                       | OpenJDK 64-Bit Server VM | -              | -             | -          | Yes        | Yes        |
| Alpine OpenJDK 21             | 21.0.13.1+2-alpine-r0                                 | OpenJDK 64-Bit Server VM | -              | -             | -          | Yes        | Yes        |
| Amazon Linux 2023 Corretto 21 | 21.0.13.1+2-LTS                                       | OpenJDK 64-Bit Server VM | -              | -             | -          | Yes        | Yes        |
| Azure Linux 3.0 OpenJDK 21    | 21.0.13.1+2-LTS                                       | OpenJDK 64-Bit Server VM | -              | -             | -          | Yes        | Yes        |
| CentOS Stream 10 OpenJDK 21   | 21.0.12.1+1-LTS                                       | OpenJDK 64-Bit Server VM | -              | -             | -          | -          | -          |
| Debian 13 OpenJDK 21          | 21.0.13.1+2-1-deb13u1-Debian                          | OpenJDK 64-Bit Server VM | -              | -             | -          | Yes        | Yes        |
| Kali Linux OpenJDK 21         | 21.0.13.1+2-1-Debian                                  | OpenJDK 64-Bit Server VM | -              | -             | -          | Yes        | Yes        |
| Oracle Linux 10 OpenJDK 21    | 21.0.13.1+2-LTS                                       | OpenJDK 64-Bit Server VM | -              | -             | -          | Yes        | Yes        |
| Photon OS 5 OpenJDK 21        | 21.0.13.1-internal-adhoc.root.jdk21u-jdk-21.0.13.1-ga | OpenJDK 64-Bit Server VM | -              | -             | -          | Yes        | Yes        |
| RHEL 10 (UBI) OpenJDK 21      | 21.0.13.1+2-LTS                                       | OpenJDK 64-Bit Server VM | -              | -             | -          | Yes        | Yes        |
| Rocky Linux 10 OpenJDK 21     | 21.0.13.1+2-LTS                                       | OpenJDK 64-Bit Server VM | -              | -             | -          | Yes        | Yes        |
| SLES 16 (BCI) OpenJDK 21      | 21.0.13.1+2-suse-01600-x8664                          | OpenJDK 64-Bit Server VM | -              | -             | -          | Yes        | Yes        |
| Ubuntu 26.04 OpenJDK 21       | 21.0.13.1+2-1-26.04.1-Ubuntu                          | OpenJDK 64-Bit Server VM | -              | -             | -          | Yes        | Yes        |
| Wolfi OpenJDK 21              | 21.0.13.1+-wolfi-r2                                   | OpenJDK 64-Bit Server VM | -              | -             | -          | Yes        | Yes        |
| openSUSE Leap 16 OpenJDK 21   | 21.0.13.1+2-suse-01600-x8664                          | OpenJDK 64-Bit Server VM | -              | -             | -          | Yes        | Yes        |

## HotSpot VM, Java 17: the OpenJDK of the distributions and Oracle JDK

| Runtime                       | Java                                                    | JVM                      | Default hybrid | Forced hybrid | ML-DSA TLS | ML-KEM API | ML-DSA API |
|:------------------------------|:--------------------------------------------------------|:-------------------------|:---------------|:--------------|:-----------|:-----------|:-----------|
| Alpine OpenJDK 17             | 17.0.21.1+2-alpine-r0                                   | OpenJDK 64-Bit Server VM | -              | -             | -          | N/A        | Yes        |
| Amazon Linux 2023 Corretto 17 | 17.0.21.1+2-LTS                                         | OpenJDK 64-Bit Server VM | -              | -             | -          | N/A        | Yes        |
| Azure Linux 3.0 OpenJDK 17    | 17.0.21.1+2-LTS                                         | OpenJDK 64-Bit Server VM | -              | -             | -          | N/A        | Yes        |
| Photon OS 5 OpenJDK 17        | 17.0.21.1-internal+0-adhoc.root.jdk17u-jdk-17.0.21.1-ga | OpenJDK 64-Bit Server VM | -              | -             | -          | N/A        | Yes        |
| SLES 16 (BCI) OpenJDK 17      | 17.0.21.1+2-suse-01600-x8664                            | OpenJDK 64-Bit Server VM | -              | -             | -          | N/A        | Yes        |
| Ubuntu 26.04 OpenJDK 17       | 17.0.21.1+2-1-26.04.1-Ubuntu                            | OpenJDK 64-Bit Server VM | -              | -             | -          | N/A        | Yes        |
| Wolfi OpenJDK 17              | 17.0.21.1+0-wolfi-r2                                    | OpenJDK 64-Bit Server VM | -              | -             | -          | N/A        | Yes        |
| openSUSE Leap 16 OpenJDK 17   | 17.0.21.1+2-suse-01600-x8664                            | OpenJDK 64-Bit Server VM | -              | -             | -          | N/A        | Yes        |

## Legend

| Column         | Meaning                                                                                             |
|:---------------|:----------------------------------------------------------------------------------------------------|
| Default hybrid | Not configured; negotiates `X25519MLKEM768` with a server that offers it                            |
| Forced hybrid  | The same with `-Djdk.tls.namedGroups=X25519MLKEM768`, against a server that accepts only that group |
| ML-DSA TLS     | A verified TLS connection to a server with only an ML-DSA-65 certificate                            |
| ML-KEM API     | The Java class `javax.crypto.KEM` (Java 21 and later), not TLS                                      |
| ML-DSA API     | The Java class `Signature` with ML-DSA-65, not TLS                                                  |

`Yes` = the test ran and the feature works. `-` = the test ran and the feature is not there.
`N/A` = the API does not exist in this Java version.
Every image was pulled and all its packages were updated before the tests.

Produced by `./run.sh` (a run of all runtimes); see [README.md](README.md).

