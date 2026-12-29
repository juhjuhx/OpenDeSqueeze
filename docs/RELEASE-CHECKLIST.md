# Release checklist

Do not publish a stable Blood Edition until the required gates have recorded evidence for the exact release commit.

| Gate | Required evidence |
| --- | --- |
| Toolchain | Pinned Blood compiler and verified distribution; Android SDK/NDK and Xcode versions |
| Shared core | Tests, lint, ABI smoke tests on Android and iOS |
| Android | APK build, device export tests, existing feature parity, signing and upgrade test |
| iOS | Xcode application build, simulator tests, physical device export and signing instructions |
| Media | Photo and video geometry, orientation, audio sync, codec fallback, cancellation and batch failure recovery |
| HDR | Device-specific 10-bit and metadata validation, or explicit unsupported status |
| Distribution | Artifact hashes, version identifiers, release notes, license notices |
| Documentation | Working download links, tested local commands, supported platform matrix |

## Release procedure

1. Record the candidate commit and successful required CI runs.
2. Verify Android application ID, version code and signing certificate against the prior distributed APK.
3. Verify iOS device signing separately from simulator or unsigned builds. Never distribute signing secrets.
4. Generate SHA-256 checksums of the actual packaged artifacts.
5. Publish only verified artifacts and describe unsupported features explicitly.
6. Update both READMEs with the immutable release tag and tested build commands.

Desktop and Termux targets remain experimental or planned until their own build and runtime evidence exists. Do not label a core library as an installable application.

## Local build acceptance

- Android: `bash scripts/build-local.sh android` on a clean checkout with documented prerequisites.
- Blood core: `bash scripts/build-local.sh core` with the compatible compiler.
- iOS: add a tested Xcode build command after the app target exists; document Personal Team signing and device installation.
- Record host OS, architecture, tool versions, commit, exit status and artifact path.
- Test the exact command published in README, not an alternative manual build.

Current status: checklist prepared; no release approval implied.
