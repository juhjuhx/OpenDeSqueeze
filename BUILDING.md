# Building OpenDeSqueeze

## Requirements

- JDK 17
- Android SDK Platform 36
- Android Build Tools 36.0.0
- Gradle 9.5.0
- Android Gradle Plugin 9.3.0

Minimum app runtime: Android 8.0 / API 26.

## Android Studio

1. Clone the repository.
2. Open the repository root in Android Studio.
3. Install Android SDK Platform 36 and Build Tools 36.0.0.
4. Set the Gradle JDK to JDK 17.
5. Build the `app` debug variant.

Output:

```text
app/build/outputs/apk/debug/app-debug.apk
```

## Command line

With Android SDK/JDK/Gradle available:

```bash
bash scripts/build-local.sh android
```

## GitHub Actions

`.github/workflows/android.yml` performs:

```text
checkout
  ↓
JDK 17
  ↓
Android SDK 36
  ↓
Gradle 9.5
  ↓
host tests
  ↓
source checks
  ↓
:app:assembleDebug
  ↓
OpenDeSqueeze-debug-apk artifact
```

The CI artifact is a development/debug build. A persistent release key and formal release workflow should be added before treating CI output as a stable upgradable release channel.

## Runtime notes

- Android 8–9 use legacy write permission for MediaStore publication.
- AV1 MP4 export is limited to Android versions where the platform muxer supports it.
- HEVC/AVC availability and maximum output dimensions are queried at runtime.
- A codec capability advertisement is not trusted as final; configure/start is still allowed to fail and trigger fallback.

## Upgrading an existing Android installation

The existing application ID is `io.opendesqueeze`. Android in-place updates require the same application ID, compatible signing certificate (or valid signing lineage), and a non-decreasing version code. The Blood branch currently retains versionCode 1; it is not yet an approved upgrade release.

1. Finish pending exports and back up original media, exported files and any important settings.
2. Download the intended APK from [Releases](https://github.com/juhjuhx/OpenDeSqueeze/releases). Check its release notes and checksum when published.
3. Verify the old and new APK certificates with `apksigner verify --print-certs old.apk` and `apksigner verify --print-certs new.apk`.
4. If compatible, open the APK in Android's package installer or use `adb install -r new.apk` from an authorized computer.
5. If Android reports a signature mismatch or downgrade, stop. Do not uninstall merely to force an update. Uninstalling removes app-private data; exported media should be backed up separately. A separately signed build requires a deliberate clean installation or a separately identified development variant (not currently provided).

Previous previews are debug-signed; independently generated debug keys are not interchangeable. A stable release channel needs a persistent signing key, a version code greater than the distributed baseline, and an upgrade test using the actual previous APK. Settings and queue migration must be tested before promising preservation. Never publish private signing keys.

## Local builds: platform support

| Host | Target | Status |
| --- | --- | --- |
| Linux, macOS, Windows | Existing Android APK | Documented SDK/Gradle build |
| Android / Termux | Android APK | Experimental; host-native Android SDK tools required |
| Mobile Linux (ARM64) | Android APK | Experimental; compatible host tools required |
| macOS + Xcode | Blood iOS core | Experimental CI recipe; not a complete iOS app |
| Linux / macOS / Windows | Native desktop application | Planned; no desktop application target yet |
| iPhone terminal | Native iOS application | No supported on-device build/signing workflow |

### Android from a desktop or compatible Linux host

Install the requirements above and set ANDROID_HOME to the SDK directory. Use a Gradle 9.5.0 installation (this repository does not currently include a Gradle wrapper). Install SDK packages using the host-compatible sdkmanager.

```sh
git clone https://github.com/juhjuhx/OpenDeSqueeze.git
cd OpenDeSqueeze
git checkout experimental/blood-rewrite
sdkmanager "platforms;android-36" "build-tools;36.0.0"
bash scripts/build-local.sh android
```

On Windows use PowerShell for Gradle and SDK commands, and Git Bash or WSL for the Bash checks (configure the SDK and Java in the environment where each command runs). The output is app/build/outputs/apk/debug/app-debug.apk. This builds the existing Android application; it does not establish Blood integration. Use a release tag instead of the experimental branch for reproducibility.

### Android phone: Termux (experimental)

Install Termux from a trusted distribution. In Termux:

```sh
pkg update
pkg install git openjdk-17
git clone https://github.com/juhjuhx/OpenDeSqueeze.git
cd OpenDeSqueeze
git checkout experimental/blood-rewrite
java -version
uname -m
```

Keep the checkout in Termux private storage, not shared storage. Provision Gradle 9.5.0 and an Android SDK with API 36, build tools 36.0.0 and a working host-native AAPT2. Official desktop Linux SDK binaries may be x86-64/glibc and cannot be assumed to run on ARM64 Android/Bionic. A compatible AAPT2 may require an explicit Gradle override; verify its version and compatibility before using it. Do not download arbitrary patched executables or disable signature checks.

Once the tools work, run the same host tests, source checks and assembleDebug command above. To copy a successful build for installation:

```sh
termux-setup-storage
cp app/build/outputs/apk/debug/app-debug.apk ~/storage/downloads/OpenDeSqueeze-local.apk
```

Open the APK from Downloads and grant the installer permission if required. No root is needed for normal APK installation. A locally signed APK may not update a GitHub-signed installation. This phone build path is conditional and has not been verified on a physical device.

### Mobile Linux (postmarketOS, Mobian, Ubuntu Touch and similar)

Use the distribution's native package manager to install Git, JDK 17 and compatible Gradle/SDK host tools. Check `uname -m` and the executable architecture of AAPT2 before building. On ARM64, a glibc container alone does not solve x86-64 executable incompatibility. Emulation is optional and may be slow or unsupported. Use the desktop Android commands once prerequisites pass. The resulting APK needs Android or a compatible Android runtime such as Waydroid; it is not a native Linux application. Ubuntu Touch and other distributions may impose additional container or installation restrictions.

### Blood core and iOS

The experimental branch contains the core build recipe in [.github/workflows/blood-core.yml](.github/workflows/blood-core.yml). Review the upstream compiler installer and pin a verified version before executing it. The current workflow is not a reproducible toolchain lock.

With a compatible Blood compiler on PATH, the configured checks are:

```sh
cd blood-core
blood test
blood check
blood lint
```

Android core compilation additionally needs a compatible NDK and the workflow's android-arm64 target. iOS core compilation requires macOS/Xcode and the workflow's device/simulator targets; the XCFramework is a library, not an IPA. A complete Xcode app target, bundle ID and signing configuration must exist before users can build and install on an iPhone. When available, users can select their own development team in Xcode, connect their iPhone, enable Developer Mode when required, and build/run. Personal Team provisioning has limitations and may require periodic re-signing. iSH and other iPhone terminals do not provide a supported replacement for Xcode and Apple device signing.

### Native desktop direction (planned)

Prefer source builds for Linux (including ARM64 mobile Linux), macOS and Windows. Reuse the portable Blood geometry core; keep media decoding/encoding and UI behind platform adapters. A possible desktop backend is system FFmpeg/libav with optional hardware acceleration, subject to licensing and feature validation. This would be separate from the existing Android no-bundled-FFmpeg policy. No native desktop executable, build command or hardware acceleration guarantee is currently available. Desktop work must pass compiler availability, ABI, media parity and platform build tests before being advertised as supported.


## Release acceptance

See [release checklist](docs/RELEASE-CHECKLIST.md). The local entrypoint also accepts `core` for Blood tests and checks. No iOS application build command is available until an app target exists.
