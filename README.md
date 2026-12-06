# glyco-band

> **Experimental project. Not a medical device.** Never use it to make treatment decisions. Keep the alarms of your official CGM app turned on.

Glucose on the Xiaomi Smart Band 9 Pro: a companion Android app reads values from xDrip+, sends them to a small app on the band, and a custom watchface shows them next to the time, steps, sleep and battery.

![Watchface concept](docs/design/watchface-mockup.png)

## Status

Work in progress. See [docs/STATE.md](docs/STATE.md).

## How it works

```
CGM sensor → xDrip+ (phone) → companion app (Android)
          → Mi Fitness → band app (Vela quick app) → watchface (Lua)
```

## Credits

- [Watchdrip-Xiaomi](https://github.com/miguelavh/Watchdrip-Xiaomi) by miguelavh
- [WatchDrip+](https://bigdigital.home.blog/) by bigdigital
- [EasyFace](https://github.com/m0tral/EasyFace) and [Lua watchface samples](https://github.com/m0tral/MiWatchLuaWatchfaces) by m0tral
- The xDrip+ community
