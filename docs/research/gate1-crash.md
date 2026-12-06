# Gate 1: why catalogue quick apps crash on the Band 9 Pro global firmware

Status date: 2026-12-06. This note uses the owner's observations (CP-04), public reports, and our own
build output. Nothing was run on the band for this note.

## Question

On a Smart Band 9 Pro with global firmware 2.1.58, apps from the Mi Fitness mod catalogue (Wallet,
Calculator, WatchDripXiaomi) **install**. Opening any of them shows a black screen, then the band
reboots completely.

- Why does this happen?
- What should a read-only probe look at on the band to decide?
- Does a minimal app of our own stand a chance, and with which build settings?

## Short answer

- **Most likely cause:** the quick-app runtime of the 9 Pro global firmware is missing or reduced. It is
  not a problem with these particular apps. Confidence: **likely**.
  - Three unrelated apps fail in exactly the same way, at launch, with a full reboot. The install path
    works and the launch path does not.
  - The WatchDrip+ author says the Band 9 Pro is "not supported, because it actually a simplified version
    of the watch".
  - The Watchdrip-Xiaomi README lists the 8 Pro, 9, 10 and Redmi Watch 4, but not the 9 Pro.
  - On the Band 10 Pro, a public firmware comparison found that the global image has far fewer
    quick-app strings than the CN image (`quickapp` 4 vs 266, `rpk` 4 vs 47, `thirdparty` 0 vs 3).
    The QuickJS engine is still present in that global image.
- **Other possible causes** (each a **hypothesis**, none ruled out):
  - **(b)** The packages contain precompiled QuickJS bytecode (`aiot ... --enable-jsc`) for another
    engine build. QuickJS does not validate bytecode, so a mismatch can corrupt memory and trigger a
    reset.
  - **(c)** The apps target another device or platform version (`minPlatformVersion`, `features`).
    However, a wrong `designWidth` only changes the size of things; it does not crash. The bandpad
    README says the 9 Pro build installed on a Watch 6 "won't crash".
- **Our minimal app:** low chance while (a) holds; a real chance if the cause is (b) or (c). It is worth
  **one** try through the hidden installer, because a crash-reboot did not damage the band (it recovered
  from three of them).
  - Build settings: plain JS (no `--enable-jsc`), `minPlatformVersion: 1200`, `designWidth: 168`,
    `deviceTypeList: ["watch"]`, as few `features` as possible (first try: none, a single static page,
    no `system.interconnect`).
  - Our current `band-app/dist/com.neruaka.glycoband.release.0.1.0.rpk` already ships plain `.js` files,
    with features `system.interconnect` + `system.file`.
- **To decide:** a probe watchface (Lua `io.popen`, read only) should read the WatchDrip package files on
  the band and the firmware's command and task list (see "How to verify").
- **The rpk embedded in a face** (EasyFace `_rpk/`) was not installed. The face was 33 KB, so the rpk was
  probably never packed. On the Band 10 Pro global, an rpk sent through the watchface channel gets
  `INSTALL_FAILED`. Treat this route as closed on global firmware. Confidence: **likely**.

## Evidence

| Fact | Source |
| --- | --- |
| Catalogue apps install, then black screen + full reboot when opened; same for all three | owner, CP-04 answer and `human/INPUTS.md` section 2 (commit `c461d16`) |
| "WatchDripXiaomi" and "Calculator" are listed in the band app list | owner, CP-04 answer, item 5 |
| Band 9 Pro "not supported, because it actually a simplified version of the watch" (author's reply in comments) | <https://bigdigital.home.blog/2024/11/28/xiaomi-89-support/> |
| Watchdrip-Xiaomi supports "xiaomi smartband 8 pro, xiaomi smartband 9, xiaomi smartband 10 and Redmi Watch 4" | <https://github.com/miguelavh/Watchdrip-Xiaomi> README, line 1 |
| Band 10 Pro global 3.201.016 vs CN 3.101.042: `quickapp` 4 vs 266, `rpk` 4 vs 47, `thirdparty` 0 vs 3. QuickJS (2020-11-08) present. `install_quickapp` is only called from the watchface/resource manager. An rpk sent on the watchface channel gives `INSTALL_FAILED`. Findings of one author; binaries not attached | <https://github.com/atc1441/MiBand10-BES2700iMP-BEST1503-Hacking/issues/3> |
| Global Band 9/10/10 Pro: "Xiaomi removed the `THIRDPARTY_APP` Bluetooth service" | <https://github.com/ddnlv/QRVelaCards> README, line 30 (see `rpk-install.md`) |
| On our 9 Pro global, installing from the catalogue works, so that claim does not fully hold for this band (the install service answers) | owner, CP-04 answer |
| A 9 Pro quick app (bandpad) runs when installed with AstroBox. Its firmware region is not stated. Manifest: `minPlatformVersion 1200`, `designWidth 168`, features router/interconnect/vibrator/app/device. "装错机型不会崩" (wrong model build does not crash) | <https://github.com/fangzhengc/bandpad> (commit `19ed2ac`) README lines 43-48, `band/manifest.9pro.json` |
| Our rpk ships plain JS: `app.js`, `pages/index/index.js`, `manifest.json`, `META-INF/CERT`; `minPlatformVersion 1200`, `designWidth 168` | `unzip -l band-app/dist/com.neruaka.glycoband.release.0.1.0.rpk` |
| `aiot build/release` has an optional `--enable-jsc` | `vela-quickapp.md` |
| Probe face output: `os.execute:true popen:true`, `exec nil/65280 no out` (status 65280 = exit code 255), no app file found in 10 candidate paths | owner, CP-04 answer, item 4 |
| No public report found of a quick app opening on a **global** 9 Pro, or of this exact black-screen/reboot symptom | web searches (2026-12-06), "not found" |

## Confidence

| Claim | Level |
| --- | --- |
| Install works, launch crashes, for every catalogue app tried | confirmed (owner) |
| Cause = reduced/missing quick-app runtime on 9 Pro global | likely |
| Cause = bytecode (`jsc`) mismatch | hypothesis |
| Cause = app built for another platform version / features | hypothesis |
| A minimal plain-JS app of ours would open | hypothesis (low) |
| The `_rpk` in a face cannot install an app on global firmware | likely |

## How to verify (read-only probe, `io.popen`)

The paths below are **candidates**, not confirmed. The probe only lists and reads files; it never
starts an app.

1. **Where the catalogue apps live:**
   - run `ls /data`, `ls /data/app` and `ls /data/quickapp/app`;
   - look for a directory whose name contains `watchdrip` or `calc`.
2. **What they contain:** `ls -l <that directory>` and `cat <that directory>/manifest.json`.
   - Files ending in `.js` mean plain JS; other compiled files (for example `.jsc` or `.bin`) point to
     cause (b).
   - Note `minPlatformVersion` and `features` for cause (c).
3. **Runtime present or not:**
   - `help` (NSH built-in command list), `ls /bin`, `ps` and `free`.
   - A task or command with a quick-app or JS name present on a CN 9 Pro but absent here would support
     cause (a). There is no CN reference yet, so record the lists for later comparison.
4. **Firmware identity:** `uname -a` or `cat /proc/version`, if the shell has them.
5. **Crash trace:** after one launch-and-reboot, list candidate log folders (`ls /data/log`, `ls /log`,
   `ls /data/crash`). Only if the owner agrees to open a catalogue app once more.
6. **Decisive test:** install our minimal plain-JS rpk through the hidden install page (CP-05) and open
   it.
   - Opens → (a) is false. Continue with the XMS route.
   - Black screen + reboot → gate 1 is **no-go** on this firmware. Switch to the fallbacks in
     `lua-data-channels.md`.
7. **Optional, read only, needs the owner's consent:** list the mod's cache on the phone to find the
   downloaded catalogue rpks, then inspect them offline (`unzip -l`) for `.jsc` files:
   `adb shell ls -R /sdcard/Android/data/com.xiaomi.wearable/` (the cache location is not confirmed).
