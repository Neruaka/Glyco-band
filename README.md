# glyco-band

> [!WARNING]
> **Experimental project. This is not a medical device.**
> Never use it to make treatment decisions. The band shows no alarms: keep the alarms of your official CGM app and of xDrip+ turned on, on your phone.
> Data older than 10 minutes is flagged as stale, and beyond 30 minutes the value is no longer displayed. The display is a convenience only.

Glucose on the Xiaomi Smart Band 9 Pro: a companion Android app reads values from xDrip+, sends them to a small app on the band, and a custom watchface shows them next to the time, steps, sleep and battery.

![Watchface concept (placeholder values)](docs/design/watchface-mockup.png)

*Design mockup with made-up values. This is not a screenshot of a running watchface.*

## Status

**Work in progress.** Nothing is installable yet. Current state and plan: [docs/STATE.md](docs/STATE.md).

The project starts with three go / no-go gates. Each one checks that the Band 9 Pro can do something the chain depends on, and none has a result yet:

1. **Gate 1:** does the Band 9 Pro accept a third-party band app (`.rpk`)?
2. **Gate 2:** does the XMS SDK deliver a phone message to that app on the Band 9 Pro?
3. **Gate 3:** can the watchface read the data the band app writes?

If a gate fails, the project switches to a fallback plan rather than continuing blindly.

## How it works

```
Dexcom sensor -> xDrip+ (phone) -> companion app (Android)
              -> XMS SDK via Mi Fitness mod -> band app (Vela quick app)
              -> watchface (Lua)
```

Three components are built in this repository:

| Component | Directory | Role | Status |
| --- | --- | --- | --- |
| Companion app | `android/` | Receives xDrip+ broadcasts and forwards each new reading to the band | planned |
| Band app | `band-app/` | Vela quick app (`.rpk`) that receives the message and stores the latest reading | planned |
| Watchface | `watchface/` | Lua / LVGL face showing glucose, trend, data age, time, steps, sleep and battery | planned |

The design target for the watchface is described in [docs/design/watchface.md](docs/design/watchface.md).

### Message format

The phone sends the band a small, versioned JSON message:

```json
{"v":1,"sgv":142,"trend":"Flat","delta":-3,"ts":1764512345000,"unit":"mgdl"}
```

| Field | Meaning |
| --- | --- |
| `v` | Message format version |
| `sgv` | Sensor glucose value |
| `trend` | Trend name (for example `Flat`) |
| `delta` | Change since the previous reading |
| `ts` | Reading timestamp, milliseconds since the Unix epoch |
| `unit` | Unit of `sgv` and `delta` (`mgdl`) |

## Requirements

All of the following are planned and not tested yet.

- Xiaomi Smart Band 9 Pro (global firmware)
- Android phone (iOS is not supported)
- xDrip+ with its broadcast service enabled, fed by your CGM
- A community-modified Mi Fitness app ("Mi Fitness mod"), which is required for third-party band apps and watchfaces. It is not an official Xiaomi build: read the risks before installing it.

## Installation

Coming with the first release. Installation steps will be written once they have been verified on a real device.

## Privacy

glyco-band itself runs no server and sends nothing to the internet; there is no cloud component. The phone-to-band link goes through Mi Fitness mod, a third-party closed app outside this project's control, so what that app does with the data cannot be verified here. Test data, screenshots and documentation use made-up values only.

## Repository layout

```
android/    companion app (planned)
band-app/   Vela quick app (planned)
watchface/  Lua watchface (planned)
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
