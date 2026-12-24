# Vesper for iOS

A native SwiftUI app that puts the V3SP3R idea on an iPhone: connect to your Flipper Zero over Bluetooth LE, talk to it in plain language through OpenRouter, and approve every action that changes or transmits anything.

No Android phone, no root, no custom Flipper firmware. It uses the Flipper's stock Bluetooth serial RPC service.

## What works

- **Device tab** — scan for Flipper Zero over BLE, connect/disconnect, confirm the pairing PIN, see firmware, hardware, battery, and `/ext` free space.
- **Live screen + remote** — Device tab → *Start mirror* streams the Flipper's 128×64 screen; the on-screen D-pad sends real short/long button presses.
- **Chat tab** — OpenRouter tool-calling agent. The model chooses from 15 typed tools; every call appears as a card in the transcript. Suggestion chips appear on a new chat.
- **AI voice commands** — tap the mic in Chat and speak; on-device Speech recognition fills the composer and sends when finished. Optional *Speak AI replies aloud* toggle (system text-to-speech) in Settings.
- **Guide tab** — interactive 6-step walkthrough, setup checklist with live status, video tutorial links, sample prompts, SD-card folder map, FAQ, official links, and a curated list of verified GitHub repos for ESP32/Wi-Fi tooling (Marauder companion app, ESP32 Marauder, Bruce, Momentum, Unleashed, UberGuidoZ/Flipper and more).
- **Approval gate** — low-risk reads run automatically, medium-risk changes need one approval, high-risk actions need a second confirmation.
- **SD-card sandbox** — the AI can only touch `/ext/...`; `/int`, `/any` and path traversal (`..`) are refused in code.
- **Audit** — the last 100 tool calls are shown in Settings.
- **Key storage** — the OpenRouter API key lives in the iOS Keychain, not UserDefaults. Optional build-time injection via repository secret `OPENROUTER_API_KEY` preloads it on first launch (TestFlight workflow only; never in unsigned public artifacts).
- **Orange design system** — warm orange navigation bars, cards, buttons and focus states adapt to light and dark mode.

### Tools the AI can call

| Tool | Risk | What it does |
| --- | --- | --- |
| `get_device_info`, `get_storage_info`, `list_directory`, `read_file` | Low | reads |
| `play_alert`, `exit_app` | Low | beep/LED/vibrate, close running app |
| `write_file`, `create_directory`, `launch_app` | Medium | create/overwrite files on `/ext`, launch Flipper apps |
| `press_button` | Medium | press up/down/left/right/ok/back on the Flipper |
| `delete_path`, `rename_path`, `reboot_flipper` | High | double-confirm |
| `transmit_signal` | High | transmit a saved `.sub` or `.ir` file once |
| `emulate` | High | emulate a saved `.nfc`, `.rfid` or `.ibtn` credential |
| `load_badusb` | High | loads a `.txt` BadUSB script into Bad KB; it still needs a physical OK press on the Flipper to run |

Not yet ported from Android: photo analysis, Alchemy Lab, Payload Lab, FapHub browser, resource browser, device tracker, spectral oracle, widgets, smart-glasses bridge. The iOS app is a focused core, not a 1:1 clone.

The Wi-Fi/ESP32 repos in the Guide are reference links only: Vesper's built-in tools do not flash a Wi-Fi Dev Board or control Marauder/Bruce/Ghost firmware. Wi-Fi boards need their own firmware and a compatible Flipper companion app. A feature that changes real traffic lights is intentionally not included — never interfere with traffic signals; use Vesper only on devices and networks you own or are authorized to test.

## Build

Requires macOS 14+ with Xcode 16+ and [XcodeGen](https://github.com/yonaskolb/XcodeGen).

```bash
brew install xcodegen
cd ios/Vesper
xcodegen generate
open Vesper.xcodeproj
```

In Xcode select your iPhone and set your team/bundle identifier under *Signing & Capabilities* (or edit `DEVELOPMENT_TEAM` / `PRODUCT_BUNDLE_IDENTIFIER` in `project.yml` and re-run `xcodegen generate`).

Bluetooth does not work in the iOS Simulator — you need a real iPhone (iOS 17+) and a Flipper Zero for hardware features.

## Build an unsigned IPA on GitHub Actions

The workflow in `.github/workflows/ios.yml` runs on every push to the `ios` branch and on manual dispatch. It:

1. installs XcodeGen and generates `Vesper.xcodeproj`;
2. compiles for the iOS Simulator (fast compile check);
3. archives an unsigned Release app for `iphoneos`;
4. packages `Vesper-unsigned.ipa` and uploads it as the `Vesper-unsigned-ipa` artifact.

Download it from the workflow run summary page on GitHub.

## TestFlight with your Apple Developer account

The `.github/workflows/ios-testflight.yml` workflow builds a Release archive, signs it with **Xcode cloud signing** (no certificate files to export), and uploads it straight to App Store Connect → TestFlight. It runs on `macos-26-intel`, so no Mac is needed.

### One-time setup (Apple side)

1. **Active Apple Developer Program membership** for your team, with the latest agreements accepted in App Store Connect → Business.
2. **App ID** `com.wyrick.vesper` registered in the Apple Developer portal → Certificates, Identifiers & Profiles → Identifiers (already registered for this repo). Cloud signing can also register it on first run. To use a different bundle ID, set a repository variable `IOS_BUNDLE_ID` (Settings → Secrets and variables → Actions → Variables).
3. **App record** in App Store Connect → Apps → **+ → New App**: iOS, a name that is unique on the App Store (e.g. *Vesper Flipper*), the bundle ID above, and any SKU. Uploads fail until this app record exists.
4. **App Store Connect team API key**: App Store Connect → Users and Access → Integrations → App Store Connect API → Team Keys → **+**. Use **Admin** access (needed if Xcode must create the distribution certificate; App Manager may work if your team already has one). Download the `AuthKey_<KEY_ID>.p8` file — Apple only lets you download it once. Note the **Key ID** and the **Issuer ID** shown above the key list.
5. **Team ID** (10 characters, e.g. `A1B2C3D4E5`): Apple Developer portal → Membership details.

### GitHub secrets

Add these under **Settings → Secrets and variables → Actions → Secrets** on your fork (never commit them):

| Secret | Value |
| --- | --- |
| `APPLE_TEAM_ID` | Your 10-character Team ID |
| `ASC_KEY_ID` | Key ID of the App Store Connect team key |
| `ASC_ISSUER_ID` | Issuer ID of the team key |
| `ASC_PRIVATE_KEY` | Full contents of `AuthKey_<KEY_ID>.p8`, including `-----BEGIN PRIVATE KEY-----` and `-----END PRIVATE KEY-----` |
| `OPENROUTER_API_KEY` | Optional. Your `sk-or-v1-…` key. When set, the TestFlight build preloads it into the app's Keychain on first launch — no manual paste needed. Never commit this key to the repo. |

### Run the upload

Push a tag that starts with `ios-tf-` on the commit containing the workflow (or use **Actions → iOS TestFlight → Run workflow** once the workflow is on the default branch):

```bash
git tag ios-tf-1
git push origin ios-tf-1
```

The workflow uses the run number as `CFBundleVersion`; pass a `build_number` input manually if you need a specific one (it must be higher than any build already uploaded for version `1.0.0`).

### After the upload

1. App Store Connect → your app → **TestFlight** — the build shows **Processing**, then becomes available (usually 5–30 minutes).
2. Add yourself under **Internal Testing** (internal testers must be users on your App Store Connect team). Internal testing does not need Beta App Review.
3. Install **TestFlight** from the App Store on your iPhone, accept the invite, and install Vesper.
4. The app already declares `ITSAppUsesNonExemptEncryption = NO`, so export compliance is answered automatically.

## Install on an iPhone without a Mac

Windows + [Sideloadly](https://sideloadly.io/) works with a free Apple ID:

1. Download `Vesper-unsigned.ipa` from the successful Actions run.
2. Install Sideloadly on Windows (and iTunes / Apple Devices if it asks for Apple Mobile Device support).
3. Connect the iPhone by USB, trust the computer, and enter your Apple ID in Sideloadly.
4. Drag `Vesper-unsigned.ipa` into Sideloadly and click Start.
5. On the iPhone, enable *Settings → Privacy & Security → Developer Mode* (iOS 16+) if prompted, and trust the developer profile in *Settings → General → VPN & Device Management*.

A free Apple ID signs the app for 7 days (3 sideloaded apps max); re-run Sideloadly to refresh. A paid Apple Developer account extends it to a year. The app has no extensions, widgets or special entitlements, so it uses just one App ID.

## First run

1. On the Flipper: **Settings → Bluetooth → ON**.
2. Open Vesper → **Settings** → paste your OpenRouter API key (`sk-or-...`) → **Save API key**.
3. **Device** tab → **Scan** → tap your Flipper → confirm the pairing PIN shown on the Flipper.
4. **Chat** tab → ask something like *"What's my battery level?"* or *"List my Sub-GHz captures"*.

Use it only on devices you own or are explicitly authorized to test.

## Project layout

```
ios/Vesper/
├── project.yml                 # XcodeGen project definition
├── Vesper/
│   ├── VesperApp.swift         # @main entry
│   ├── AppState.swift          # agent loop, approvals, tool execution, audit
│   ├── FlipperService.swift    # CoreBluetooth scan/connect + device info
│   ├── OpenRouterClient.swift  # OpenRouter chat completions + tool calling
│   ├── Tools.swift             # tool catalog, risk levels, path policy
│   ├── Models.swift            # chat/transcript/approval models
│   ├── KeychainStore.swift     # Keychain wrapper
│   ├── Views/                  # Chat, Device, Settings
│   └── Assets.xcassets         # app icon, accent colour
└── FlipperKit/                 # local Swift package (see Credits)
    ├── Package.swift
    ├── LICENSE
    └── Sources/
        ├── FlipperProto/       # generated protobuf types for Flipper RPC
        └── FlipperKit/         # BLE transport + RPC client + device API
```

## Credits and license

- App code, agent loop, tools and UI in this directory: part of V3SP3R, GPL-3.0 (see the repository `LICENSE`).
- `ios/Vesper/FlipperKit` (protobuf definitions and BLE/RPC transport) is vendored from [flipper-hero/ios-app](https://github.com/flipper-hero/ios-app), **MIT licensed** — see `ios/Vesper/FlipperKit/LICENSE`. Only the transport/protocol layer is used.
- Flipper Zero is a trademark of Flipper Devices Inc. This project is not affiliated with them.
