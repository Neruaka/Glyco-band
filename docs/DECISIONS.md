# Architecture decisions

Format: `## ADR-NN — Title`, then Context, Options, Decision, Consequences.

## ADR-00 — Own pipeline instead of WatchDrip+

- **Context:** the WatchDrip+ author stated on 1 October 2025 that the Smart Band 9 Pro is not supported. The Android app and the band app must share the same package name and signing key, and WatchDrip's key is not public.
- **Decision:** build our own companion app, band app and watchface, starting from the open code of [Watchdrip-Xiaomi](https://github.com/miguelavh/Watchdrip-Xiaomi).
- **Consequences:** we own a signing key; reusing Watchdrip-Xiaomi code needs its author's permission (the repository has no license file).

## ADR-01 — No Watchdrip-Xiaomi code copied until it has a license

- **Context:** Watchdrip-Xiaomi has no license file, so its code is all rights reserved. The repository is already public.
- **Options:** copy and ask later; ask first; write our own code using only what is documented or separately licensed.
- **Decision:** read it for understanding only; write our own Kotlin code. The XMS SDK is used only if research finds a source and terms that allow redistribution, otherwise it stays a local build dependency that is not committed.
- **Consequences:** a little more work on the Android side; no licensing risk in a public repository.

## ADR-02 — Watchface logic built and tested before the gates

- **Context:** gates 2 and 3 need Frederick's hands; the Lua logic (parsing, age, states, ring mapping) does not depend on them.
- **Decision:** start `watchface/src` pure logic with `lua5.4` unit tests during bootstrap.
- **Consequences:** if gate 3 closes (fallback C), the logic ports to the band app in JavaScript; the tests document the expected behaviour.

## ADR-03 — Releases are signed on the local machine first

- **Context:** the release workflow can sign the APK and RPK from repository secrets, but that means uploading the signing keys to GitHub, a decision only the owner can take.
- **Decision:** until the owner decides, release artifacts are built and signed locally with `scripts/` and uploaded with `gh release`; the CI release workflow stays in place and skips signing when the secrets are absent.
- **Consequences:** no key leaves the machine; releases need this machine. Revisit at v1.0.0.

## ADR-04 — Watchface spec clarifications

- **Context:** the asset work raised four open points in the Orbit spec.
- **Decision:**
  1. The ring anchors at 0.15 and 0.65 follow the low and high settings, so the target band always covers the same arc and the static ring layer never needs regenerating (matches `watchface/src/glyco.lua`).
  2. The stale strike-through is as wide as the value text plus 16 px, at least 140 px.
  3. AOD shows only the time, the value and the arrow, as the spec says; no date, no delta.
  4. The battery icon uses 20 % steps; the text gives the exact value.
- **Consequences:** the designer records these in `docs/design/watchface.md`.
