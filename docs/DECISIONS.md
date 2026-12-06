# Architecture decisions

Format: `## ADR-NN — Title`, then Context, Options, Decision, Consequences.

## ADR-00 — Own pipeline instead of WatchDrip+

- **Context:** the WatchDrip+ author stated on 1 October 2025 that the Smart Band 9 Pro is not supported. The Android app and the band app must share the same package name and signing key, and WatchDrip's key is not public.
- **Decision:** build our own companion app, band app and watchface, starting from the open code of [Watchdrip-Xiaomi](https://github.com/miguelavh/Watchdrip-Xiaomi).
- **Consequences:** we own a signing key; reusing Watchdrip-Xiaomi code needs its author's permission (the repository has no license file).
