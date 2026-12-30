# iOS photo preview

On an Apple Silicon Mac with Xcode and Blood 0.0.26 installed, run from the repository root:

```sh
bash scripts/build-ios-preview.sh
```

Output: dist/OpenDeSqueeze-iOS-unsigned.ipa. This unsigned archive requires Apple signing and provisioning before installation on a physical device. The SwiftUI frontend imports photos, calls Blood for output geometry, renders the image with UIKit and shares the result. Video export and on-device testing are outside this preview.
