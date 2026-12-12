# Habla

Habla is a native iOS and macOS app for language conversation practice and pronunciation feedback, powered by Apple Intelligence (on-device LLM via FoundationModels), Speech framework, and AVFoundation.

## Platform Requirements

- **iOS 26+** (Apple Intelligence required for AI conversation partner)
- **macOS 26+**
- Xcode 26+

## Features

- Conversational practice in Spanish, French, Japanese, Mandarin, and Portuguese
- On-device speech recognition via `SFSpeechRecognizer`
- Pronunciation scoring after each user turn
- Native TTS playback of assistant responses via `AVSpeechSynthesizer`
- AI conversation partner via `FoundationModels` (`LanguageModelSession`)

## Build

1. Install [xcodegen](https://github.com/yonaskolb/XcodeGen):
   ```sh
   brew install xcodegen
   ```

2. Generate the Xcode project:
   ```sh
   xcodegen generate
   ```

3. Open the project:
   ```sh
   open Habla.xcodeproj
   ```

4. Select the **Habla** scheme, choose an iOS 26+ simulator or device, and build.

## Architecture

| File | Role |
|---|---|
| `HablaApp.swift` | App entry point |
| `ContentView.swift` | Language picker + session list |
| `ConversationView.swift` | Practice UI with mic, transcript, scores |
| `SpeechEngine.swift` | `SFSpeechRecognizer` wrapper |
| `PronunciationScorer.swift` | Word-match scorer (phoneme diff TBD) |
| `ConversationEngine.swift` | `FoundationModels` `LanguageModelSession` wrapper |
| `TTSPlayer.swift` | `AVSpeechSynthesizer` wrapper |
| `ConversationMessage.swift` | Message model |
| `Language.swift` | Supported language enum |

## Tests

```sh
xcodegen generate
xcodebuild test -project Habla.xcodeproj -scheme Habla-macOS -destination 'platform=macOS' CODE_SIGNING_ALLOWED=NO
```

Use scheme `Habla-iOS` with an iOS simulator destination for the iOS run. CI runs both on every PR and push to `main`.

## Release flow

1. Open a PR to `main`. CI (`.github/workflows/ci.yml`) tests iOS (simulator) and macOS.
2. Merge once CI is green. When CI succeeds on a `main` push, the TestFlight workflow (`cd.yml`) runs. It archives the iOS app, exports it, and uploads it to TestFlight. Only one run happens at a time. The build number is the commit count.
3. Uploads are **disabled by default**. They run only when the repository variable `TESTFLIGHT_ENABLED` is `true` and the secrets below exist in the `testflight` environment.

The upload uses `xcodebuild -exportArchive`. There is no Fastlane.

## Required secrets (names only)

In the `testflight` environment:

- `DISTRIBUTION_CERTIFICATE_P12_BASE64`
- `DISTRIBUTION_CERTIFICATE_PASSWORD`
- `PROVISIONING_PROFILE_APP_BASE64`
- `ASC_API_KEY_BASE64`
- `ASC_API_KEY_ID`
- `ASC_API_ISSUER_ID`

Never commit these values or print them in logs.

## Rollback

TestFlight has no server-side rollback. To pull a bad build, open App Store Connect → TestFlight → the build → **Expire Build**. Testers then fall back to the previous build. Then revert the bad commit on `main`, which ships a new build once CI passes.

## Dependencies

Renovate (`renovate.json`) updates SwiftPM and GitHub Actions weekly.

## License

Private.
