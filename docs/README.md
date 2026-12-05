# Documentation

The same order as the [main README](../README.md): first the technology and the challenge, then
the recommendations, and finally the lab.

## 1. The technology and the challenge

| Page                           | What it explains                                                   |
|:-------------------------------|:-------------------------------------------------------------------|
| [background.md](background.md) | Why post-quantum, what replaces RSA and elliptic curves, 4 first steps |
| [two-steps.md](two-steps.md)   | The two steps: key exchange first, then new keys and certificates  |
| [smime.md](smime.md)           | S/MIME: the hardest case, because most certificates are RSA        |
| [public-ca.md](public-ca.md)   | Public CAs: why none issue post-quantum certificates yet, the MTC path |

Read `background.md` first if the terms are new, then `two-steps.md`: it explains why the second
step is so much harder than the first, protocol by protocol.

## 2. Recommendations

The state per protocol and what to do first is in the main README:
[State and recommendations](../README.md#2-state-and-recommendations).

## 3. The lab

Every claim in the pages above can be tried in the lab: small container demos for
[https](../https), [acme](../acme), [smtp](../smtp), [openssh](../openssh) and
[smime](../smime). Start with the
[Quick start](../README.md#quick-start). Each demo prints a header for every step that says what
happens and what to look for.
