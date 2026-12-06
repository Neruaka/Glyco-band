# Human checkpoints

Actions and decisions that need the project owner (band, phone, Windows tools, publishing).
Newest first. Each checkpoint has a status: `open`, `answered` or `closed`.

<!-- checkpoints go below this line -->

## CP-01 — Phone access, first watchface on the band, custom app install
- **Status:** open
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
_(pending)_

