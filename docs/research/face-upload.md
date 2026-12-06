# Uploading a compiled `.face` with the Mi Fitness 3.52.0i "Local watchface uploader"

Status date: 2026-12-06. Nothing here has been run on the phone or the band. The uploader rules below
come from reading the Mi Fitness mod APK offline. The archive check was rebuilt and run on this machine.

## Question

1. Which `.mwz` / `.zip` layout does the mod's "Local watchface uploader" accept? This covers structure,
   required files, manifest, compression and any signature.
2. Which editor produces such files, and does it support the Band 9 Pro (EasyFace DeviceType 367)?
3. Is there any other working way to upload a face?

## Short answer

- The uploader is a Xiaomi in-house "face designer" debug page, `com.xiaomi.fitness.watch.face.debug.designer.FaceDesignerFragment`.
  - The archive is a **plain zip**. `.mwz` is only a name: the archive is read with `java.util.zip.ZipInputStream`, and any file type can be picked (`*/*`).
  - There is **no signature or checksum inside the archive**. Confidence: **confirmed** (bytecode).
- The archive is accepted when **all** of these hold. Confidence: **confirmed** (bytecode).
  - Some `manifest.xml` exists in the tree. Only its name is checked, not its content.
  - Call `R` the directory two levels above that `manifest.xml` (its grandparent). `R` must contain:
    - an entry named `preview`;
    - an entry named `resources`;
    - an entry named `uidmap.map`;
    - at least one file whose name ends in `.bin`.
  - Only names are checked. `preview` and `resources` can be empty directories.
- If any of these is missing, the page shows "Failed to decompress the file. Please use the file exported
  directly from the editor." That is exactly what happened in CP-01: a zip holding only `.face` + `.info`
  has no `manifest.xml`.
- The `.bin` is the compiled face. The uploader overwrites 12 bytes at offset `0x28` with its own face id,
  then pushes the file to the band over BLE.
  - An EasyFace `.face` has the same layout: magic `5A A5`, numeric id at `0x28`. So **the `.face` renamed to `.bin` is the payload**.
  - Confidence: **likely**. The header layout matches. The band has not accepted one yet.
- Two switches on the page are **on by default**:
  - "Verify signature" asks a Xiaomi server for a licence for the face hash;
  - "Verify capability set" needs a `capability.json` in `R`.
  - Turn **both off** for a community face.
- Single-core and dual-core devices take different paths:
  - **Single-core** device (`Product.size.capability & 1 == 0`): local install path.
  - **Dual-core** device: the archive is uploaded as file type `"mwz"` to a Xiaomi cloud packaging task instead.
  - Which one the Band 9 Pro is: **hypothesis** (see "How to verify").
- Editor: no public editor that writes this layout was found. EasyFace and Mi Create both use the same
  closed compiler and output `.face` (+ `.info`). **Not found:** a hidden `.mwz` export in EasyFace 4.51.
  The layout (`manifest.xml`, `preview`, `resources`, `uidmap.map`, `*.bin`, `capability.json`) points to
  Xiaomi's own designer tool. Confidence for that attribution: **hypothesis**.
- Other routes, ranked:
  - **(a)** A hand-made zip in the layout above (recipe below).
  - **(b)** The m0tral community database (`miwatch.conversmod.ru/micolor/facemain?<MAC>`). It needs an
    account granted by the Telegram group admins (`@mi_watch_int`), and the host did not load in CP-01.
  - **(c)** Gadgetbridge, which has a `MiBand9ProCoordinator` and installs `.face`/`.bin` files directly.
    But it replaces Mi Fitness as the band's companion, which breaks the XMS chain. Use it only as a
    one-off test.

## Recipe (most probable)

Build the archive from the EasyFace output. Example for `ImageBarTest`:

```text
glyco-face.zip
├── preview/                 (empty directory is enough)
├── resources/
│   └── manifest.xml         (any small XML; content is not read)
├── uidmap.map               (empty file is enough)
└── face.bin                 (= the EasyFace output .face, renamed)
```

Use deflate or stored compression and ASCII names. Windows "Send to > Compressed (zipped) folder" on the
**contents** of the folder works. Zipping a parent folder also works, because the check is relative to
`manifest.xml`. Do not place `manifest.xml` at the zip root: its grandparent would then be outside the
extracted folder.

On the phone:
1. Open the "Local watchface uploader" page.
2. Turn off "Verify signature" and "Verify capability set".
3. Tap "Select the mwz/zip file" and pick the zip.

Read the page log:
- "BIN file not found!!": no `.bin` in `R`.
- "Failed to modify ID!!": the `.bin` could not be rewritten.
- `INSTALL_FAILED` / `VERIFY_FAILED` / `UNKNOWN_ERROR`: the band refused the push.

## Evidence

Source APK: the same read-only copy as in `hidden-installer.md` (sha256 `cf784094…872d`). It was
disassembled with `dexdump -d`, and resources were read with `aapt2 dump`. Methods are given as
`class.method` and dex offset.

| Fact | Where (3.52.0i) |
| --- | --- |
| Page layout `face_fragment_debug_designer`: switches "Verify signature" (`id/verify_sign`, subtitle "an authorization file will be requested from the server; required by some devices") and "Verify capability set" (`id/verify_capability`, "Requires the mwz/zip to contain a capability file"), button "Select the mwz/zip file" | `aapt2 dump xmltree --file res/layout/face_fragment_debug_designer.xml` |
| Picker: `ACTION_OPEN_DOCUMENT`, type `*/*`, chooser title "Select ZIP file" | `FaceDesignerFragment.openFile` |
| Copy of the picked Uri to a local file (no extension check), then unzip with `java.util.zip.ZipInputStream` (directories via `mkdirs`, files via `FileOutputStream`) | `vba.u(String, Uri)`, `vba.S(String, String)` called from `FaceDesignerFragment.unzipFile` |
| Search for a file named exactly `manifest.xml`, depth-first | `DialFileUtils.foundManifest` @383158 (classes12) |
| `checkUnzipFiles(path, false)`: takes `manifest.getParentFile().getParentFile()`, lists it, sets `hasPreview` (`"preview"`), `hasResource` (`"resources"`), `hasMap` (`"uidmap.map"`), `hasBin` (`endsWith(".bin")`, or the boolean argument, which is `false` here). Returns null and logs "lack of something" unless all four are true | `DialFileUtils.checkUnzipFiles(String, boolean)` @383240, 0x0000–0x00cb; argument `const/4 v1, 0` in `FaceDesignerFragment$openFile$1$1.invokeSuspend$lambda$0` |
| `null` → "Failed to decompress the file. Please use the file exported directly from the editor." | `FaceDesignerFragment.onViewCreated$lambda$8$lambda$7` 0x0005–0x000e |
| If `verifyCapability`: read `capability.json` from `R`. Empty → stop ("Capabilities file not found!!"). Else run `FaceCapabilityMatcher.matchCapability` → "Device capabilities do not match!!" | same method 0x0046–0x0068; `readCapabilityJson` |
| Both switches default to `true` | `FaceDesignerModel.<init>` (`ObservableBoolean(true)` ×2) |
| Dual-core test = `Product.size.capability & 1` | `FaceDesignerFragment.isDualCoreDevice` |
| Dual-core: `PackageTaskManager.submitPackageTask` → `BaseFaceRequest.getUploadFileInfo(..., "mwz", ...)` (cloud packaging; needs network) | `onViewCreated$lambda$8$lambda$7` 0x0069–0x00b5; `PackageTaskManager.submitPackageTask` 0x008b |
| Single-core: `directInstall` looks for a `*.bin` in `R` ("BIN file not found!!"), then `refactorFile` writes `faceId.charAt(0..11)` into bytes 40–51 ("Failed to modify ID!!" on failure). Then, if `verifySign` is off, `installBleFace` → `FaceDesignerViewModel.prepareInstall`; if on, `parseHash` (SHA-256) → `requestLicense` | `FaceDesignerFragment.directInstall`, `refactorFile` 0x0012–0x0023 |
| Face id generated as `"L"` + zero-padded number from the local face list | `FaceDesignerViewModel.getNextFaceId` |
| `description.xml` / `pkgName` reader exists but is never called | `FaceDesignerFragment.readWatchFaceId` (no `invoke` site in any dex) |
| Watchface binary header: magic `5A A5`, id string at `0x28`, name at `0x68` | Gadgetbridge `XiaomiFWHelper.parseAsWatchface` (lines 388–437) |
| EasyFace `.face` has that header | `od -t x1 -N 128 "Digital Time.face"` (MiWatchLuaWatchfaces, MiBand8Pro/DigitalTime/output) → `5a a5 34 12 …`, offset 40 = `"167210065"` |
| EasyFace binaries contain no `mwz`, `uidmap`, `manifest.xml` or `capability.json` string | `strings -a` / `strings -a -el` on `EasyFace_en.exe` and `Compiler.exe` v4.51: no match |
| EasyFace README: install route = Mi Fitness mod + online database; DB access is granted by MAC through the Telegram group | <https://github.com/m0tral/EasyFace> README, "How to install custom watchfaces" / "How to put custom watchface into MiFitness db" |
| Mi Create docs: upload at `https://miwatch.conversmod.ru/micolor/facemain?<MAC>`, access via `@mi_watch_int`, "Rename it to .bin if you are uploading to another service" | <https://ooflet.github.io/docs/quickstart/testing> |
| Gadgetbridge supports the Band 9 Pro | `devices/xiaomi/watches/MiBand9ProCoordinator.java` in <https://codeberg.org/Freeyourgadget/Gadgetbridge> |

### Offline reproduction of the archive check

Core of the Python check that re-implements `checkUnzipFiles` (nothing from the APK is run; the version
used below also prints the flags and the `.bin` header):

```python
import sys, zipfile, os, tempfile
def found_manifest(d):
    for n in os.listdir(d):
        p = os.path.join(d, n)
        if os.path.isdir(p):
            r = found_manifest(p)
            if r: return r
        elif n == "manifest.xml":
            return p
with tempfile.TemporaryDirectory() as t:
    root = os.path.join(t, "unzip"); os.makedirs(root)
    zipfile.ZipFile(sys.argv[1]).extractall(root)
    m = found_manifest(root)
    if not m: sys.exit("FAIL: no manifest.xml")
    g = os.path.dirname(os.path.dirname(m))
    if not g.startswith(root): sys.exit("FAIL: manifest.xml at zip root")
    names = os.listdir(g)
    ok = all(["preview" in names, "resources" in names, "uidmap.map" in names,
              any(n.endswith(".bin") for n in names)])
    sys.exit("PASS" if ok else "FAIL: lack of something")
```

Run on this machine, with a sample 8 Pro `.face` as the `.bin`:

```text
$ unzip -l test.zip
        0  resources/
        0  preview/
        0  uidmap.map
   233236  face.bin
       51  resources/manifest.xml
$ python3 -I check.py test.zip
check: {'preview': True, 'resources': True, 'uidmap': True, 'bin': True}
bin header ok (5AA5): True | id@0x28: b'167210065\x00\x00\x00'
PASS
$ python3 -I check.py bad.zip          # x.face + x.info at the root, as in CP-01
FAIL: no manifest.xml -> 'Failed to decompress the file'
```

## Confidence

| Claim | Level |
| --- | --- |
| Required layout, no signature in the archive, CP-01 failure cause | confirmed (bytecode) |
| Default-on switches and what they need | confirmed (layout + bytecode) |
| `.face` renamed to `.bin` is a valid payload | likely (same header) |
| The Band 9 Pro takes the single-core (local) path | hypothesis |
| The band accepts an unsigned community face pushed this way | hypothesis |
| Mi Fitness-compatible `.mwz` comes from a Xiaomi in-house designer | hypothesis; no public editor found |

## How to verify

1. **Without the band:** run the script above on the zip that will be handed over. It must print `PASS`.
2. **Archive accepted:** on the phone, after picking the zip, the page must **not** show "Failed to
   decompress…". Any later message proves the archive step passed.
3. **Single-core vs dual-core:**
   - Local path: an install progress dialog for the face appears.
   - Dual-core path: a packaging task appears in the list below the button, and an "Executing..." loader
     is shown. This needs network.
   - If it is the dual-core path, stop. The archive would be uploaded to a Xiaomi server and packaged
     there, and nothing shows that a community `.bin` survives that.
4. **Band accepts the face:** the face appears in the band's face list. If the page shows `VERIFY_FAILED`,
   the band wants a licence, and this route is closed without "Verify signature" (which needs a Xiaomi
   server licence).
