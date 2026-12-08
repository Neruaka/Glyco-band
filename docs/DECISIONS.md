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

## ADR-05 — XMS SDK: official AAR as a fetched build dependency

- **Context:** the official `xms-wearable-lib_1.4_release.aar` comes from Xiaomi's interconnect demo and has no license, so it cannot be committed to a public repository. A clean-room MIT reimplementation exists (OrPudding/XMS_Wearable_SDK_CleanRoom) but is unproven. The Watchdrip-Xiaomi `SDK/` folder is not the official AAR and has no license. The phone runs Mi Fitness mod as `com.xiaomi.wearable` (checked with `adb shell pm list packages`).
- **Options:** commit the AAR; fetch it at build time with a checksum; use the clean-room SDK.
- **Decision:** a script downloads the AAR from the official URL into an ignored folder and checks its SHA-256; the Android build depends on it. The clean-room SDK is the fallback if the download disappears or the license question blocks the public release.
- **Consequences:** CI fetches the AAR the same way; nothing of Xiaomi's is redistributed.

## ADR-06 — Gate 1 tested through two install routes

- **Context:** community reports say global firmware of Band 9/10 lacks the third-party app Bluetooth service that Gadgetbridge, AstroBox and the official Debug menu use. EasyFace ≥ 4.50 can embed an `.rpk` in a watchface (`_rpk/` folder), which goes through the watchface channel instead.
- **Decision:** the spike ships the band app both as a plain `.rpk` (for the Debug menu, if the mod has it) and embedded in the spike watchface. Gadgetbridge and AstroBox are tried only if both fail, because they take over the Bluetooth link from Mi Fitness.
- **Consequences:** the spike watchface must be built with EasyFace ≥ 4.50; gate 1 and gate 3 are tested in the same owner session.

## ADR-07 — Bootstrap merged with four minor review nits deferred

- **Context:** PR #1 review: both blocking issues and all eight should-fix items were resolved and re-verified. Four nits remain: very old data ages shown in raw hours, the `unit` field ignored by the parser, one more attribution phrasing not scanned, the test helper run as a test.
- **Decision:** merge now; the nits go into the next watchface and tooling tasks.
- **Consequences:** none on safety: very old data is already shown as `---`.

## ADR-08 — Hidden install page opened from our own app

- **Context:** `docs/research/hidden-installer.md`: Mi Fitness mod 3.52.0i contains `ThirdAppDebugFragment`, shown by the exported `CommonBaseActivity` through a Parcelable extra. Recipe A runs a helper with `app_process` over adb; recipe B starts the exported activity from our own APK with a mirrored Parcelable, using public APIs only.
- **Decision:** prefer recipe B: a debug-only button in the companion app, tapped by the owner. Recipe A only if B fails. Nothing is run before the owner answers CP-02.
- **Consequences:** no code runs inside the Mi Fitness process; the owner stays in control of every install on the band.

## ADR-09 — Watchfaces installed through the Mi Fitness mod local uploader

- **Context:** the community database upload site is down, and the mod's local uploader refused a zip of EasyFace's `.face` + `.info` (CP-01). Its bytecode shows it needs a plain zip with `preview/`, `resources/manifest.xml`, `uidmap.map` and a `*.bin` (`docs/research/face-upload.md`).
- **Decision:** `watchface/tools/make-mwz.sh` packs an EasyFace `.face` into that layout, with a checker that replays the uploader's test. The owner uploads with "Verify signature" and "Verify capability set" off, the known-good sample first.
- **Consequences:** if the app hands the file to a Xiaomi cloud packaging task, or the band answers `VERIFY_FAILED`, we stop and fall back to the community database (access through the Telegram group) or a one-off Gadgetbridge test.

## ADR-10 — Watchface route proven; band app embedding still unproven

- **Context (CP-04):** the EasyFace sample and the probe face both installed through the local uploader (no cloud packaging). Lua on the band has `os.execute`, `io.popen` and `os.time` (UTC). The probe's `.face` was too small to contain the band app, so EasyFace's GUI did not embed it, and our app is not on the band. A third-party app "WatchDripXiaomi" is already installed on the band.
- **Decision:** compile faces ourselves with the EasyFace command-line compiler (`Compiler.exe` 4.51, owner's install) to read the packing log; switch the discovery probe to `io.popen`; look for the WatchDripXiaomi folder to learn where band apps live. Gate 1 continues through the hidden install page (CP-05).
- **Consequences:** watchface delivery is no longer a risk. Gate 1 and gate 3 remain open.

## ADR-11 — Gate 1 at risk: catalogue band apps crash the band

- **Context:** the owner corrected the gate 1 input: Wallet, Calculator and WatchDripXiaomi install from the mod catalogue, but opening any of them shows a black screen and reboots the band. Our band app embedded in a watchface was not installed.
- **Decision:** gate 1 stays `pending` until our own minimal band app has been tried through the hidden install page (a later checkpoint, with the owner's consent, since it may reboot the band). In parallel, research the crash cause and the fallback channels that feed a Lua watchface without a band app while keeping Mi Fitness (weather, notifications, media), ahead of the guide's fallback B (Gadgetbridge).
- **Consequences:** the watchface work stays useful in every branch; the band app work is paused.

## ADR-12 — Owner decisions after the probes (CP-06, CP-07)

- **Context:** probe v3 shows NuttX with a working shell (`ls`, `ps`, `help`), our `.rpk` copied into the watchface folder but not installed, an almost empty `/data/quickapp`, and readable weather data sources whose raw values look like the real value × 256.
- **Decision (owner):** try our own band app through the hidden install page (CP-08), with the phone app stopped during the first opening to avoid a launch loop. If band apps cannot run, take fallback A: Gadgetbridge pushes glucose as weather fields read by the Lua watchface, after a few days of testing Gadgetbridge.
- **Consequences:** the Orbit watchface gets a data-source abstraction (file or weather fields); the weather encoding and its precision are designed before any phone work on fallback A.

## ADR-13 — Weather-channel encoding uses UTC for the reading time

- **Context:** `docs/research/weather-channel.md` encodes the reading time as hour and minute in weather fields, in local time. When clocks go back (end of daylight saving time), a reading up to one hour old would look fresh.
- **Decision:** if fallback A is built, the hour, minute and day are encoded in UTC and compared with `os.time()` (confirmed UTC on the band, CP-04). Any decoding doubt shows "no data".
- **Consequences:** the stale rules (10 and 30 minutes) hold across time-zone and daylight-saving changes.

## ADR-14 — Gate 1 is no-go: switch to fallback A (weather channel through Gadgetbridge)

- **Context (CP-08):** our band app installs from the hidden "Third App Support" page and appears in the app list, but opening it shows a black screen and reboots the band, exactly like the catalogue apps (including a plain calculator). The quick app runtime of the global Band 9 Pro firmware 2.1.58 cannot run third-party apps.
- **Decision:** gate 1 no-go, so gate 2 (XMS to a band app) is moot. Per the owner's choice (CP-07), build fallback A: a phone app reads xDrip+ and publishes each reading as weather to Gadgetbridge, which pushes it to the band; the Orbit watchface decodes it (encoding in `docs/research/weather-channel.md`, UTC per ADR-13). The owner first tests Gadgetbridge for a few days. The phase 4 spike is merged to `main` as a documented negative result; no pre-release is cut because nothing works end to end.
- **Consequences:** the band app and the XMS code stop here and stay in the repository as evidence; Mi Fitness is replaced by Gadgetbridge while the band is paired with it. Gate 3 becomes "can the watchface read the weather fields Gadgetbridge pushes?".

## ADR-15 — Weather channel: LOW/HIGH and delta

- **Context:** the weather encoding carries the value, trend and time, not a flag for out-of-range values nor the delta. xDrip+ does not broadcast a delta either.
- **Decision:** the phone clamps values to 40-400 mg/dL; the watchface shows `LOW` at 40 and `HIGH` at 400 (the Dexcom G6 range). The watchface computes the delta itself from the previous decoded reading when both are fresh and at most 10 minutes apart; otherwise it shows no delta. Encoder and decoder share one set of test vectors with made-up values, checked on both sides by `verify.sh`.
- **Consequences:** after a band restart the first reading has no delta.

## ADR-16 — Gate 3 (weather channel) is go

- **Context (CP-09):** the band key was found in the Mi Fitness logs and Gadgetbridge paired with the band. A made-up reading from the phone app and then real xDrip+ readings reached the band; probe v4 decoded value, trend, time and check correctly, with a plausible age; the Orbit test face matched the mockup. Bug: the steps widget showed the raw weather temperature value.
- **Decision:** gate 3 is go for the weather channel. Next: fix the steps source, study whether real weather can share the weather fields (owner message of 2026-12-06), write the test plan and the install guide, then a pre-release for the field test.
- **Consequences:** phase 5 continues on `feat/fallback-a`; the owner's few-day Gadgetbridge trial doubles as the start of the field test once the steps bug is fixed.

## ADR-17 — Health data sources are scaled by 256 (steps fix confirmed)

- **Context:** CP-09 showed `3 840` steps on Orbit. Band data sources are fixed point (raw = value × 256), like battery and weather; Orbit printed the raw step count.
- **Decision:** `layout.lua` divides steps and sleep by `DATA_SCALE = 256`, as it already did for battery (commit 88b4c63). A test checks that each widget reads only its own data source.
- **Consequences:** CP-10 confirmed on the band that Orbit's steps follow the band's own count. The sleep unit after scaling is still unchecked (needs a night of data).

## ADR-18 — Real weather dropped (option A)

- **Context:** the owner first asked to keep the real weather next to glucose; research found it possible with limits (encoding v2, Breezy Weather as source, probe v5 to validate). The owner then chose option A: the current Orbit content is all that is needed.
- **Decision:** no real weather. The weather fields stay fully used by the glucose encoding (ADR-13). Encoding v2 and the Breezy Weather receiver are not built; probe v5 and the debug "field probe" buttons stay as unused development tools and are not run.
- **Consequences:** a real weather app must not push to Gadgetbridge at the same time, or it overwrites the reading until the next one (the check value rejects it). `docs/research/weather-coexistence.md` is kept for reference.

## ADR-19 — Orbit text sizes and v1.0.0 go

- **Context:** the owner asked for a larger date, age line and bottom row (CP-11), then a larger and bolder date and age line (CP-12).
- **Decision:** date 21 px demibold, age line 18 px demibold (moved 13 px lower to keep clear of the ring marker and ends), bottom row values 22 px and icons 22 px. Time, glucose value and ring are frozen by a test. `MiSans-Demibold` is confirmed on the band (CP-12: visibly bolder).
- **Consequences:** the owner gave the go for v1.0.0 with this face (CP-12).

## ADR-20 — v1.0.1: sleep in hours, native tap zone, compiler without adb

- **Context:** field test: a 6.9 h night showed as `0 h 07`. The owner also asked for a tap on sleep to open the band's sleep page; no Lua API for that was found, but the EasyFace compiler has a native `sleep` button action (`docs/research/watchface-tap-action.md`). The review found that the compiler uploads each build through adb and contains `shell rm` and `reboot` commands.
- **Decision:** read `healthSleepDuration` as hours; add the native tap zone to Orbit only; compile from a temporary copy of the compiler without adb. The v1.0.1 release waits for the band check (CP-13).
- **Consequences:** the tap and the sleep unit are unproven until CP-13. If the tap zone disturbs the face, it is removed and the sleep fix ships alone.

## ADR-21 — v1.0.1 released

- **Context:** CP-13, answered by the owner directly to the lead (2026-12-08): Orbit 1.0.1 installed, sleep value correct, tap opens the sleep page, glucose, age, steps and navigation work as before. The owner asked to publish.
- **Decision:** merge PR #4 and publish v1.0.1 with the exact face tested on the band.
- **Consequences:** the sleep unit (hours) and the native tap zone are confirmed on the 9 Pro.
