# Hidden rpk installer in Mi Fitness 3.52.0i

Status date: 2026-12-06. Nothing here has been run on the phone. All facts come from reading the APK offline.

## Question

What is the exact recipe for opening the hidden `ThirdAppDebugFragment` of the Mi Fitness mod 3.52.0i,
with the obfuscated names checked, and what must devops write in `scripts/` for it?

## Short answer

- The page exists in 3.52.0i, and no screen of the app opens it. Its only caller, `XmsManagerImpl.gotoDebugPage`,
  is never called. Confidence: **confirmed** (bytecode).
- It is shown by the exported activity `com.xiaomi.fitness.baseui.common.CommonBaseActivity`, which reads a
  Parcelable extra `"fragment_param"` of type `com.xiaomi.fitness.baseui.common.FragmentParams`.
- `FragmentParams` has a **public, non-obfuscated constructor** `(String className, Bundle bundle,
  boolean backAble, boolean isResizeMode)`. This means the obfuscated builder (`FragmentParams$b`) is not
  needed. The builder names `e(Class)` and `b()` used by the community tool are still valid in 3.52.0i.
- Two ways to send that Intent:
  - **A.** A dev-only `app_process` helper that loads the Mi Fitness APK (the community method).
  - **B.** A debug-only button in our own Android app that sends the Intent with a small Parcelable that has
    the same class name and the same parcel layout (public APIs only).
  Both are **hypothesis** until run. A is closer to a proven method; B avoids hidden Android APIs.
- Once the page is open: tap "click to input package name", enter `com.neruaka.glycoband`, tap
  "install third app", then pick the `.rpk` in the system document picker.

## Evidence

### Source APK

```text
$ adb shell pm path com.xiaomi.wearable
package:/data/app/~~.../com.xiaomi.wearable-.../base.apk
$ adb pull <that path> base-3.52.0i.apk           # read-only copy, kept outside the repository
$ sha256sum base-3.52.0i.apk
cf784094d8e998571e584f20649e0e362951ce65446dc048ccd0c088c363872d  base-3.52.0i.apk
```

Disassembled with `~/Android/Sdk/build-tools/35.0.0/dexdump -d classesN.dex` (13 dex files), and the
manifest with `aapt2 dump xmltree --file AndroidManifest.xml`. The APK was not installed or run.

### Classes and members (3.52.0i)

| Item | Where | Finding |
| --- | --- | --- |
| `com.xiaomi.xms.wearable.ui.debug.ThirdAppDebugFragment` | `classes2.dex` | extends `com.xiaomi.fitness.baseui.view.BaseBindingFragment`; public no-arg constructor |
| `com.xiaomi.xms.wearable.XmsManagerImpl.gotoDebugPage(Activity)` | `classes2.dex` | builds `new FragmentParams$b().e(ThirdAppDebugFragment.class).b()` and opens it; no call site in any dex (searched all 13 dumps for `gotoDebugPage`) |
| `com.xiaomi.fitness.baseui.common.FragmentParams` | `classes9.dex` | `implements Parcelable, Serializable`; fields `className: String`, `bundle: Bundle`, `backAble: boolean`, `isResizeMode: boolean`; public constructor `<init>(String, Bundle, boolean, boolean)` stores them in that order |
| `FragmentParams.writeToParcel` | `classes9.dex` | `writeByte(backAble)`, `writeBundle(bundle)`, `writeString(className)`, `writeByte(isResizeMode)` |
| `FragmentParams$b` (builder) | `classes9.dex` | methods `a(boolean)`, `b(): FragmentParams`, `c(Bundle)`, `d(String)`, `e(Class)`, `f(boolean)`; typical use `e(cls).c(bundle).a(bool).b()` |
| Intent builder `hhi.b(Context, FragmentParams, boolean)` | `classes9.dex` | `new Intent().setClass(ctx, CommonBaseActivity.class)` then `putExtra("fragment_param", params)` |
| Intent readers `oz3.d`, `qz3.d`, `pz3.d` | `classes9.dex`, `classes10.dex` | `intent.getParcelableExtra("fragment_param")` |
| `CommonBaseActivity` in the manifest | `aapt2 dump xmltree` output | `com.xiaomi.fitness.baseui.common.CommonBaseActivity`, `android:exported=true`, intent filter `com.xiaomi.wearable.action.ACTION_NOTICE_CLICK` |

What the page does (strings and calls in `ThirdAppDebugFragment`): it asks for a package name
(`"input package name"`, `"please input package name first"`), checks that the band is connected
(`"device is not connected"`), opens `android.intent.action.OPEN_DOCUMENT` with type `*/*` and category
`OPENABLE` (chooser title `"选择第三方app"`), then calls
`com.xiaomi.xms.wearable.extensions.DeviceModelExtKt.prepareInstallApp(...)` and `sendRpkFile` (log text
`"request third app success filePath = "`, status `"预安装中"`, "pre-installing"). Uninstall looks up the app
in the local `WatchAppRepository` and fails with "signature info not found, check the package name and that
the app was installed" if it is missing.

### Community method

<https://github.com/mhdbaselar/xiaomi-band-development> (MIT, commit `3a05a10`), `docs/deployment-real-device.md`
and `scripts/deploy.sh:139-203`: a dex run with `app_process` as the shell user, which loads the Mi Fitness APK
with `PathClassLoader` and calls the hidden `ActivityManager.getService().startActivity(...)` with
calling package `com.android.shell`. If any of its code is reused, the MIT notice and credit must be kept.
The recipes below are written from our own disassembly and use the public constructor instead.

## Recipe A: `app_process` helper (dev tool, not shipped)

Files for devops (suggested names):

- `scripts/hidden-installer/OpenThirdAppPage.java`: about 40 lines, our own code.
- `scripts/open-third-app-page.sh`: build the dex and run it.

Logic of `OpenThirdAppPage.main(String[] args)` (`args[0]` = APK path from `pm path`):

1. `Looper.prepareMainLooper()`.
2. `ClassLoader cl = new dalvik.system.PathClassLoader(args[0], ClassLoader.getSystemClassLoader())`.
3. `Class<?> fp = cl.loadClass("com.xiaomi.fitness.baseui.common.FragmentParams")`;
   `Object params = fp.getConstructor(String.class, Bundle.class, boolean.class, boolean.class)
   .newInstance("com.xiaomi.xms.wearable.ui.debug.ThirdAppDebugFragment", new Bundle(), true, false)`.
4. `Intent i = new Intent().setClassName("com.xiaomi.wearable", "com.xiaomi.fitness.baseui.common.CommonBaseActivity")
   .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK).putExtra("fragment_param", (Parcelable) params)`.
5. Start it as the shell user through the hidden activity manager service (reflection on
   `ActivityManager.getService()`, method `startActivity` whose parameters start with
   `(IApplicationThread, String callingPackage, Intent, ...)`, with `"com.android.shell"` as calling package).
   If no method matches, print every `startActivity*` signature found and exit non-zero.
   The signature on Android 17 is unknown: **hypothesis**.

Build and run (devops; needs the owner's go, because it runs code on the phone):

```bash
SDK=~/Android/Sdk
BT=$SDK/build-tools/35.0.0
PLATFORM_JAR=$(ls -d $SDK/platforms/android-*/android.jar | sort -V | tail -1)
javac --release 11 -cp "$PLATFORM_JAR" -d build/hidden-installer scripts/hidden-installer/OpenThirdAppPage.java
"$BT/d8" --min-api 26 --lib "$PLATFORM_JAR" --output build/hidden-installer build/hidden-installer/*.class
adb push build/hidden-installer/classes.dex /data/local/tmp/open-third-app-page.dex
APK=$(adb shell pm path com.xiaomi.wearable | head -1 | sed 's/^package://' | tr -d '\r')
adb shell "CLASSPATH=/data/local/tmp/open-third-app-page.dex app_process /system/bin OpenThirdAppPage $APK"
adb shell rm /data/local/tmp/open-third-app-page.dex     # clean up
```

`--release 11` and `--min-api 26` are our choice (the phone runs a recent Android; Mi Fitness has `minSdk=26`).

## Recipe B: debug button in our Android app (fallback if A fails on Android 17)

Hypothesis: when an Intent extra is unparcelled, the receiver loads the class by name with its own class
loader. So a class in our app with the same fully qualified name and the same `writeToParcel` layout
would be read as the real `FragmentParams`.

- In a **debug-only** source set: `com.xiaomi.fitness.baseui.common.FragmentParams implements Parcelable`,
  with `writeByte(1)` (backAble), `writeBundle(new Bundle())`,
  `writeString("com.xiaomi.xms.wearable.ui.debug.ThirdAppDebugFragment")`, `writeByte(0)` (isResizeMode),
  and a `CREATOR` (required by the Parcelable contract, never used by the receiver).
- A debug screen button: `startActivity(new Intent().setClassName("com.xiaomi.wearable",
  "com.xiaomi.fitness.baseui.common.CommonBaseActivity").putExtra("fragment_param", new FragmentParams()))`.
- Uses public APIs only, so there are no hidden-API or shell-user issues. The risks are that a future
  Mi Fitness changes the layout, and that this release cannot ship the class.

## Human steps once the page is open (both recipes)

1. Copy the `.rpk` to the phone first (for example `adb push glycoband.rpk /sdcard/Download/`, also a
   write action that needs the go).
2. Make sure the band is connected in Mi Fitness. Otherwise the page says "device is not connected".
3. Tap "click to input package name", type `com.neruaka.glycoband`, confirm.
4. Tap "install third app", pick the `.rpk` in the document picker, and wait for the toast or status text.
5. Check the band app list: third-party apps appear at the end.

Control run first with the official demo rpk `com.xiaomi.xms.wearable.demo.debug.1.0.0.rpk` (package
`com.xiaomi.xms.wearable.demo`). See `rpk-install.md` for the go / no-go reading.

## Confidence

- Class names, constructor, parcel layout, extra key, exported activity in 3.52.0i: **confirmed** (offline bytecode).
- The page is unreachable from the app's UI: **confirmed** (no caller of `gotoDebugPage`).
- Recipe A works on the phone's Android version: **hypothesis**. Recipe B works: **hypothesis**.
- The band accepts the install on global firmware 2.1.58: **hypothesis** (see `rpk-install.md`).
