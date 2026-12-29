# Blood migration: geometry core

Experimental first increment. This package implements even-aligned output geometry using integer squeeze factors (1330 = 1.33x). It does not yet replace the Android media pipeline or provide an iOS application.

Requires Blood 0.0.26. From this directory run:

```sh
blood test
blood check
blood lint
blood build desqueeze --emit cdylib --target android-arm64 -o libdesqueeze.so
blood build desqueeze --emit staticlib --target ios-arm64 -o libdesqueeze.a
```

Android requires NDK API 28+; iOS requires macOS and Xcode, with iOS 17.4+ as the Blood target floor. Native adapters, app packaging, device testing and signing remain pending. No release should be published from this increment.
