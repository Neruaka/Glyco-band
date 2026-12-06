# Changelog

All notable changes to this project are documented in this file.
The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [1.0.0] - 2026-12-06

First release. Shows the current glucose reading, its trend and its age on the Xiaomi Smart Band 9 Pro, without any cloud service.

### Added

- Android bridge app (`glyco-bridge`): reads the readings published by xDrip+ and forwards them to Gadgetbridge as weather data, which Gadgetbridge pushes to the band. Values are clamped to the 40-400 mg/dL range and sent with a UTC timestamp.
- Orbit watchface: glucose value, trend arrow, delta and age of the reading on a colored ring, plus time, steps, sleep and battery. `LOW` and `HIGH` are shown at the ends of the range.
- Safety behavior: the display is comfort-only, there are no alarms. A reading older than 10 minutes is shown as stale, and the value is hidden after 30 minutes.
- Pure Lua logic with unit tests shared with the phone-side encoder (made-up test values only).
- Installation guide, weather-channel test plan and a 7-day field test log template.
- Tooling: development setup script, `scripts/verify.sh`, GitHub Actions CI and release workflow, and a local release script producing checksums.

### Notes

- The experimental Vela band app and the XMS SDK path were evaluated and dropped (the band apps from the catalogue could not run on the tested firmware); that code stays in the repository for reference and is not part of the release.
- This is an experimental project and not a medical device. Keep your official app and its alarms on.
