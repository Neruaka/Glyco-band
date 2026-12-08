# Changelog

All notable changes to this project are documented in this file.
The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [1.0.1] - 2026-12-08

### Added

- Orbit watchface: tapping the sleep icon or value opens the band's sleep page.

### Fixed

- Orbit watchface: sleep duration is now read in hours, so it is displayed correctly.
- Building the compiled watchface no longer lets the compiler run `adb`.

## [1.0.0] - 2026-12-06

First release. Shows the current glucose reading, its trend and its age on the Xiaomi Smart Band 9 Pro, without any cloud service.

### Added

- Android bridge app (`glyco-bridge`): reads the readings published by xDrip+ and forwards them to Gadgetbridge as weather data, which Gadgetbridge pushes to the band. Values are clamped to the 40-400 mg/dL range and sent with a UTC timestamp.
- Orbit watchface: glucose value, trend arrow, delta and age of the reading on a colored ring, plus time, steps, sleep and battery. `LOW` and `HIGH` are shown at the ends of the range.
- Safety behavior: the display is comfort-only, there are no alarms. A reading older than 10 minutes is shown as stale, and the value is hidden after 30 minutes.
- Pure Lua logic with unit tests shared with the phone-side encoder (made-up test values only).
- The face decodes a reading only after all of its weather fields have arrived, so old and new fields are never mixed.
- Steps, sleep and battery are scaled from the band's fixed-point data sources (steps were checked against the band).
- Larger, bold date and age line, and a larger bottom row.
- Installation guide, weather-channel test plan and a 7-day field test log template.
- Tooling: development setup script, `scripts/verify.sh`, GitHub Actions CI and release workflow, and a local release script producing checksums.

### Fixed

- xDrip+ sensor error codes (12 or below, and the 38 error marker with a hidden slope) are shown as no data instead of `LOW`.

### Known limitations

- Sleep has not yet been checked over a full night.
- The band's own weather screen is unusable, and no other app may push weather to Gadgetbridge.
- Gadgetbridge support for the Band 9 Pro is experimental.
- The 7-day field test is still in progress.

### Notes

- The experimental Vela band app and the XMS SDK path were evaluated and dropped (third-party band apps, ours included, crash on the tested global firmware); that code stays in the repository for reference and is not part of the release.
- This is an experimental project and not a medical device. Keep your official app and its alarms on.
