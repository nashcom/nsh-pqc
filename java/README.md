# Java: what do the runtimes offer?

Java programs often bring their own runtime and their own crypto providers, so an operating system
with a current **OpenSSL** does not make a Java application post-quantum ready. The runtime decides.

## Is Java ready? The short version

| Step                                           | What a Java client can do today                                                                                            |
|:-----------------------------------------------|:---------------------------------------------------------------------------------------------------------------------------|
| Step 1: hybrid key exchange (`X25519MLKEM768`) | Yes in OpenJDK 25.0.5.1 and IBM Semeru 17, 21, 25 and 27. No in OpenJDK 21 and 17, and no in the Java of Domino 14.5.1 FP1 |
| Step 2: ML-DSA certificates in TLS             | No, in none of the 43 runtimes tested (the TLS of the JDK itself)                                                          |

Step 1 protects recorded traffic from being decrypted later and is the urgent one. Step 2 can wait.

## For a Domino administrator

| Java                                                     | Hybrid TLS key exchange (`X25519MLKEM768`) |
|:---------------------------------------------------------|:-------------------------------------------|
| Java in the Domino 14.5.1 FP1 container (Semeru 21.0.11) | No, default and forced                     |
| IBM Semeru 21.0.13 (a newer JVM)                         | Yes, by default                            |

- The Java that Domino ships decides what Domino's own Java code can do, not the OpenSSL of the operating system.
- The answer is tied to the exact JVM version. A newer Semeru JVM has the hybrid group, so a Domino release or
  fix pack that brings a newer JVM can change the row. Domino 14.5.1 FP2 is the next one to measure
  (`./run.sh domino`).
- The ML-KEM and ML-DSA classes exist in the Java API, so a program can use them directly; only TLS does not use them yet.
- Everything below this section is the comparison: other Semeru versions, the OpenJDK of the Linux distributions, and
  what the vendors say about backports. You do not need it to read the Domino row.

## Files

| File                     | What it is                                                           |
|:-------------------------|:---------------------------------------------------------------------|
| [RESULTS.md](RESULTS.md) | What the runtimes offer, measured in the lab (written by `./run.sh`) |
| [ROADMAP.md](ROADMAP.md) | What the vendors say about backports, with sources (written by hand) |

## Quick start

```bash
./run.sh
```

This tests every runtime in [runtimes.list](runtimes.list), one after the other, and writes
[RESULTS.md](RESULTS.md). It takes a long time: each runtime is a container that is pulled, updated
and tested. Nothing is installed on your machine; the containers are removed when they end.

To test one runtime or a few, name them. The names are the first field of each line in
[runtimes.list](runtimes.list):

```bash
./run.sh semeru25
./run.sh ubuntu2604-21 rhel10-25
```

A run with named runtimes does not touch RESULTS.md, because a table with a few rows would replace the full one.
`./run.sh down` stops the test server if a run was interrupted.

| What happens in a run          | Where                                                                          |
|:-------------------------------|:-------------------------------------------------------------------------------|
| A test server starts (NGINX)   | A container on the network `pqc-lab`, three ports, nothing published           |
| A container of the runtime     | Image pulled, packages updated, the JDK installed if it is a package           |
| Four TLS scenarios and the API | `TestTLS.java`, `TestSig.java`, `TestKEM.java`, started from source            |
| One table row                  | `Yes`, `-`, `N/A` or `ERROR`; `[ PASSED ]` or `[ FAILED ]` for the test itself |

## Test the Java on your own machine

```bash
./local.sh
./local.sh -java /opt/myjava
```

This tests the Java that is installed on your computer (the `java` in the PATH, `JAVA_HOME`, or the
one you name with `-java`, a command or a Java home directory), because that is the one your
application uses. Nothing is pulled or updated: you measure what you have. It needs a JDK 17 or later
(the programs start from source files) and Docker for the test server only. The test server listens on
127.0.0.1 and is removed at the end (`./local.sh down` if a run was interrupted). The result is one table
row; RESULTS.md is not touched. On Windows only by hand: start the programs in this directory with
`java TestTLS.java` against a server of your own; the lab itself stays on Linux.

To add a runtime, add a line to [runtimes.list](runtimes.list). The fields are
`id|title|image|package manager|JDK package|java command|directory`; the lines in the file show each kind.
The `domino` line uses the local image `hclcom/domino:latest`, which is not pulled (an own build); remove the line if you do not have it.
Needs Docker (Linux, WSL or macOS), as for the other areas.

The table below is based on upstream documentation, checked on 2026-12-06. It was not tested in
this form: the measured results are in RESULTS.md.

## What upstream says

| Software | Step 1: TLS key exchange                  | Step 2: signatures and authentication                    |
|:---------|:------------------------------------------|:---------------------------------------------------------|
| **Java** | Hybrid TLS 1.3 groups in JDK 27 (JEP 527) | ML-DSA API since JDK 24 (JEP 497); TLS use not confirmed |

How to check: `-Djdk.tls.namedGroups` lists the groups a program may use. Let the program connect
to a server that shows the negotiated group, such as the `nginx` of the [https](../https) lab,
and look for `X25519MLKEM768`.

Sources: [JEP 527](https://openjdk.org/jeps/527), [JEP 497](https://openjdk.org/jeps/497).

## What the lab measured (2026-12-06)

The full table is in [RESULTS.md](RESULTS.md): 43 runtimes (5 with the OpenJ9 VM, 38 with HotSpot), every one
after all packages of its container were updated. Each result is a real TLS handshake or a real API call.
The server reports the negotiated group, so a `Yes` is not only the client's word.

| Finding                                            | Measured                                                                                      |
|:---------------------------------------------------|:----------------------------------------------------------------------------------------------|
| Hybrid TLS key exchange, IBM Semeru                | `Yes` in 17.0.21, 21.0.13, 25.0.5 and 27.0.1, default and forced                              |
| Hybrid TLS key exchange, Java of Domino 14.5.1 FP1 | `-`: Semeru 21.0.11 is older than the first Semeru with it (somewhere up to 21.0.13)          |
| Hybrid TLS key exchange, OpenJDK 25                | `Yes` in 25.0.5.1 on 14 of 15 systems; `-` on CentOS Stream 10 (25.0.4.1, behind RHEL)        |
| Hybrid TLS key exchange, OpenJDK 21 and 17         | `-` on all 23 systems                                                                         |
| ML-KEM and ML-DSA API, OpenJDK 21                  | `Yes` in 21.0.13.1 on 14 of 15 systems; `-` on CentOS Stream 10 (21.0.12.1)                   |
| ML-DSA API, OpenJDK 17                             | `Yes` on all 8 systems (the KEM API does not exist before Java 21)                            |
| ML-DSA in TLS                                      | `-` on all 43: the client offers no ML-DSA signature scheme and refuses an ML-DSA certificate |

## What it means

- **The runtime decides, not the operating system.** Ubuntu 26.04, RHEL 10 and Wolfi all have a current OpenSSL,
  and their OpenJDK 21 still has no hybrid group. A Java application is ready when its Java is ready.
- **Java 25 is the line to be on.** OpenJDK 25.0.5.1 has the hybrid key exchange by default with no configuration,
  the same on Debian, Ubuntu, the Red Hat family, SUSE, Alpine, Amazon Corretto, Azure and Wolfi. It is a patch-level
  question: a system on 25.0.4 (CentOS Stream 10) does not have it yet.
- **Java 21 and 17 have the API, not the TLS group.** 21.0.13.1 brought the ML-KEM and ML-DSA classes (17.0.21.1: ML-DSA),
  so a program can use them. The TLS stack does not use them yet.
- **IBM Semeru is ahead of OpenJDK on 21 and 17.** Semeru 17.0.21 and 21.0.13 negotiate the hybrid group by default.
  The OpenJDK of every distribution tested does not.
- **For HCL Domino:** the Java in Domino 14.5.1 FP1 is Semeru 21.0.11 and does not have it. A newer Semeru JVM does,
  so a Domino fix pack that brings one changes the answer. FP2 is the next one to measure.
- **ML-DSA in TLS is not offered by any Java tested**, on any version, so certificates with ML-DSA cannot be used by
  Java clients today.

## What this means for the rollout

Being ready means not being the blocker: the server side can offer the new algorithms, and the Java clients decide
when they can be required.

| Server setup (the lab's test server)                    | What happens with a Java client                                                                                                                                            |
|:--------------------------------------------------------|:---------------------------------------------------------------------------------------------------------------------------------------------------------------------------|
| Hybrid group offered next to classic groups (port 8443) | Works for every Java. It uses the hybrid group in OpenJDK 25.0.5.1 and Semeru, and falls back to a classic group in OpenJDK 21 and 17 and in the Java of Domino 14.5.1 FP1 |
| Hybrid group required (port 8444)                       | Fails for OpenJDK 21 and 17 and for the Java of Domino 14.5.1 FP1; works for the Java that has the group                                                                   |
| Only an ML-DSA certificate (port 8445)                  | Fails for every Java tested (all 43 runtimes): `handshake_failure`                                                                                                         |

- **Step 1 can be rolled out today, but not enforced** for Java clients on OpenJDK 21 and 17. Oracle plans the group for these
  lines in the first half of 2027 (see the roadmap below).
- **Step 2 cannot be enforced** while Java has no ML-DSA in TLS. The way to roll it out is a server with two certificates,
  ECDSA and ML-DSA, so that a Java client keeps working with the classic one.
- **The date from which a server can require the new algorithms is set by the slowest client.** For Java that is the backport to
  the 21 and 17 lines for step 1, and a step 2 that no vendor has announced.

## Measured against the vendor plans

The plans are in [ROADMAP.md](ROADMAP.md). The one with dates is Oracle's (blog of 2026-08-06):

| Oracle plan                                  | Measured in OpenJDK                                                          |
|:---------------------------------------------|:-----------------------------------------------------------------------------|
| ML-KEM/ML-DSA in JDK 21 and 17: October 2026 | Yes: 21.0.13.1 and 17.0.21.1 have the API (CentOS Stream 21.0.12.1 does not) |
| Hybrid TLS in JDK 25: October 2026 CPU       | Yes: 25.0.5.1 has it by default                                              |
| Hybrid TLS in JDK 21 and 17: first half 2027 | Not yet: all 23 systems show `-`, as planned                                 |
| Hybrid TLS in JDK 11 and 8: second half 2027 | Not measured (no such runtime in the lab)                                    |

IBM, Red Hat, Ubuntu and SUSE: no statement found. Oracle JDK itself is not measured: its registry needs a login.

Back to the [overview](../README.md).
