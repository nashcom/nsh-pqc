# Windows: what is available

Windows cannot be tested like the Linux distributions in this directory: there is no container image
to start and no package manager to ask. This page states the versions by hand.
It is not a result of the lab. The state is from 2026-12-06; check the sources before you rely on it.

## Overview

| Software                             | Step 1: key exchange                          | Step 2: ML-DSA keys in OpenSSH       |
|:-------------------------------------|:----------------------------------------------|:-------------------------------------|
| **Windows OpenSSH** (built in)       | Version to be added (see "Check your own")    | No                                   |
| **Win32-OpenSSH** (GitHub)           | `mlkem768x25519-sha256` in 10.0.0.0p2 Preview | No: 10.0 is older than 10.6          |
| **Git for Windows** 2.56.1.windows.2 | `mlkem768x25519-sha256` in OpenSSH 10.6p2     | Yes: `ssh-mldsa44-ed25519`           |
| **Schannel** (Windows TLS)           | Hybrid ML-KEM groups with a Windows update    | Not applicable                       |

- **Step 2 on Windows comes with Git for Windows today.** In the Linux run the ML-DSA key types appeared with OpenSSH 10.6.
  Git for Windows 2.56.1.windows.2 ships OpenSSH 10.6p2 with OpenSSL 4.1.0 and lists `ssh-mldsa44-ed25519` (`ssh -Q key`).
  It lists both hybrid key exchanges (`mlkem768x25519-sha256`, `mlkem768nistp256-sha256`), uses `mlkem768x25519-sha256` by default,
  and lists `ssh-mldsa44-ed25519` as a key and signature type (`ssh -Q sig`). This is what the client lists; no login was tested.
  The `ssh` in Git Bash is its own copy, not the one in PowerShell, so the two can show different versions.
  The newest Win32-OpenSSH found is based on 10.0, so it has no step 2.

- **Win32-OpenSSH** is the Windows port of OpenSSH. Releases are on GitHub:
  [PowerShell/Win32-OpenSSH releases](https://github.com/powershell/win32-openssh/releases).
  The newest release found, `10.0.0.0p2-Preview`, is marked as a preview, not production-ready.
  It is upstream 10.0p2 with the hybrid key exchange `mlkem768x25519-sha256`.

- **Schannel** is the TLS stack of Windows, and it is not OpenSSL. Microsoft's
  [Windows TLS 1.3 and post-quantum FAQ](https://techcommunity.microsoft.com/blog/post-quantum-crypto-tech-blog/windows-tls-1-3-and-post-quantum-crypto-faq/4556389)
  lists the hybrid ML-KEM key exchange for Windows 11 with the updates KB5089573 (24H2 and 25H2) and KB5095091 (26H1).

## Check your own

In a command window on Windows:

```
ssh -V
ssh -Q kex
ssh -Q key
```

Step 1 is there if `ssh -Q kex` lists `mlkem768x25519-sha256`.
Step 2 is there if `ssh -Q key` lists a key type with `mldsa` in its name (for example `ssh-mldsa44-ed25519`).
That is how the Linux table of the lab is made.

Back to the [distributions](README.md).
