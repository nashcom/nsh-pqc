# Java: what the vendors say about post-quantum backports

This page states by hand what the sources of each Java runtime say about post-quantum features and
about bringing them to older releases. It is not a result of the lab: the measured results are in
[RESULTS.md](RESULTS.md). The state is from 2026-12-06; dates in a roadmap move, so check the sources
before you rely on them.

Only statements that were read on the source page are in here. "No statement found" means the
pages named in the row were searched and say nothing about it, not that the vendor has no plan.

## Overview

| Source                      | Hybrid key exchange in TLS (step 1)      | ML-KEM and ML-DSA in the API             | Statement found |
|:----------------------------|:-----------------------------------------|:-----------------------------------------|:----------------|
| **OpenJDK** (upstream)      | JDK 27 (JEP 527)                         | JDK 24 (JEP 496, JEP 497)                | Yes             |
| **Oracle JDK**              | JDK 25: Oct 2026, JDK 21 and 17: H1 2027 | JDK 21 and 17: Oct 2026                  | Yes             |
| **IBM Semeru**              | No statement found                       | No statement found for the open editions | No              |
| **Red Hat** (RHEL, UBI)     | No statement found                       | No statement found                       | No              |
| **Ubuntu, SUSE and others** | No statement found                       | No statement found                       | No              |

## OpenJDK: the upstream

OpenJDK is the common source of all the runtimes in the lab. The features arrive in new releases first:

| Feature                                        | First in | Source                                  |
|:-----------------------------------------------|:---------|:----------------------------------------|
| Key encapsulation API (`javax.crypto.KEM`)     | JDK 21   | [JEP 452](https://openjdk.org/jeps/452) |
| ML-KEM                                         | JDK 24   | [JEP 496](https://openjdk.org/jeps/496) |
| ML-DSA                                         | JDK 24   | [JEP 497](https://openjdk.org/jeps/497) |
| Hybrid key exchange for TLS 1.3                | JDK 27   | [JEP 527](https://openjdk.org/jeps/527) |
| ML-DSA signature schemes in TLS (certificates) | none     | no JEP found, 2026-12-06                |

- **JEP 527** adds the hybrid groups `X25519MLKEM768`, `SecP256r1MLKEM768` and `SecP384r1MLKEM1024`.
  `X25519MLKEM768` is on by default and comes first in the list. The other two are not on by default.
  Applications that use the `javax.net.ssl` classes get it without a code change
  ([inside.java: JEP 527](https://inside.java/2026/02/17/tls-post-quantum-hybrid-key-exchange/)).
- **ML-DSA in TLS** (ML-DSA certificates, signature schemes in the handshake) is not part of JEP 527. No JEP and no
  vendor statement about it was found (2026-12-06; the JDK mailing lists and open JEP drafts were not searched, so this
  means "none found", not "none planned"). The lab measures it separately: it is `-` on all 43 runtimes.
- The KEM API of JDK 21 was later added to Java SE 17 in a maintenance release
  ([Oracle's post](https://blogs.oracle.com/java/post-quantum-cryptography-in-long-term-support-jdk-releases)).

## Oracle JDK

Oracle published a plan to bring the features to its supported long-term support releases
([Post-Quantum Cryptography in Long-Term Support JDK Releases](https://blogs.oracle.com/java/post-quantum-cryptography-in-long-term-support-jdk-releases),
6 August 2026, based on the July 2026 update of the
[Java Crypto Roadmap](https://www.java.com/cryptoroadmap)):

| Capability                                     | First in | JDK 25                   |
|:-----------------------------------------------|:---------|:-------------------------|
| ML-KEM (JEP 496) and ML-DSA (JEP 497)          | JDK 24   | Included                 |
| Hybrid key exchange for TLS 1.3 (JEP 527)      | JDK 27   | Oct 2026                 |
| ML-DSA signature schemes in TLS (certificates) | none     | no JEP found, 2026-12-06 |

- "Oct 2026" is the Critical Patch Update of that month. Oracle calls the dates expected, not promised.
- Oracle says applications that use Java's TLS stack get the benefit by updating and by configuration changes,
  and that the platform enables post-quantum cryptography but does not force it.
- Not checked: whether the October 2026 update shipped as planned. The Oracle registry did not allow
  an anonymous pull of the JDK image, so no Oracle JDK is in the measured results yet.

## IBM Semeru

IBM Semeru Runtimes are OpenJDK class libraries with the OpenJ9 VM and IBM's own crypto providers.
IBM keeps its own fix lists and release schedule
([release notes](https://www.ibm.com/support/pages/semeru-runtimes-release-notes),
[security guide](https://www.ibm.com/support/pages/semeru-runtimes-security-guide)).

- **Found:** IBM documents post-quantum algorithms (ML-KEM, ML-DSA) in its z/OS crypto provider
  IBMJCECCA from Semeru 17.0.15.0
  ([IBM documentation](https://www.ibm.com/docs/en/SSA3RN_17.0/com.ibm.java.security.component.17.doc/zsecurity-component/ibmjcecca_pqc.html)).
  That is a provider for IBM Z, not the TLS key exchange of the open editions on Linux.
- **Not found:** a statement about hybrid TLS key exchange or a backport schedule for the open
  editions. The fix list of [Semeru 25 (25.0.5.0)](https://www.ibm.com/support/pages/semeru-runtimes-fixes-version-25)
  has no entry about it. What the Semeru images offer today is in the measured results.

## Linux distributions

The OpenJDK packages of the distributions follow the OpenJDK update releases of their version
(17, 21, 25) and add their own patches. Which packages and versions each distribution has is in
[JAVA_PACKAGES.md](../distros/JAVA_PACKAGES.md).

- **Red Hat:** its post-quantum pages for RHEL 10 name OpenSSL, GnuTLS, NSS and Go
  ([Post-Quantum Cryptography in RHEL 10.1](https://www.redhat.com/en/blog/whats-new-post-quantum-cryptography-rhel-101)).
  No statement about Java was found there, and none in the release notes of Red Hat build of OpenJDK 21
  that were searched.
- **Ubuntu, SUSE, Debian, Amazon Linux and the others:** no statement found.

Because a package can carry a backport under an old version number, the measured result of the
package is what counts, not the version.

Back to [java](README.md).

