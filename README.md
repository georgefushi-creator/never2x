# Never 2X

Never 2X is a simple iPhone habit app: one habit at a time, with a grace-based “never miss twice” rule. It is local-only — no accounts and no tracking. An optional faith mode is off by default. Intended age rating: 4+.

It was built natively in SwiftUI and SwiftData with Grok Bot.

**Status: Headed to the App Store.**

## What it does

- One habit at a time
- Grace-based “never miss twice” engine
- Local notifications and on-device SwiftData storage
- Optional faith mode (off by default)
- No accounts, no tracking

The Xcode project folder is still named `OneHabit`. The app’s display name is Never 2X, and the bundle ID is `com.georgefushi.never2x`.

## How to build

Open `OneHabit.xcodeproj` in Xcode. You need Xcode and an iOS Simulator. To run on a physical iPhone, sign in to Xcode with an Apple Developer account and select your team.

From a terminal:

```bash
xcodebuild -project OneHabit.xcodeproj -scheme OneHabit \
  -destination "platform=iOS Simulator,name=iPhone 17" \
  CODE_SIGNING_ALLOWED=NO build test
```

If you do not have an iPhone 17 simulator, list destinations with `xcodebuild -project OneHabit.xcodeproj -scheme OneHabit -showdestinations` and substitute a simulator you do have.

Regenerate the app icon with `xcrun swift tools/make_icon.swift`.

Screenshots of the app are in [`docs/`](docs/).

- Privacy Policy: https://georgefushi-creator.github.io/never2x/privacy.html
- Support: https://georgefushi-creator.github.io/never2x/support.html

## License

Copyright © 2026 George Fushi. All rights reserved.
