# Inputs from Frederick

Ground truth provided by the project owner: device versions, results of manual checks, settings and messages to the team.
This file is maintained by Frederick only.

- **Ready to start:** yes
- **Last update:** 2026-12-06 (gate 1 corrected)

## 1. Devices and versions

| Item | Value |
| --- | --- |
| Band firmware | 2.1.58 |
| Mi Fitness mod version | v3.52.0 |
| Mi Fitness mod source | https://t.me/mi_watch_news |
| Phone and Android version | Google Pixel 9 Pro XL, Android 17 |
| xDrip+ version | 805ba04-2026-03-01 |
| Band MAC address | provided, kept private |

## 2. Gate 1 — third-party apps on the band

| Check | Result |
| --- | --- |
| "Device → Apps" tab in Mi Fitness mod | exists |
| What the tab offers | "Installed" and "Available" lists; nothing suggests that apps not validated by the mod maintainer can be installed |
| A third-party app installs and opens on the band | installs: yes; opens: **no** — every app installed from the mod catalogue crashes when opened (black screen, then the band reboots completely) |
| Which app | Wallet, Calculator and WatchDripXiaomi, all from the mod catalogue ("Available" list); all three behave the same |
| How to install an `.rpk` from a file | unknown — no answer from the mod community, and the owner does not expect one |
| Gate 1 verdict | uncertain |

## 3. Watchfaces

| Check | Result |
| --- | --- |
| Editor access to the community watchface database | yes |
| EasyFace installed and builds the 9 Pro sample | — |
| The sample displays on the band | — |

## 4. Files provided locally (`human/inputs/`, never published)

—

## 5. Signing

| Item | Value |
| --- | --- |
| Package name | `com.neruaka.glycoband` |
| Keystore and PEM files in place | yes |

## 6. Phone access for automation

| Item | Value |
| --- | --- |
| Wireless adb connected | yes |
| Team may install the APK and read logs | yes |

## 7. GitHub

| Item | Value |
| --- | --- |
| Repository | `Neruaka/glyco-band` |
| Initial visibility | public |

## 8. Glucose display settings

| Item | Value |
| --- | --- |
| Unit | mg/dL |
| Low threshold | 70 |
| High threshold | 180 |

## Messages

Newest first.

- **2026-12-08 — Field test, 3 days in.** Apart from the sleep value below, everything on Orbit works as expected (time, date, glucose, trend, age, steps, battery).
- **2026-12-08 — Sleep value is wrong on Orbit.** The band's own sleep widget shows last night's sleep as **6.9** (hours), while Orbit shows **0 h 07**. Hypothesis (not verified): `healthSleepDuration` is in hours, not minutes, so 6.9 h × 256 is scaled to 7 and printed as 7 minutes; the face should then show 6 h 54. Please check it (probe v5 shows the raw value) and fix it.
- **2026-12-08 — Tap on sleep opens the band's sleep page.** I would like to tap the sleep item on Orbit and land on the band's own sleep screen. If a Lua watchface cannot open a system page on the 9 Pro, tell me in a checkpoint.
- **2026-12-06 — Bigger text on Orbit.** Please make the date, the age line ("il y a x min") and the three bottom items (steps, sleep, battery: values and icons) a bit larger; the date is hard to read on the band. Keep the glucose value, the time and the ring exactly as they are. Open a checkpoint when the rebuilt face is ready to install.
- **2026-12-06 — Weather: not needed (option A).** Drop the real weather idea from the earlier message. The current Orbit content (time, date, glucose, trend, age, steps, sleep, battery) is all I need.
- **2026-12-06 — Real weather on the watchface too.** With fallback A (Gadgetbridge + weather channel), I would like the watchface to keep showing the real weather if possible: at least the current temperature and the weather condition icon, and today's min/max if there is room. Priority: glucose first. Weather is a nice-to-have and must never take a field that the glucose value, the trend or the data age needs. If both cannot fit in the weather fields, tell me in a checkpoint and drop the weather.
