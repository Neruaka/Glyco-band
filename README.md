# glyco-band

> [!WARNING]
> **Experimental project. This is not a medical device.**
> Never use it to make treatment decisions. The band shows no alarms: keep the alarms of your official CGM app and of xDrip+ turned on, on your phone.
> Data older than 10 minutes is flagged as stale, and beyond 30 minutes the value is no longer displayed. The display is a convenience only.

Glucose on the Xiaomi Smart Band 9 Pro: a companion Android app reads values from xDrip+, hands them to the band through Gadgetbridge, and a custom Lua watchface shows them next to the time, steps, sleep and battery.

![Watchface concept (placeholder values)](docs/design/watchface-mockup.png)

*Design mockup with made-up values. This is not a screenshot of a running watchface.*

## Status

**Work in progress.** Nothing is installable yet and nothing works end to end. Current state and plan: [docs/STATE.md](docs/STATE.md); decisions: [docs/DECISIONS.md](docs/DECISIONS.md).

The project started with three go / no-go gates. Results so far, tested on a Band 9 Pro with global firmware 2.1.58:

| Gate | Question | Result |
| --- | --- | --- |
| 1 | Does the Band 9 Pro accept a third-party band app (`.rpk`)? | **No-go.** Apps install, but opening any of them (including a plain calculator and our own) shows a black screen and reboots the band. See [docs/research/gate1-crash.md](docs/research/gate1-crash.md). |
| 2 | Does the XMS SDK deliver a phone message to a band app? | **No-go** (moot): the SDK sees the band, but no band app can run. |
| 3 | Can the watchface read the data? | **Not tested yet.** Weather fields are readable from Lua; whether the values pushed by Gadgetbridge can be read is still to be checked. |

Custom Lua watchfaces do install and run on this band. The project therefore switched to a different data path (fallback A, [ADR-14](docs/DECISIONS.md)) that needs no band app.

## How it works

Planned architecture, **in progress**:

```
Dexcom sensor -> xDrip+ (phone) -> companion app (Android)
              -> Gadgetbridge (published as weather data)
              -> watchface (Lua)
```

The companion app publishes each reading to Gadgetbridge as weather fields; Gadgetbridge pushes them to the band and the watchface decodes them. The encoding is a paper design in [docs/research/weather-channel.md](docs/research/weather-channel.md) and is not implemented or tested yet.

**Trade-off:** while the band is paired with Gadgetbridge, it is not paired with Mi Fitness. Gadgetbridge replaces Mi Fitness for that period; you can go back to Mi Fitness, but the two do not run side by side.

| Component | Directory | Role | Status |
| --- | --- | --- | --- |
| Companion app | `android/` | Reads xDrip+ broadcasts; next step is publishing readings to Gadgetbridge | spike code only |
| Watchface | `watchface/` | Lua face showing glucose, trend, data age, time, steps, sleep and battery | in progress |
| Band app | `band-app/` | Vela quick app and XMS transport from the first plan | **abandoned**, kept as a documented negative result |

The design target for the watchface is described in [docs/design/watchface.md](docs/design/watchface.md).

### Message format

The reading is modelled as a small, versioned JSON message (used by the abandoned band-app route; the weather encoding carries the same information in other fields):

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

All of the following are planned and not tested end to end.

- Xiaomi Smart Band 9 Pro (tested firmware: global 2.1.58)
- Android phone (iOS is not supported)
- xDrip+ with its broadcast service enabled, fed by your CGM
- [Gadgetbridge](https://gadgetbridge.org/), paired with the band instead of Mi Fitness
- A way to install a custom watchface on the band. The spike used the local uploader of a community-modified Mi Fitness app, which is not an official Xiaomi build: read the risks before installing it.

## Installation

No release exists yet. A step-by-step guide for the Gadgetbridge route, based on one tested setup, is in [docs/install.md](docs/install.md). Read its warnings first: a wrong move in Mi Fitness can factory-reset the band.

## Privacy

glyco-band itself runs no server and sends nothing to the internet; there is no cloud component. The phone-to-band link goes through Gadgetbridge (open source) or, for watchface installation, a community-modified Mi Fitness app, a third-party closed app outside this project's control whose handling of data cannot be verified here. Test data, screenshots and documentation use made-up values only.

## Repository layout

```
android/    companion app (spike code)
band-app/   Vela quick app (abandoned, kept as evidence)
watchface/  Lua watchface (in progress)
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
