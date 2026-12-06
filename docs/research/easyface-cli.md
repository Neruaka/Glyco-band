# EasyFace command-line compiler

Status date: 2026-12-06.

## Question

Does EasyFace have a command-line compiler (gen2) that can be started from WSL through `/mnt/c/...`?
With which arguments?

## Short answer

Yes, most likely. The gen2 release archive ships a separate `Compiler.exe` (a .NET Framework executable)
that prints this usage string:

```text
Usage: Compiler -b {full path to .fprj} output {name of file.face} {id}
```

The GUI `EasyFace_en.exe` calls it with the format string `%s -b %s %s %s %d`
(compiler path, `.fprj` path, output folder, face file name, numeric id). No documentation describes the
CLI; arguments come from strings in the binaries only. Confidence: **likely**, until one real build from WSL
produces a `.face`.

## Evidence

- Latest release: v4.51 (2026-11-24), asset `EasyFace_Gen2_CompilerV451.zip`, 16 037 211 bytes,
  sha256 `70d4ee7a6f3595ac6c9a436b55798e5aa229c50542c89d49689a87a74a534d1e`
  (<https://github.com/m0tral/EasyFace/releases/tag/v4.51>; `gh release view v4.51 -R m0tral/EasyFace`).
- Archive content (`unzip -l`): `Compiler.exe` (13 033 472 bytes), `EasyFace_en.exe`, `DeviceInfo.db`
  (XML device table), `adb.exe`, `AdbWinApi.dll`, `AdbWinUsbApi.dll`. The README says to install the MSI and
  the Visual C++ 2015 x86 redistributable, then overwrite with these files
  (<https://github.com/m0tral/EasyFace>, "Installation manual").
- `Compiler.exe` is a .NET assembly: it contains `mscoree.dll` and the CLR metadata signature `BSJB`
  (`grep -c -a BSJB Compiler.exe` → 3). It embeds its libraries
  (`MiWatchCompiler.Lib.Magick.NET-Q16-AnyCPU.dll`, `MiWatchCompiler.Lib.XiaomiWatch.Common.dll`).
- Strings in `Compiler.exe` (`strings -el -n 2`):
  - `Usage: Compiler -b {full path to .fprj} output {name of file.face} {id}`
  - `Error: wrong argument size`, `build`, `repack`, `repack mode needs resource/cfg.bin + imgmap.csv`
  - `*.fprj`, `fprj files is not found by path: `, `project file is missing`, `preview file is missing`
  - `\output\`, `.info`, `------------------------------- No Errors -------------------------------`,
    `============ Errors: 1 ============`
  - `  warn: face id {0} is not a custom id `
  - emulator upload: `adb.exe`, `shell mkdir /data/app/watchface/market/{0}`,
    `push "{0}" /data/app/watchface/market/{1}/resource.bin`, `shell rm /data/app/watchface/watchface_list.json`,
    `shell reboot`, `Uploading watchface via adb into emulator..`,
    `adb util is missing, skipping to upload into emulator.`
  - rpk packing (since v4.50): `_rpk/`, `_rpk/rpk_info.json`, see `rpk-install.md`.
- Strings in `EasyFace_en.exe` (`strings -el -n 3`): `%sCompiler.exe`, `%s -b %s %s %s %d`, `%s.face`,
  `%s\%s.face`, `Compiler.exe process failed to start `, ` Failed to create OutPut folder in project folder!`.
- Device ids for `DeviceType` come from `DeviceInfo.db`: Band 9 Pro is `Type="367"` (line 1334).

## Proposed invocation from WSL (to verify)

```bash
# Windows paths are required: the compiler is a Windows program.
EF="/mnt/c/Program Files (x86)/EasyFace"            # install folder: check the real one
PRJ_WIN="$(wslpath -w "$PWD/watchface/glyco.fprj")"   # project must be on a path Windows can read
OUT_WIN="$(wslpath -w "$PWD/watchface/output")"
"$EF/Compiler.exe" -b "$PRJ_WIN" "$OUT_WIN" glyco.face 123456789
```

Open points:

- The meaning of the third argument (literal `output` in the usage string vs. a folder in the GUI format):
  try both and look for `\output\` next to the project.
- The `{id}` value: a 9-digit number seems expected (`\d{9}(?=/)` regex for market folders; sample folder
  `watchface_366269993`). What makes an id "custom" (warning above) is not documented.
- Whether it needs the MSI installed (registry, VC++ runtime) or runs from the unzipped folder alone.
- Project files on the WSL file system are reachable through `\\wsl$\...` paths returned by `wslpath -w`;
  if the compiler rejects UNC paths, copy the project to `/mnt/c/...` first.

## How to verify

1. A one-time human step on Windows (or a devops step if launching Windows tools is allowed): run the
   command above on the 9 Pro sample `MiBand9Pro/ImageBarTest` from
   <https://github.com/m0tral/MiWatchLuaWatchfaces>.
2. Go if the console prints the `No Errors` banner and a `.face` file appears; no-go if it prints the usage
   line or opens a window.
3. Compare the `.face` with one built from the GUI for the same project (`sha256sum`), to confirm the CLI
   is equivalent.

## Confidence

- A separate CLI compiler exists with `-b` build mode: **likely** (binary strings, GUI format string).
- Runs from WSL through `/mnt/c/...`: **hypothesis** (normal for Windows executables; not tried).
