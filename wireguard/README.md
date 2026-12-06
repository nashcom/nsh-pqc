# WireGuard: protection today with a pre-shared key

This is an assessment, not a measurement: there is no `run.sh` here and no result table from a test.
It describes what WireGuard offers against harvest now, decrypt later with the software you
already run. The two sources are the [protocol description](https://www.wireguard.com/protocol/)
and the [technical whitepaper](https://www.wireguard.com/papers/wireguard.pdf).

## The short version

| Configuration        | Step 1: confidentiality                                       | Step 2: peer authentication                                        |
|:---------------------|:--------------------------------------------------------------|:-------------------------------------------------------------------|
| WireGuard            | Classic key exchange: recorded traffic can be decrypted later | Classic static keys                                                |
| WireGuard with a PSK | Protected by a symmetric secret an attacker does not have     | Classic identity, plus a symmetric secret needed to set up a tunnel |

WireGuard has no ML-KEM and no ML-DSA. With a securely distributed pre-shared key (PSK) step 1 is
covered anyway, with a symmetric secret instead of a new public-key algorithm. The PSK also helps
against peer impersonation when a tunnel is set up: without it an attacker cannot derive the session keys,
even with the classic keys broken. The identities themselves, the static Curve25519 keys, stay classic.

## What WireGuard uses

| Purpose                          | Algorithm            | Quantum-resistant?                        |
|:---------------------------------|:---------------------|:------------------------------------------|
| Handshake (Noise_IKpsk2)         | Curve25519           | No                                        |
| Peer identity (static keys)      | Curve25519           | No                                        |
| Encryption of the traffic        | ChaCha20-Poly1305    | Yes, with 256-bit keys                    |
| Hashing, key derivation          | BLAKE2s              | Yes                                       |
| Optional pre-shared key          | 256-bit random value | Yes, if it stays secret                   |

There is no choice of algorithms. WireGuard always uses exactly these, automatically, in every
version and on every system: Curve25519, ChaCha20-Poly1305 and BLAKE2s. Nothing to enable, select
or configure, and no way to switch one off or replace it. The PSK is the only setting that matters here.

The PSK is mixed into the key derivation of the handshake, next to the Curve25519 results.
An attacker who can break Curve25519 later, but does not know the PSK, cannot derive the session keys
of the recorded traffic. That is the whole effect, and it is enough for step 1.

## What the PSK does not do

- It is **not ML-KEM** and not a hybrid public-key exchange. It is a shared symmetric secret.
- It does **not replace the classic identity**. The static Curve25519 keys stay classic, there is no
  post-quantum signature. What the PSK adds is a second, symmetric barrier: an attacker who can break
  the classic keys still needs the PSK to get a working tunnel, as long as it stays secret.
- It does not make everything about the handshake secret: the identity of the peers and the metadata of
  the handshake are not claimed to be quantum-resistant.
- It is only as good as its handling: a PSK that leaks is worth nothing, and for recorded traffic a
  leak later undoes the protection if Curve25519 can then be broken as well.

## What to do

Make a random PSK for each pair of peers:

```sh
umask 077
wg genpsk > peer.psk
```

Put the same value into the `[Peer]` section of both ends:

```ini
[Peer]
PublicKey = <public key of the other end>
PresharedKey = <content of peer.psk>
AllowedIPs = 10.0.0.2/32
```

Or on a running interface:

```sh
wg set wg0 peer <peer-public-key> preshared-key peer.psk
```

| Rule                                     | Why                                                                              |
|:-----------------------------------------|:---------------------------------------------------------------------------------|
| One PSK for each pair of peers           | One shared value for a whole fleet means one leak exposes all of it              |
| Random, from `wg genpsk`                 | Never derived from a password                                                    |
| Hand it over on a protected path         | A classic encrypted channel can be recorded and decrypted later, defeating the purpose |
| Not in Git, not in logs, not in tickets  | It is a secret like a private key                                                |
| Protect configs and backups              | `wg0.conf` and the provisioning system now hold two kinds of secrets             |
| Plan rotation and revocation             | The normal rekeying of sessions does not change the configured PSK               |

No minimum WireGuard version is needed: the PSK is part of the protocol. Check that both ends have it
configured, because a mismatch only shows as a tunnel that does not come up.

## When a static PSK is not enough

A fixed PSK has to be distributed and rotated by hand, which does not scale to many peers.
Projects exist that add a post-quantum key exchange next to WireGuard and put its result in as the PSK,
with automatic rotation. Rosenpass is the best known; some VPN providers do the same with ML-KEM in their own clients.
This repository did not test any of them. Look at the current state of each project before you rely on it.

## A post-quantum WireGuard 2.0

Jason Donenfeld, the lead developer, wrote to the WireGuard mailing list on 2026-12-02 that he has
started exploratory work on a post-quantum successor, called WireGuard v2 in the press. It is early:

As reported, there is no design, no draft specification and no release date.
Everything here that depends on it is open. The news coverage ([Neowin](https://www.neowin.net/news/wireguards-creator-is-already-working-on-a-post-quantum-v2/),
[VPNCompare](https://www.vpncompare.co.uk/wireguard-v2-nsa-post-quantum-encryption/)) is secondary: the
mailing list post itself is not linked here yet, and should replace these links once it is.

Do not wait for it: the PSK works today, and a v2 would take years to reach your peers.

## In this repository

The same message as everywhere else: protect confidentiality today, with what exists, and prepare the trust side for later.
WireGuard is an example where an administrator can do step 1 right now with a setting that has been in the protocol from the start,
and get an extra defense against impersonation as well. This works best where you control both ends and can hand out one PSK per peer.
A post-quantum identity and key exchange depend on the project: the protocol has neither today.

See the [main README](../README.md) for the state of the other protocols.
