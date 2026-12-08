# Human checkpoints

Actions and decisions that need the project owner (band, phone, Windows tools, publishing).
Newest first. Each checkpoint has a status: `open`, `answered` or `closed`.

<!-- checkpoints go below this line -->

## CP-13 — Install Orbit 1.0.1: sleep value and tap on sleep
- **Status:** closed
- **Opened:** 2026-12-08

### Why
Fixes your two messages of 2026-12-08. The sleep source is in hours, as you guessed (6.9 now reads 6 h 54), and Orbit has a new tap zone on the sleep item that should open the band's sleep page. Neither can be proven without the band. Your answer decides the v1.0.1 release. About 10 minutes.

### Steps
1. Copy `\\wsl$\kali-linux\home\fred\glyco-band\dist\faces\glyco-orbit-v1.0.1.face` to the phone (83012 bytes).
2. In Gadgetbridge: the band → App Manager (watchfaces) → **+** → pick the file. Select it on the band.
3. Wait for the next glucose reading (up to 5 minutes).
4. Compare the sleep value on Orbit with the duration on the band's own sleep screen.
5. Tap the sleep item (icon or value) on Orbit.
6. Go back to Orbit and check that glucose, age and steps still update.
7. Tap the glucose value, then the steps: nothing should happen.
8. Swipe in all four directions (also starting on the sleep item), then long-press: navigation and the watchface picker should work as before.

If the band freezes or reboots, switch to another watchface and tell us.
Do not write any glucose value.

### Question
1. Sleep on Orbit compared with the sleep screen: same / a few minutes apart (write both durations) / wrong (write both)
2. Tap on sleep: opens the sleep page / nothing happens / something else (describe)
3. Steps 6 to 8 all as expected? yes / no (describe)

### Answer
_(pending)_

## CP-12 — Install the Orbit face with bold date and age line
- **Status:** closed
- **Opened:** 2026-12-06

### Why
Your CP-11 answer: date 21 px and age line 18 px, both bolder. The bottom row, the glucose value, the time and the ring are unchanged. About 5 minutes. Your go here starts the v1.0.0 release.

| Item | v1 | CP-11 build | Now |
| --- | --- | --- | --- |
| Date | 16 px | 19 px | **21 px, demibold** |
| Age line ("il y a x min") | 14 px | 16 px | **18 px, demibold**, 13 px lower |

The age line moved 13 px down: at 18 px bold, "il y a 29 min" touched the ring marker for a high value, and "pas de données" touched the ring ends.

Before/after render (made-up values): `\\wsl$\kali-linux\home\fred\glyco-band\docs\design\renders\text-size-before-after.png`.

The bold font (`MiSans-Demibold`) has only been seen in sample code: if the band does not have it, the face falls back to the regular weight. Tell us if the date looks the same weight as before.

### Steps
1. Open the before/after render above.
2. Copy `\\wsl$\kali-linux\home\fred\glyco-band\dist\faces\glyco-orbit-test.face` to the phone (new build, 82 652 bytes).
3. In Gadgetbridge: the band → App Manager (watchfaces) → **+** → pick the file. Select it on the band.
4. Wait for the next glucose reading (up to 5 minutes) and look at the band.

Do not write any glucose value: if a photo shows one, hide it or replace it with `xxx`.

### Question
1. Date and age line: right size and bold on the band? yes / not bold / other (describe)
2. Anything cut off or touching the ring? no / yes (describe)
3. Go for the v1.0.0 release with this face? go / change first (describe)

### Answer
Answered 2026-12-06.

1. Date and age line: **yes**, right size and visibly bolder on the band.
2. Cut off or touching the ring: **no**.
3. **Go** for the v1.0.0 release with this face.

## CP-11 — Install the Orbit face with larger text
- **Status:** closed
- **Opened:** 2026-12-06

### Why
You asked for a larger date, age line and bottom row (steps, sleep, battery: values and icons). The glucose value, the time and the ring are unchanged; a test now fails if they move. This is the last check before the v1.0.0 release. About 5 minutes.

| Item | Before | After |
| --- | --- | --- |
| Date | 16 px | 19 px |
| Age line ("il y a x min") | 14 px | 16 px |
| Steps, sleep, battery values | 19 px | 22 px |
| Steps and sleep icons | 18 × 18 | 22 × 22 |
| Battery icon | 22 × 18 | 27 × 22 |

Before/after render (made-up values): `\\wsl$\kali-linux\home\fred\glyco-band\docs\design\renders\text-size-before-after.png`, also on GitHub in `docs/design/renders/text-size-before-after.png` on branch `feat/fallback-a`.

### Steps
1. Open the before/after render above and check the new sizes.
2. Copy `\\wsl$\kali-linux\home\fred\glyco-band\dist\faces\glyco-orbit-test.face` to the phone. It is a new build (82 604 bytes; updated 2026-12-06 after the review: it also waits until all weather fields of a new reading have arrived before decoding). If you already installed the 81 380-byte build, install this one instead.
3. In Gadgetbridge: the band → App Manager (watchfaces) → **+** → pick the file. Select it on the band.
4. Wait for the next glucose reading (up to 5 minutes) and look at the band.

Do not write any glucose value: if a photo shows one, hide it or replace it with `xxx`.

### Question
1. Is the date readable now? yes / still too small / too big
2. Do the age line and the bottom row (values and icons) look right, with nothing cut off or overlapping the ring? yes / no (describe)
3. Are the glucose value, the time and the ring unchanged? yes / no (describe)
4. Go for the v1.0.0 release with this face? go / change first (describe)

### Answer
Answered 2026-12-06: **change first**.

1. Date: still a bit small. Make it **2 px larger (21 px)** and use a **bold / heavier font weight**.
2. Age line ("il y a x min"): same request, **2 px larger (18 px)** and **bold / heavier**. The bottom row (steps, sleep, battery: values and icons) is fine as built.
3. Glucose value, time and ring: no remark; keep them unchanged.
4. Not yet: rebuild with the two changes above, send a new before/after render and the rebuilt face in a short checkpoint, then v1.0.0 after the owner's go.

## CP-10 — Install the Orbit face with the steps fix
- **Status:** answered
- **Opened:** 2026-12-06

### Why
In CP-09 the Orbit face showed `3 840` steps. The band stores its own data sources multiplied by 256 (like battery and weather), and Orbit showed the raw step value instead of dividing it. The rebuilt face divides steps and sleep by 256. This checkpoint checks that the steps shown are the band's own steps. About 10 minutes. Keep Gadgetbridge and Glyco Bridge running as in CP-09.

### Steps
1. Wear the band. On the band, open the steps screen (activity) and note its step count, called **A** below.
2. Copy `\\wsl$\kali-linux\home\fred\glyco-band\dist\faces\glyco-orbit-test.face` to the phone. It is a new build (79 488 bytes) that replaces the CP-09 one.
3. In Gadgetbridge: the band → App Manager (watchfaces) → **+** → pick the file. Select it on the band.
4. Wait for the next glucose reading (up to 5 minutes), then note the steps shown at the bottom of the Orbit face, called **B**.
5. Walk about 50 steps. Note the band's own count again (**A2**) and the Orbit steps (**B2**). Orbit may need up to a minute to refresh.
6. Only if B or B2 is far from A or A2: copy `\\wsl$\kali-linux\home\fred\glyco-band\dist\faces\glyco-probe4.face` to the phone, install and select it the same way, and copy the three lines that start with `steps`, `sleep` and `battery`. Then select the Orbit face again.

Step and battery counts are not glucose readings and need not be hidden. Do not write any glucose value: if a photo or a copied line shows one, replace it with `xxx`.

### Question
1. A, B, A2, B2 (four numbers). Do the Orbit steps match the band's own steps? yes / no (describe)
2. If you ran step 6: the `steps`, `sleep` and `battery` lines of the probe.
3. Anything else wrong on Orbit (time, date, value, arrow, age, ring, battery)? none / describe.

### Answer
Answered 2026-12-06.

1. The new Orbit build was installed through Gadgetbridge. **Yes, the Orbit steps match the band's own steps**, before and after a short walk; Orbit follows the band's count. The exact four numbers were not written down.
2. Step 6 was not needed.
3. Anything else wrong on Orbit: **none** (time, date, value, arrow, age, ring and battery look right).

## CP-09 — Switch the band to Gadgetbridge and test the weather channel
- **Status:** closed
- **Opened:** 2026-12-06

### Why
You chose fallback A (CP-07): the phone app turns each xDrip+ reading into "weather" that Gadgetbridge pushes to the band, and our watchface decodes it. This checkpoint starts the few-day Gadgetbridge trial you accepted and tests the channel with a made-up reading, then with your real readings. The full procedure, sources and risks are in `docs/research/gadgetbridge-setup.md`. About 45 minutes, then normal wear for a few days.

**Never tap "Unpair" / "Remove device" in Mi Fitness and never clear its storage**: that invalidates the band key and forces a factory reset of the band.

### Steps
**A. Prepare (Mi Fitness still connected)**
1. Open Mi Fitness mod and let it sync completely (pull down on the main screen, wait until it finishes). Anything not synced now may never reach Mi Fitness.
2. Get the band key. In a Kali (WSL) terminal, run the command below. It searches Mi Fitness's own log files on the phone and prints at most one line:
   `adb shell "grep -h -o -E '(encryptKey|token|authKey|huamiAuthKey)[\":= ]+[0-9a-fA-F]{32}' /sdcard/Android/data/com.xiaomi.wearable/files/log/*.log" | tail -n 1`
   The key is the 32 hexadecimal characters at the end. **It is a secret: do not paste it in this file, a commit, a message or any project file.** Keep it only long enough to type it in step 7.
3. If the command prints nothing or an error, stop here and answer question 1 with what it printed (without any key). The other way to get the key needs your Xiaomi password in a third-party tool; the team will not suggest it unless you ask.

**B. Switch to Gadgetbridge**
4. Install Gadgetbridge from F-Droid (https://f-droid.org/packages/nodomain.freeyourgadget.gadgetbridge/).
5. Settings → Apps → Mi Fitness → Force stop. Then in the same screen: Permissions → Nearby devices → Don't allow; and Settings → Notifications → Device & app notifications (notification access) → Mi Fitness → off.
6. Open Gadgetbridge, grant what it asks (Bluetooth, notifications, location if asked), then tap **+** (Connect new device), choose the Smart Band 9 Pro.
7. When asked, enter the key as `0x` followed by the 32 characters.
8. Check over the next hour: steps count, heart rate, a test notification reaches the band.

**C. Test the channel with a made-up reading**
9. Reinstall our phone app (same signature, keeps its settings): `adb install -r ~/glyco-band/android/app/build/outputs/apk/debug/app-debug.apk`.
10. Copy `\\wsl$\kali-linux\home\fred\glyco-band\dist\faces\glyco-probe4.face` to the phone. In Gadgetbridge: the band → App Manager (watchfaces) → **+** → pick the file. Select it on the band.
11. Open Glyco Bridge, tap **START**, check that it says Gadgetbridge is installed, then tap **Send test reading** (sends a made-up 123).
12. After 30 seconds, take a photo of the probe screen (raw values, decoded line or rejection reason, age).

**D. Real readings and the real watchface**
13. In xDrip+: Settings → Inter-app settings → **Broadcast locally** → on. If Glyco Bridge shows no xDrip+ reading after the next sensor value (5 minutes), also turn on "Broadcast without permission" (or similarly named option) in the same menu.
14. After a real reading arrives, take another photo of the probe.
15. Install `\\wsl$\kali-linux\home\fred\glyco-band\dist\faces\glyco-orbit-test.face` the same way as step 10 and select it. Take a photo. This is the first test of the real design; parts of it may be wrong.
16. Wear the band normally for a few days with Gadgetbridge. Note anything odd (missing steps or sleep, disconnections, battery).

### Question
1. Key search (step 2): found / nothing printed / error (text, **never the key**).
2. Gadgetbridge pairing: worked / failed (message). Steps, heart rate, notifications: ok?
3. Probe after the test reading: photo or transcription.
4. Probe after a real reading: decoded line and age, with the glucose value replaced by `xxx` (this repository is public: never write a real reading here, and do not add photos that show one).
5. Orbit: description of what looks right and wrong (no photo or text showing a real reading).
6. After a few days: Gadgetbridge acceptable as the band's companion? yes / no / with issues (list).

### Answer
Partial answer, 2026-12-06. Item 6 comes after a few days of normal wear.

1. Key search: **found** (one line). The key was typed into Gadgetbridge and is not written anywhere in the project.
2. Gadgetbridge pairing: **worked**, the band shows as connected. Gadgetbridge could not be installed from the phone browser ("App blocked to protect your device"); it was installed from the F-Droid APK with `adb install`. Steps, heart rate and notifications through Gadgetbridge: not confirmed yet, reported with item 6.
3. Probe v4 after the test reading (made-up value 123):

utc 2026-12-06 15:42:42
aqi=31488 (CurrentAirQualityIndex)
uv=1024 (CurrentUVIndex)
temp=3840 (CurrentTemperature)
hum=10752 (CurrentHumidity)
max=1536 (TodayTemperatureMax)
min=9984 (TodayTemperatureMin)
dec g=123 t=4 h=15 m=42 d=6 c=39 ok
sgv 123 Flat age 42s
rm tmp: /data/glyco_probe.tmp: Unknown
dataman: true

4. Probe v4 after a real reading (xDrip+ "Broadcast locally" on; new readings arrive and display). Values that reveal the reading are replaced by `xxx`:

utc 2026-12-06 15:44:55
aqi=xxx (CurrentAirQualityIndex)
uv=1280 (CurrentUVIndex)
temp=3840 (CurrentTemperature)
hum=11008 (CurrentHumidity)
max=1536 (TodayTemperatureMax)
min=xxx (TodayTemperatureMin)
dec g=xxx t=5 h=15 m=43 d=6 c=xxx ok
sgv xxx FortyFiveUp age 115s
rm tmp: /data/glyco_probe.tmp: Unknown
dataman: true

5. Orbit test face (`glyco-orbit-test.face`), installed through Gadgetbridge, about 4 minutes after that reading:
   - Right: time on top (`16:47`, local time) and the date in French (`dim. 6 déc.`); the glucose value in large teal digits in the centre, inside the ring; the trend arrow under it (↗, matching FortyFiveUp); the age line `il y a 4 min`; the ring with the in-range zone in teal, a marker on the arc at the value, and the rest of the track in grey; battery `55 %` at the bottom right. The overall look matches the mockup.
   - Wrong: **steps show `3 840`**, but the band itself has counted almost nothing today (it was not worn this morning). `3840` is exactly the raw `CurrentTemperature` value of the weather channel (hour 15 × 256), so the steps widget probably reads the weather temperature field instead of the band's own step counter. **Owner requirement: the steps shown must be the band's own steps.**
   - Sleep shows `--` (no data yet; to be checked after a night).
   - Note on the owner's weather message: this encoding uses all six weather fields (temperature, humidity, today's min and max included), so there is no room left for the real weather as it stands. Please confirm in a checkpoint whether real weather can be kept, as the message asks.

## CP-08 — Install and open our band app (gates 1, 2 and 3)
- **Status:** closed
- **Opened:** 2026-12-06

### Why
You agreed (CP-07) to try our own band app. This checkpoint installs it from the hidden "Third App Support" page and opens it once. If it opens, the same session also tests gate 2 (the phone app talks to it) and gate 3 (the probe watchface finds the file it writes). If it crashes like the catalogue apps, you remove it and we switch to the Gadgetbridge fallback. About 20 minutes.

### Steps
1. **First**, open Glyco Bridge on the phone and tap **STOP**, so the phone does not try to launch the band app every 30 seconds while we test it.
2. Copy `\\wsl$\kali-linux\home\fred\glyco-band\dist\rpk\glycoband-0.1.0.rpk` to the phone (Downloads folder, for example).
3. In Glyco Bridge, tap **Open band app installer**. On "Third App Support": tap "click to input package name", type `com.neruaka.glycoband`, confirm.
4. Tap "install third app" and pick `glycoband-0.1.0.rpk`. Write down any message the page shows (success, error code, nothing).
5. On the band, open the app list and scroll to the end. If our app appears (name "Glyco" or the package name), open it **once**.
6. **If the band shows a black screen or reboots:** wait until it is back, then on the phone go to the same page, enter `com.neruaka.glycoband`, tap "uninstall third app". Stop here and answer.
7. **If the app opens:** take a photo of its screen. Then, in Glyco Bridge, tap **START**, leave the app open on the band and wait 2 minutes. Take another photo of the band app screen, and note what Glyco Bridge shows (scroll if the status text is hidden).
8. Still only if the app opened: install `glyco-probe3.zip` again from the local uploader (as in CP-06), wait 30 seconds and take a photo of page 1.
9. Tap **STOP** in Glyco Bridge when you are done.

### Question
1. Install message on the "Third App Support" page (step 4).
2. Did the app appear in the band app list? yes / no.
3. Opening it: opens / black screen and reboot / other (describe).
4. If it opened: what its screen shows before and after START (photos or transcription), and what Glyco Bridge shows.
5. If it opened: page 1 of the probe (lines with `ok` or `glyco`).

### Answer
Answered 2026-12-06.

1. Install message: the install from "Third App Support" **succeeded** (no error shown).
2. App in the band app list: **yes**.
3. Opening it: **black screen, then the band reboots**, the same behaviour as the catalogue apps. The app was then removed with "uninstall third app" on the same page.
4. Not applicable (the app did not open).
5. Not applicable.

## CP-07 — Two decisions: try our own band app, and the fallback if band apps cannot run
- **Status:** closed
- **Opened:** 2026-12-06

### Why
The catalogue apps crash your band (black screen, reboot). Research (`docs/research/gate1-crash.md`) says the most likely cause is a reduced quick app runtime on the global 9 Pro firmware, but that is not proven: our band app is much simpler (plain JavaScript) and could still run. Only a real try settles gate 1. If band apps cannot run, the best fallback found (`docs/research/lua-data-channels.md`) feeds the watchface through the band's weather fields, but only Gadgetbridge can push custom weather, and Gadgetbridge replaces Mi Fitness as the band's companion app. These are your decisions; nothing is done before you answer. No steps, only answers.

### Question
1. **Try our own band app?** After CP-05 (installer page opens), you would install our `.rpk` from that page and open it once on the band. Risk: the same black screen and reboot as the catalogue apps; the band survived three such reboots, and the app can be removed from the same page. Options: yes / no / yes, but only after the probe results (CP-06).
2. **If band apps cannot run, which way?**
   - **A. Gadgetbridge + weather channel:** a small phone app turns each glucose reading into "weather" (for example air quality index = glucose, temperature = trend) that Gadgetbridge pushes to the band; our watchface shows it. Gadgetbridge replaces Mi Fitness while it is paired: steps, sleep and heart rate then go to Gadgetbridge (open source, local, Xiaomi support marked experimental), your Mi Fitness history stays in the Xiaomi cloud, and you can switch back by pairing Mi Fitness again. The team would first ask you to test Gadgetbridge for a few days.
   - **B. Change watch** (the guide's plan D, for example Bangle.js 2, which already has a glucose widget).
   - **C. Stop here** and publish what works (the watchface and the research) as is.
   - Or describe another preference.

### Answer
Answered 2026-12-06.

1. Try our own band app: **yes, after the probe results**. The probe v3 results are now in CP-06, so the team may prepare the install checkpoint (install from the hidden page, open once on the band, remove from the same page if it crashes).
2. If band apps cannot run: **A. Gadgetbridge + weather channel**. The owner accepts testing Gadgetbridge for a few days first, as proposed.

## CP-06 — Install probe v3 (where band apps live, system info, weather fields)
- **Status:** closed
- **Opened:** 2026-12-06

### Why
CP-04 proved the watchface route. Our band app was embedded in the probe face but the band did not install it, so gate 1 now goes through the hidden install page (CP-05). Probe v3 (it replaces v2) lists the band's folders and basic system information with `io.popen` (read only), reads the folder of the WatchDripXiaomi app you found (where band apps keep their files, and why they crash), and shows the raw values of the band's weather fields (needed for the fallback in CP-07). About 5 minutes.

### Steps
1. Copy `\\wsl$\kali-linux\home\fred\glyco-band\dist\upload\glyco-probe3.zip` to the phone. (The team already compiled and packed it; nothing to build.)
2. Mi Fitness mod → Local watchface uploader, both switches off, select the zip.
3. On the band, wait 30 seconds on the watchface. The screen flips between 3 pages every 10 seconds: take a photo of each page.
4. Put your usual watchface back if you want.

### Question
1. Installed? yes / no (message).
2. Transcribe the three pages (or as much as you can read): page 1 (`SCRIPT_PATH`, `ls /`, `ls /data`, lines with `glyco` or `watchdrip`), page 2 (`ls /bin`, `uname`, `ps`, the watchdrip folder and manifest), page 3 (every `name=value` weather line).

### Answer
Partial answer, 2026-12-06: **probe v2** (installed before this checkpoint switched to v3). Probe v3 comes next.

1. Probe v2 installed: **yes**, through the local path, no error.
2. Probe v2 screen after 30 s (one photo, the whole output fits on screen; `..` marks lines cut by the probe itself, `…` marks text cut at the screen edge):

time 16:01:23 t=1796569283
SP /data/app/watchface/market/L0000000003//lua/
os.execute:true popen:true time:true
ls /: 62b exec 0
/: data/ dev/ etc/ log/ mnt/ proc/ system/ tmp/ var/
ls /data: 168b exec 0
/data: glyco_probe.tmp quickapp/ cache/ media_manage_data.bin app/ power_event/
ls -R /data/app: 12692b exec 0
..face/market/L0000000003/lua/glyco.lua
..om.neruaka.glycoband.release.0.1.0.rpk
..om.neruaka.glycoband.release.0.1.0.rpk
ls -R /data/quickapp: 53b exec 0
no file at #1,2,3,4,5,6,7,8,9,10 ; /data/app/com.neruaka.glycoband/files/glyco.json: Unknown error 2
no file found

- No line contains `watchdrip`.
- Two lines mention our band app package (`…om.neruaka.glycoband.release.0.1.0.rpk`), so the `.rpk` does reach the band inside `/data/app`, even though no app appears in the band app list. This corrects the guess in the CP-04 answer that the app was probably not embedded.
- `/data` contains `glyco_probe.tmp`.

**Probe v3**, 2026-12-06 (this completes the answer).

1. Probe v3 installed: **yes**, through the local path, no error.
2. The three pages, transcribed from photos (`..` = cut by the probe, `…` = cut at the screen edge). The device name in `uname` ends with part of the band's hardware address; it is masked here.
   - Page 1:
     ```
     p1/3
     time 16:05:28 t=1796569528
     SP /data/app/watchface/market/L0000000001/lua/
     os.execute:true popen:true time:true
     ls /: 62b exec 0
      /: data/ dev/ etc/ log/ mnt/ proc/ system/ tmp/ var/
     ls /data: 168b exec 0
      /data: glyco_probe.tmp quickapp/ cache/ media_manage_data.bin app/ power_event/
     ls -R /data/app: 12814b exec 0
     ..face/market/L0000000001/lua/glyco.lua
     ..om.neruaka.glycoband.release.0.1.0.rpk
     ..face/market/L0000000003/lua/glyco.lua
     ls -R /data/quickapp: 53b exec 0
     no file at #1,2,3,4,5,6,7,8,9,10 ; /data/app/com.neruaka.glycoband/files/glyco.json: Unknown error 2
     no file found
     ```
   - Page 2:
     ```
     p2/3
     ls /bin: ..nil/65280 no out
     uname -a: 80b exec 0
      NuttX Xiaomi Smart Band 9 Pro [masked] 0.0.0 ae7148730e Nov 27 2025 18:29:31 arm ap…
     ps: 3512b exec 0
      PID GROUP PRI POLICY TYPE NPX STATE EVENT SIGMASK STACK USED FILLED CPU COMMAND
      0 0 0 FIFO Kthread N-- Ready 00000000 0
     help: 2018b exec 0
      help usage: help [-v] [<cmd>] . dmesg kill poweroff time [ echo losetup printf timedatectl ? env ln ps true basename exe…
     watchdrip dir: not found
     ```
   - Page 3:
     ```
     p3/3
     weather data sources (raw)
     Temperature=768
     TemperatureFeel=nil
     Humidity=20480
     Weather=0
     AirQualityIndex=16896
     AirQualityLevel=nil
     UVIndex=256
     Pressure=265728
     WindSpeed=nil
     ChanceOfRain=nil
     weatherTemperatureUnit=0
     weatherTodayTemperatureMax=1024
     weatherTodayTemperatureMin=-512
     ```
   - Observation, not verified: every non-nil weather value is a multiple of 256. Divided by 256 they give 3, 80, 66, 1, 1038, 4 and -2, which look like plausible current weather (°C, %, AQI, UV, hPa, max, min). The raw values may be the real value shifted left by 8 bits.

## CP-05 — Reinstall Glyco Bridge with your signature, open the installer page
- **Status:** closed
- **Opened:** 2026-12-06

### Why
The app on your phone is a test build signed with a generic key. The new build carries your signature, the same as the band app (checked: same certificate fingerprint), which gate 2 needs. Android refuses to replace an app signed with a different key, so the old one must be removed first; the team's tools are not allowed to do that on your phone. This checkpoint also checks that the hidden "install third app" page of Mi Fitness opens from our app. Nothing gets installed on the band. About 10 minutes. You can do it before or after CP-04.

### Steps
1. On the phone: Settings → Apps → Glyco Bridge → Uninstall.
2. In a Kali (WSL) terminal, run: `adb install ~/glyco-band/android/app/build/outputs/apk/debug/app-debug.apk` and check that it prints `Success`.
3. Open Glyco Bridge, tap **Start**, and allow notifications. If Mi Fitness asks whether Glyco Bridge may access your band, allow it and note the exact wording.
4. Note what the status area of Glyco Bridge shows (band found or not, permission, last send result). Leave the phone unlocked for 3 minutes.
5. Tap **Open band app installer**. Note whether a Mi Fitness page opens with fields or buttons like "input package name", "install third app", "go third app list". **Do not tap install.** Take a screenshot of that page if you can, then press Back.
6. Write below the time (HH:MM) at which you did step 3, so the team can read the matching logs.

### Question
1. `adb install`: Success? yes / no (message).
2. Any Mi Fitness permission dialog? no / yes (exact wording, what you chose).
3. Glyco Bridge status after 3 minutes: what does it show?
4. Installer page: opened? yes / no / error (text). Which buttons does it show?
5. Time of step 3.

### Answer
Answered 2026-12-06.

1. `adb install`: done; the new Glyco Bridge build is installed and runs (the old build was uninstalled first).
2. Mi Fitness permission dialog: none reported.
3. Glyco Bridge status, read from the screen with `uiautomator dump` because **the status text is hidden under the top app bar** (Android 17, Pixel 9 Pro XL; edge-to-edge insets are probably not applied):
Service: running
Nodes: 1 (Xiaomi Smart Band 9 Pro, masked node id)
Permission: -
Last send: 15:56:33 FAIL checkPermission: AppNotInstalledException: app not installed

Buttons visible: START, STOP, SEND NOW, OPEN BAND APP INSTALLER.
4. Installer page: **opened**. Mi Fitness page titled "Third App Support", with four buttons: "click to input package name", "install third app", "uninstall third app", "go third app list". Nothing was tapped; Back was pressed.
5. Time of step 3: about **15:56** (local time, Europe/Paris); the first send attempt is logged at 15:56:33.

## CP-04 — Install the sample, then the probe watchface (gates 1 and 3)
- **Status:** closed
- **Opened:** 2026-12-06 (rewritten after the CP-01 answer)

### Why
CP-01 showed that the Mi Fitness mod uploader refuses a zip of the `.face` and `.info`. The team found the layout it expects (see `docs/research/face-upload.md`) and wrote a script that packs a `.face` into it. First we check the route with the known-good sample, then we install the probe watchface, which carries our band app inside it: one install tests gate 1 (does the band accept our app?) and gate 3 (which files can the watchface read?). The band app will show "waiting" because the phone app cannot talk to it yet; that is expected. About 30 minutes.

### Steps
1. Write below the full Windows path of the EasyFace folder that contains `Compiler.exe` (for example `C:\Program Files (x86)\EasyFace\`). Next time the team will compile faces itself.
2. Open a WSL (Kali) terminal and run:
   `~/glyco-band/watchface/tools/make-mwz.sh "/mnt/c/glyco/<path to>/MiBand9Pro/ImageBarTest/output/<name>.face"`
   It prints the path of a new `.zip` under `~/glyco-band/dist/upload/`.
3. Copy that `.zip` to the phone (for example with Windows Explorer from `\\wsl$\kali-linux\home\fred\glyco-band\dist\upload\`, then USB or any file transfer you trust).
4. On the phone, open Mi Fitness mod → Local watchface uploader. **Turn off** "Verify signature" and "Verify capability set". Tap "Select the mwz/zip file" and pick the zip.
5. Watch the progress. If a task appears in the list under the button with "Executing..." (the app is sending the file to a Xiaomi server to rebuild it, instead of sending it to the band), stop and note the exact text: the team will check first that this is acceptable to you. If the page shows `VERIFY_FAILED`, note it.
6. If the sample shows on the band: go on. If not, write the exact error and stop here.
7. In Windows Explorer, copy the folder `\\wsl$\kali-linux\home\fred\glyco-band\dist\watchface-spike\GlycoSpike` to `C:\GlycoSpike`. Open `C:\GlycoSpike\GlycoSpike.fprj` in EasyFace (version 4.50 or newer: Help → About) and build it. Copy the build log text, especially any line with "App found" or "Rpk".
8. Pack and install it like the sample (steps 2 to 5), using `/mnt/c/GlycoSpike/output/<name>.face`.
9. On the band, wait 30 seconds on the watchface and take a photo of the screen (numbered lines `1 ok ...` / `1 -- ...`, a "discovery" line, a line starting with `os.execute:`).
10. Open the band app list, scroll to the end, and note whether an app "Glyco" (or `com.neruaka.glycoband`) appeared. If it did, open it and take a photo.
11. Put your usual watchface back if you want.

### Question
1. EasyFace folder with `Compiler.exe`: full path.
2. Sample: did the uploader accept it, and does it show on the band? yes / no (exact message).
3. Did any cloud / packaging message appear? no / yes (exact text).
4. Probe face: build log lines, photo or description of the screen.
5. Band app list: did our app appear? yes / no. If yes, what does its screen show?

### Answer
Answered 2026-12-06.

1. EasyFace folder: `C:\Users\nerua\Documents\Projets-Dev\Easyface\` (WSL: `/mnt/c/Users/nerua/Documents/Projets-Dev/Easyface/Compiler.exe`). `Compiler.exe` file version **4.51.0.0**. Note: Help → About shows the GUI version only ("EasyFace 0.9.0 Version (EN v1.0.1)"); the compiler version comes from the file properties.
2. Sample (`ImageBar Test`): **yes**. `make-mwz.sh` printed `PASS`, the uploader accepted the zip with both switches off, it took the **local install path** (no packaging task, no "Executing..."), and the face shows on the band.
3. Cloud / packaging message: **no**, for both the sample and the probe.
4. Probe face:
   - No build log window was found. EasyFace only showed a summary: "Dial name: Glyco spike", "Dial type: Normal", "Dial operating environment requirements: Device Version ≥ 7.1.0".
   - Output: `Glyco spike.face` = **33,792 bytes**, `Glyco spike.info` = 176 bytes. For comparison, the packed sample zip is 95,777 bytes and the packed probe zip 19,846 bytes, so the band app was **probably not embedded**. `make-mwz.sh`: `PASS`, header `5AA5`, id at 0x28 `167210065`.
   - Installed through the local path without error. Screen after 30 s (transcribed from a photo; long paths are cut at the screen edge):
     ```
     time 15:41:56 t=1796568116
     SCRIPT_PATH ..L00000000002//lua/
     os.execute:true popen:true time:true
     exec nil/65280 no out
     1 -- /data/app/com.neruak…
     2 -- /data/quickapp/app/c…
     3 -- /data/app/com.neruak…
     4 -- /data/quickapp/data/…
     5 -- /data/app/com.neruak…
     6 -- /data/app/com.neruak…
     7 -- /data/quickapp/app/c…
     8 -- /data/mass/com.nerua…
     9 -- /data/app/com.neruak…
     10 -- /data/quickapp/app/c…
     no file found
     ```
5. Our band app: **no**, nothing named "Glyco" or `com.neruaka.glycoband` in the band app list. The end of the list reads: Compass, Flashlight, Focus, **WatchDripXiaomi**, Calculator (label in Chinese). A third-party app "WatchDripXiaomi" is already installed on the band: the owner installed it from the mod catalogue ("Available" list).

**Correction to the earlier gate 1 input:** none of the apps the owner installed from the mod catalogue work. Wallet, Calculator and WatchDripXiaomi all install, but opening any of them gives a black screen, then the band reboots completely. The WatchDrip companion app on the phone does not work either. `human/INPUTS.md` section 2 is updated accordingly. The owner will not open these apps again unless asked.

## CP-03 — Fix the Android signing settings
- **Status:** closed
- **Opened:** 2026-12-06

### Why
The Android build cannot sign the app: Gradle reports "keystore password was incorrect" for the key `glyco` in `android/glyco.jks`. The team never reads signing files, so only you can fix this. The phone app and the band app must carry the same signature, otherwise they cannot talk (gate 2). About 10 minutes.

### Steps
1. In a WSL terminal, run `keytool -list -v -keystore ~/glyco-band/android/glyco.jks` and type the keystore password you chose. Check that it opens and that an alias named `glyco` is listed.
2. Open `~/glyco-band/android/keystore.properties` in a text editor (from Windows: `\\wsl$\kali-linux\home\fred\glyco-band\android\keystore.properties`). It must contain exactly four lines: `storeFile=glyco.jks`, `storePassword=...`, `keyAlias=glyco`, `keyPassword=...`.
3. Check the two passwords. In this file format, a backslash `\` must be written as `\\`, and `#`, `!`, `:` and `=` inside a value are safest preceded by a backslash. Remove any space at the end of a line. If you never set a separate key password, `keyPassword` is the same as `storePassword`.
4. Save the file. Do not paste any password anywhere else.
5. Optional check: in the same terminal, run `cd ~/glyco-band/android && ./gradlew assembleRelease` and note whether it ends with "BUILD SUCCESSFUL".
6. Confirm that `band-app/sign/release/certificate.pem` was exported from this same `glyco.jks` (as in the guide, section 2.3). If you are not sure, say so.

7. Unlock the phone, open the app "Glyco Bridge" (installed by the team), tap **Start**, and allow notifications when Android asks. Leave the phone unlocked for 3 minutes so the team can read the app's logs. The band shows nothing yet; that is expected.

### Question
1. Does `./gradlew assembleRelease` end with "BUILD SUCCESSFUL"? yes / no / not tried.
2. Were the band app `.pem` files made from this same `glyco.jks`? yes / no / not sure.
3. Did you tap Start in Glyco Bridge? yes / no. Did a dialog other than the notification permission appear? If so, what did it say?

### Answer
Answered 2026-12-06.

1. `./gradlew assembleRelease`: **yes**, "BUILD SUCCESSFUL". The keystore opens with the owner's password (one entry, alias `glyco`, PKCS12); `keystore.properties` was corrected.
2. Band app `.pem` files made from this same `glyco.jks`: **not sure**.
3. Glyco Bridge: **yes**, Start tapped and notifications allowed; the phone was left unlocked. No other dialog was reported.

## CP-02 — Two quick checks and one permission for installing the band app
- **Status:** closed
- **Opened:** 2026-12-06

### Why
Installing our own band app is the main unknown of gate 1. Mi Fitness contains an official developer page to install third-party band apps (`Third-party apps → Install third app`), but in most builds no menu leads to it. A small open source tool (MIT) can open that page over adb by starting a tiny helper program on the phone, inside the Mi Fitness mod. It does not change any setting and does not touch your data, but it goes further than "install our APK and read logs", so it needs your permission. About 5 minutes.

### Steps
1. On the phone, open Mi Fitness mod → Profile → About. Look for a "Debug" (or "Developer") entry. If you see none, tap the app version line 7 times and look again.
2. If a Debug entry appears, open it and note whether it shows "Third-party apps". Do not install anything yet.
3. On the band, open the app list and scroll to the very end. Note whether Wallet and Calculator are the last items, or mixed with the built-in apps.

### Question
1. Debug entry in Mi Fitness mod: yes, with "Third-party apps" / yes, without it / no.
2. Wallet and Calculator: at the very end of the band app list / mixed with built-in apps.
3. May the team open the hidden install page over adb with the helper program (it starts inside the Mi Fitness mod process; nothing is installed on the band until you are told in a later checkpoint)? yes / no.

### Answer
Answered 2026-12-06.

1. Debug entry in Mi Fitness mod: **no**. Tapping the version line several times did not enable any debug or developer entry.
2. Wallet and Calculator: **at the very end** of the band app list.
3. Helper program over adb to open the hidden install page: **yes**. Nothing may be installed on the band until a later checkpoint says so.

## CP-01 — Phone access, first watchface on the band, custom app install
- **Status:** closed
- **Opened:** 2026-12-06

### Why
Three answers unblock the next milestone: whether the team may use wireless adb on your phone, whether the EasyFace toolchain can put a custom watchface on your band (needed for gate 3), and how a custom `.rpk` gets installed on the band (needed for gate 1). About 30 minutes.

### Steps
1. Open `human/INPUTS.md`, section 6, and set "Team may install the APK and read logs" to `yes` or `no`.
2. On Windows, install EasyFace from https://github.com/m0tral/EasyFace (the `.msi`, then the Visual C++ 2015 x86 redistributable, then replace the files with the "gen2 compiler" archive of the latest release). Run it as administrator.
3. In EasyFace, open the sample `MiBand9Pro/ImageBarTest` from https://github.com/m0tral/MiWatchLuaWatchfaces and build it.
4. Upload the built `.face` to the community watchface database with your editor access, then install it on the band from Mi Fitness mod.
5. Write down what the band shows.
6. If the mod community answered your question on installing an `.rpk` from a file, copy their answer below (no personal data).

### Question
1. adb: yes / no.
2. EasyFace: does the sample build? yes / no (error text). Does it display on the band? yes / no / something else (describe).
3. Where did the built `.face` file land on Windows (folder path)?
4. Custom `.rpk` install: the method you were given, or "no answer yet".

### Answer
Answered 2026-12-06.

1. adb: **yes**. Run `adb devices` first; open a checkpoint if the phone is not listed.
2. EasyFace: **the sample builds**. `MiBand9Pro/ImageBarTest` opened and was saved/built without error, and the `output` folder contains exactly two files: a `.face` and a `.info`. EasyFace offers no other export format (no `.zip`, no `.mwz`). **It is not on the band yet**, because both install routes failed:
   - The upload page from the Mi Create docs (`miwatch.conversmod.ru/micolor/facemain?<MAC>`) does not load at all: "This site can't be reached".
   - Mi Fitness mod v3.52.0 has a **"Local watchface uploader"** that only accepts `.zip` or `.mwz` files. A `.zip` made by hand from the contents of `output` (the `.face` and `.info` at the root) is refused with: *"Failed to decompress the file. Please use the file exported directly from the editor."*
3. Built `.face` location: the project's `output` folder, next to the `.fprj` (under `C:\glyco\…\MiBand9Pro\ImageBarTest\output\`).
4. Custom `.rpk` install: no answer from the mod community, and the owner does not expect one.

Next steps for the team: find out what a valid `.mwz` (or accepted `.zip`) is and which editor produces it, or another working upload route; this also blocks CP-04. Note: the Linux distribution is Kali, so Windows paths are `\\wsl$\kali-linux\home\fred\…`, not `\\wsl$\Ubuntu\…` (CP-03 and CP-04).
