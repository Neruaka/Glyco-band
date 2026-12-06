# Lua watchface API on the Smart Band 9 Pro (including sleep data)

Status date: 2026-12-06.

## Question

What Lua API can a Band 9 Pro watchface use (LVGL objects, timers, data sources for time, steps,
battery and **sleep**, file access, `os.time`, fonts, images), and how is an EasyFace `.fprj` project laid out?

## Short answer

- A 9 Pro Lua face is an EasyFace project with `DeviceType="367"` and one full-screen widget
  `Shape="34"` named `app_lua%2Fmain.lua`; the code lives in `app/lua/main.lua`, assets next to it.
- Seen in 9 Pro samples: `require("lvgl")`, `require("dataman")`, `lvgl.Object/Label/Timer/Font`,
  `lvgl.HOR_RES()/VER_RES()`, `lvgl.OPA()`, `lvgl.FLAG.*`, `lvgl.ALIGN.*`, built-in widgets
  (`AnalogTime`, `ImageBar`, `Pointer`, `CurvedLabel`) through `debug.getregistry()["widgets"].__index`,
  `pageOnPause` / `pageOnResume`, `SCRIPT_PATH`, `io.open` (on `/dev/uorb/...` and on the face's own PNG).
- `lvgl.Arc` and `lvgl.Image`: no 9 Pro sample uses them. `lvgl.Image` appears in 8 Pro / Redmi Watch 4
  samples; `lvgl.Arc` appears **nowhere**. The ring may need the built-in `ImageBar` widget (an arc drawn
  from an image) instead: hypothesis until tested.
- Data sources: names come from the Band 8 Pro list (`timeHour`, `healthStepCount`, `systemStatusBattery`,
  `healthSleepDuration`, `healthSleepDurationMinute`...). EasyFace's own device table for the 9 Pro lists
  the native IDs for steps, battery and **Sleep Duration**, so sleep exists on the 9 Pro for native widgets
  (likely). Whether `dataman.subscribe("healthSleepDuration", ...)` fires on the 9 Pro and in which unit:
  hypothesis.
- Images: 9 Pro samples load plain `.png` files by path. 8 Pro samples use LVGL `.bin` files.
- `os.time()` and `os.date()` work in a Band 9 (non-Pro) sample; not shown in a 9 Pro sample (likely).
- Fonts: `lvgl.Font("MiSans-Regular", size)` in a 9 Pro sample; other names only appear commented out.

## Evidence

Main source: <https://github.com/m0tral/MiWatchLuaWatchfaces>, commit `5af6e14` (2026-08-21).
The repository has no license file: read only, do not copy code.

### Project structure

- `MiBand9Pro/ImageBarTest/ImageBarTest.fprj` (whole file):

  ```xml
  <FaceProject DeviceType="367">
      <Screen Title="ImageBar Test" Bitmap="preview_rgba.png">
          <Widget Shape="34" Name="app_lua%2Fmain.lua" X="0" Y="0" Width="336" Height="480" Alpha="0" Visible_Src="0" />
      </Screen>
  </FaceProject>
  ```

  Files: `ImageBarTest.fprj`, `app/lua/main.lua`, `app/lua/img.png`, `images/preview_rgba.png`.
  The widget name is `app_` plus the URL-encoded path under `app/` (`lua%2Fmain.lua` = `app/lua/main.lua`);
  the Band 9 stock sample uses `app__lua%2Fsmash%2Fsmash.lua` for `app/_lua/smash/smash.lua`.
  The `.fprj` files of the samples are UTF-16.
- Preview size: all five 9 Pro sample previews are **230 x 328** (PNG header read with Python), the same
  size Gadgetbridge lists for the 9 Pro (`MiBand9ProCoordinator.getWatchfacePreviewSizes()`). The compiler
  rejects other sizes (`Preview has wrong size: {0}x{1}, expected one of: {2}`). Confidence: **confirmed**.
  `Compass/` adds more Lua modules in `app/lua/` (`compass.lua`, `gps.lua`, `uorb.lua`) and an `output/` folder.
- EasyFace device table (`DeviceInfo.db` in `EasyFace_Gen2_CompilerV451.zip`, line 1334):
  `Type="367" Name="Mi Band 9 Pro" Width="336" Height="480" PixelFormat="0" ScreenShape="RoundedRectangle" Radius="28"`;
  widget `Container Shape="34" FaceProgramma_Version="100"` (line 1341).
- Compiler naming rules (strings in `Compiler.exe`): preview must exist and have an expected size
  (`Preview has wrong size: {0}x{1}, expected one of: {2}`); an `AOD` sub-folder holds the always-on face
  (`\AOD`, `AOD face file is not found`).
- Image suffixes for native `Image` widgets: `_RGB` = RGB565, `_RGBA` = 32-bit with alpha; gen2 watches
  have no compression, so prefer `_RGB` where possible (<https://github.com/m0tral/EasyFace/wiki/ImageFormatEN>).

### LVGL and runtime (9 Pro samples)

- `MiBand9Pro/Compass/app/lua/main.lua`:
  - `lvgl.Object(nil, {w = lvgl.HOR_RES(), h = lvgl.VER_RES(), bg_color = 0, bg_opa = lvgl.OPA(100), border_width = 0})` (line 11);
  - `:clear_flag(lvgl.FLAG.SCROLLABLE)`, `:add_flag(lvgl.FLAG.EVENT_BUBBLE)`;
  - `io.open(path, "rb")`, `f:seek("set", 16)`, `f:read(8)` on its own PNG to read the size (line 40);
  - `lvgl.Label(root, {x, y, width, text, text_color = '#eeeeee', text_font = lvgl.Font("MiSans-Regular", 22), text_align = lvgl.ALIGN.TOP_MID})` (lines 72-80);
  - `lvgl.Timer { period = 200, cb = function(t) ... end }` (line 90), `label:set { text = ... }`;
  - `pageOnPause = function() timer:pause() end`, `pageOnResume = function() timer:resume() end` (lines 111-117).
- `MiBand9Pro/Compass/app/lua/gps.lua:5`: `PATH = "/dev/uorb/sensor_gps0"`; `compass.lua:5`:
  `"/dev/uorb/sensor_compass0"`, both opened with `io.open` (`uorb.lua:4`).
- `MiBand9Pro/ImageBarTest/app/lua/main.lua`: `widgets.ImageBar(root, {src = imgPath("img.png"), para = {center_x, center_y, radius, width, start_angle, end_angle, linecap}})`
  and `obj:Anim { run, start_value, end_value, duration, repeat_count, path = "linear", exec_cb }`.
- `SCRIPT_PATH` is the face's own folder; samples build image paths as `SCRIPT_PATH .. "img.png"`.
- `local test = miwear_apps_available` appears in all 9 Pro samples; its meaning is not documented.
- `MiBand9Pro/CurvedLabelTest/app/lua/main.lua:52-55`: fonts in comments only:
  `lvgl.Font("montserrat", 20, "normal")`, `lvgl.Font("MiSans-Demibold", 52)`, `lvgl.Font("MiSansF-Demibold", 32)`.

### Data sources (dataman)

- Usage pattern (8 Pro / Redmi Watch 4 / Band 9 samples):
  `dataman.subscribe("timeMinuteLow", obj, function(obj, value) ... end)`;
  e.g. `MiBand8Pro/FlyingCat/app/lua/main.lua:65` subscribes `systemStatusBattery`.
- Band 8 Pro list `MiBand8Pro/dataman_dataSrc_list.txt` (118 entries), relevant lines:
  `0x1108 timeHour`, `0x1110 timeMinute` (lines 1-12), `0x2108 healthStepCount` (46),
  `0x2808 healthSleepDuration` (70), `0x2800 healthSleepDurationMinute` (71), `0x2810 healthSleepScore` (72),
  `0x4108 systemStatusBattery` (111).
- EasyFace device table for the 9 Pro (`DeviceInfo.db`, block lines 1334-1463) lists native IDs that are
  the same values byte-swapped: `0811` Hour (↔ `0x1108`), `1011` Minute (↔ `0x1110`), `0821` Current
  step count (↔ `0x2108`), `0841` Battery percent (↔ `0x4108`), **`0828` Sleep Duration** (↔ `0x2808`,
  line 1441), `1028` Sleep Score, `1828` Sleep target progress, `2028` Sleep Quality.
  There is no `0028` entry, so `healthSleepDurationMinute` is not listed for the 9 Pro.
- No 9 Pro sample calls `dataman` (they only `require` it in `ImageBarTest`).

### Time

- `MiBand9/TempControl/app/lua/main.lua:126-128` (Band 9, same Lua engine family):
  `local t = os.time()`, `os.date("%H:%M", t)` inside a `timeMinuteLow` subscription.
- `MiBand8Pro/FlyingCat/app/lua/main.lua:63`: `math.randomseed(os.time())`.

### File access from Lua

- Read: `io.open` on `/dev/uorb/...` and on `SCRIPT_PATH` files (9 Pro samples above).
- Write: `RedmiWatch4/TouchEvents/app/lua/main.lua:7`: `local tmpLogFile = '/data/tmp.log'`
  (Redmi Watch 4, not 9 Pro).
- Shell commands: on the Band 9 (non-Pro), a face runs NuttX shell commands and reads their output:
  `MiBand9/TempControl/app/lua/watchVersion.lua:6,20,23` sets `tmpLogFile = '/data/tmp_B981D51C.log'`,
  runs `os.execute("getprop ro.build.version > " .. tmpLogFile)`, then reads it with `io.lines(tmpLogFile)`.
  `memory.lua:2,20` does the same with `mw`. On the 9 Pro this is a hypothesis, but if it works, a face
  can list folders itself (`os.execute("ls -R /data/app > /data/glyco_probe.txt")`).
- Which folders a 9 Pro face may read outside its own: **not found**. The shared-folder question
  (gate 3) stays open; candidate paths are below.

### Candidate paths for files written by the band app (gate 3)

Facts:

- Installed quick apps are folders named after the package: `/data/app/<package>/` on Vela 5 emulator
  images and `/data/quickapp/app/<package>/` on the older Vela 4 "miwear" image. Source: `aiot-toolkit`
  2.0.5, `@aiot-toolkit/emulator/lib/instance/vela5.js` and `miwear5.js` (`appDir = '/data/app'`),
  `miwear.js:24` and `common.js:20` (`appDir = '/data/quickapp/app'`); `getApplist()` lists the folders in
  `appDir` (`common.js:169-177`). A Band 10 emulator guide reports the same `/data/app/<package>/`
  and a registry `/data/quickapp/apps.json` (<https://github.com/dargon682/xiaomi-band10-vela-emulator>).
  Confidence: **confirmed** for emulators.
- In the open Vela quick-app runtime (<https://github.com/open-vela/frameworks_runtimes_quickapp>,
  Apache-2.0, commit `58af216`), the "data root directory for the specified application" is the package's
  `installedPath` (`shell/xms/qwrapper.cpp:56-68`), or `${CONFIG_HAP_APP_PATH}/app/<package>` in the
  `vapp` variant (`shell/vapp/qwrapper.cpp:37-45`), with `HAP_APP_PATH` defaulting to `/data`
  (`Kconfig:186-190`). The code that maps `internal://files|cache|mass` onto that root is not in the open
  source: **not found**.
- The only `/data/mass` path seen is `/data/mass/tmp/<hash>`, in a Bluetooth transfer log
  (`interconnect测试.pdf`, page 5).

Ranked candidates for `internal://files/glyco.json` written by `com.neruaka.glycoband` (all **hypothesis**):

1. `/data/app/com.neruaka.glycoband/files/glyco.json`
2. `/data/quickapp/app/com.neruaka.glycoband/files/glyco.json`
3. `/data/app/com.neruaka.glycoband/glyco.json`
4. `/data/quickapp/data/com.neruaka.glycoband/files/glyco.json`

For `internal://cache/`, use the same roots with `cache/`. For `internal://mass/`, `/data/mass/com.neruaka.glycoband/`
is a weak guess.

## How to verify (one test face, on the band)

Build a face with a single `lvgl.Label` that shows, refreshed every 10 s by an `lvgl.Timer`:

1. `os.time()` and `os.date("%H:%M")` (proves time functions);
2. the last value received by `dataman.subscribe` for `healthStepCount`, `systemStatusBattery`,
   `healthSleepDuration` and `healthSleepDurationMinute` (shows which names fire, and the sleep unit:
   compare with Mi Fitness after a night);
3. `pcall(function() return lvgl.Arc end)` and `type(lvgl.Arc)` (tells whether `lvgl.Arc` exists);
4. the result of `io.open(p, "r")` for each candidate path above
   (`ok` / `nil` plus the error string returned as second value);
5. the lines containing `glyco` from `os.execute("ls -R /data/app > /data/glyco_probe.txt")` and the same
   for `/data/quickapp` (finds the real path if `os.execute` is allowed on the 9 Pro).

## Confidence

- `.fprj` layout, `DeviceType="367"`, `Shape="34"` Lua widget, 230 x 328 preview: **confirmed** (samples + EasyFace table).
- Physical path of the band app's files: **hypothesis** (ranked list above); install folders: **confirmed** on emulators.
- `os.execute` from a 9 Pro face: **hypothesis** (works on Band 9).
- `lvgl.Object/Label/Timer/Font("MiSans-Regular")`, `io.open`, PNG by path on 9 Pro: **confirmed** by
  samples published for this model (not run by us).
- Sleep duration available on 9 Pro to native widgets: **likely**; through `dataman` by name: **hypothesis**.
- `os.time()` on 9 Pro: **likely**. `lvgl.Arc` on 9 Pro: **hypothesis** (no evidence either way).
