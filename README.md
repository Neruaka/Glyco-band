# glyco-band

> [!WARNING]
> **Experimental project. This is not a medical device.**
> Never use it to make treatment decisions. The band shows no alarms: keep the alarms of your official CGM app and of xDrip+ turned on, on your phone.
> Data older than 10 minutes is flagged as stale, and beyond 30 minutes the value is no longer displayed. The display is a convenience only.

Glucose on the Xiaomi Smart Band 9 Pro. A companion Android app (Glyco Bridge) reads values from xDrip+, hands them to the band through Gadgetbridge, and a custom Lua watchface (Orbit) shows them next to the time, date, steps, sleep and battery.

![Watchface concept (placeholder values)](docs/design/watchface-mockup.png)

*Design mockup with made-up values. This is not a screenshot of a running watchface.*

## Status

**v1.0.1: personal use, comfort display only.** It works end to end on one setup (Band 9 Pro, global firmware 2.1.58). It has been used by a single person and is not validated for anyone else. Current state: [docs/STATE.md](docs/STATE.md); decisions: [docs/DECISIONS.md](docs/DECISIONS.md).

## What the watchface shows

- the last glucose value, with a trend arrow and the change since the previous reading when it can be computed;
- a ring that places the value relative to the target range;
- the age of the reading: flagged as stale after 10 minutes, value hidden after 30 minutes;
- `LOW` at 40 mg/dL and `HIGH` at 400 mg/dL (the sensor range is bounded to 40-400 on the wire);
- time, date, steps, sleep and battery. Steps follow the band's own count (confirmed on the band). The sleep duration is correct and tapping the sleep item opens the band's sleep page (both confirmed on the band).

It shows no alarms. Design spec: [docs/design/watchface.md](docs/design/watchface.md).

## How it works

```
Dexcom sensor -> xDrip+ (phone) -> Glyco Bridge (Android app)
              -> Gadgetbridge -> Orbit watchface (Lua, on the band)
```

Glyco Bridge receives xDrip+'s local broadcast and publishes each reading to Gadgetbridge as weather data. Gadgetbridge pushes it to the band and the watchface decodes it. The encoding, with a check value that rejects foreign data, is described in [docs/research/weather-channel.md](docs/research/weather-channel.md).

Consequences to know before installing:

- **Gadgetbridge replaces Mi Fitness** while the band is paired with it; the two do not run side by side.
- **The band's weather is no longer usable.** All the weather fields carry the glucose reading. No other app may push weather to Gadgetbridge: it would overwrite the reading until the next one arrives.

| Component | Directory | Role |
| --- | --- | --- |
| Glyco Bridge | `android/` | Android app: xDrip+ broadcast in, Gadgetbridge weather broadcast out |
| Orbit watchface | `watchface/` | Lua face for the Band 9 Pro |
| Band app | `band-app/` | Vela quick app and XMS transport from the first plan; **abandoned**, kept as a documented negative result |

## Requirements

- Xiaomi Smart Band 9 Pro (tested firmware: global 2.1.58)
- Android phone (iOS is not supported)
- xDrip+ with "Broadcast locally" enabled, fed by your CGM
- [Gadgetbridge](https://gadgetbridge.org/), paired with the band instead of Mi Fitness
- The band's authentication key, which the tested setup read from the logs of a community-modified Mi Fitness app (not an official Xiaomi build: read the risks first)

Versions actually tested are listed in [docs/install.md](docs/install.md).

## Installation

Download the APK and the watchface from the [Releases page](https://github.com/Neruaka/glyco-band/releases), then follow [docs/install.md](docs/install.md). Read its warnings first: a wrong move in Mi Fitness can factory-reset the band.

## History: why there is no band app

The first plan sent readings to a Vela band app through the XMS SDK. Three go / no-go gates were defined:

| Gate | Question | Result |
| --- | --- | --- |
| 1 | Does the Band 9 Pro accept a third-party band app (`.rpk`)? | **No-go** on firmware 2.1.58: apps install, but opening any of them (even a calculator) reboots the band. See [docs/research/gate1-crash.md](docs/research/gate1-crash.md). |
| 2 | Does the XMS SDK reach a band app? | **No-go** (moot): no band app can run. |
| 3 | Can the watchface read data pushed by Gadgetbridge? | **Go** (weather channel). |

Details: [ADR-14](docs/DECISIONS.md) and the following decisions.

## Privacy

glyco-band itself runs no server and sends nothing to the internet; there is no cloud component. The phone-to-band link goes through Gadgetbridge (open source). The community-modified Mi Fitness app used to read the band key is a third-party closed app outside this project's control, and its handling of data cannot be verified here. Test data, screenshots and documentation use made-up values only.

## Repository layout

```
android/    Glyco Bridge companion app
band-app/   Vela quick app (abandoned, kept as evidence)
watchface/  Orbit Lua watchface
docs/       design spec, research notes, project state and decisions
scripts/    verification and tooling scripts
```

See [docs/README.md](docs/README.md) for an index of the documentation.

## Contributing

- Use [Conventional Commits](https://www.conventionalcommits.org/) (`feat:`, `fix:`, `docs:`, ...), written in English.
- Run `./scripts/verify.sh` before opening a pull request; it must pass.
- Everything in the repository (code, comments, docs, issues) is in English.

## License

To be decided. The reference project Watchdrip-Xiaomi has no license, so no code from it is copied here.

## Credits

- [Watchdrip-Xiaomi](https://github.com/miguelavh/Watchdrip-Xiaomi) by miguelavh
- [WatchDrip+](https://bigdigital.home.blog/) by bigdigital
- [EasyFace](https://github.com/m0tral/EasyFace) and [Lua watchface samples](https://github.com/m0tral/MiWatchLuaWatchfaces) by m0tral
- The xDrip+ community
