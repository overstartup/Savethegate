# GateWall Test — iOS play-test app

A minimal, standalone SwiftUI app that runs the game in a full-screen
`WKWebView`. No Capacitor, CocoaPods, AdMob or IAP — just the game, for
quick testing on a simulator or device. The shipping app is still
`app-native/ios`.

- Bundle ID: `com.turtoo.gatewall.test` (installs next to the real app)
- iOS 16+, portrait, status bar hidden
- `console.log/warn/error` from the game are printed to the Xcode console;
  in Debug builds the web view is inspectable from Safari → Develop.

## Run

```
cd game && node build-standalone.mjs   # only after game code changes
open ios-test/GateWallTest.xcodeproj    # pick a simulator, press Run
```

The "Copy game bundle" build phase copies `game/index.html` into the app on
every build, so there is nothing to sync by hand.

Command line:

```
xcodebuild -project ios-test/GateWallTest.xcodeproj -scheme GateWallTest \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro Max' build
```

For a physical iPhone, set your Team under Signing & Capabilities first.
