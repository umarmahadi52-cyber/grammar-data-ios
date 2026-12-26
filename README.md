# GRAMMAR DATA Apple

This repository contains:

- the original Android project reference in `C:\Users\CGRAMMARDATA`;
- a new SwiftUI Apple project in `Apple\GrammarData.xcodeproj`.

The Apple project has two application targets:

- `GrammarData-iOS` for iPhone and iPad;
- `GrammarData-visionOS` for Apple Vision Pro.

Both targets share the SwiftUI sources in `Apple\GrammarData\Sources`.

## Open on macOS

1. Install Xcode 16 or newer.
2. Open `Apple\GrammarData.xcodeproj`.
3. Select `GrammarData-iOS` and run on an iPhone simulator or device.
4. Select `GrammarData-visionOS` and run on an Apple Vision Pro simulator.

The Android project and this Apple project are separate. The Android files were not modified.

## Implemented Apple foundation

- SwiftUI navigation
- iOS and visionOS targets
- Onboarding
- Login and registration
- Keychain-backed API session token
- Successful login or registration opens Home directly
- Wallet API integration
- Data plan listing and purchase with Transaction PIN, request references, and safe handling of uncertain results
- Airtime purchase using the Android API request contract
- Home, history, support, and profile screens
- Shared GRAMMAR DATA design colors
