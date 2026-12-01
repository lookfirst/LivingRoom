<img src="logo.png" alt="LivingRoom Logo" width="50%">

# LivingRoom

A trivial macOS application that automatically reconnects your AirPlay (HomePods) audio devices after sleep/wake.

100% vibe-coded with Claude. Logo/Icon by ChatGPT. I've never written Swift, and it has been years since I've written AppleScript. The fact that I can create this in a couple of hours by promting AI is amazing.

## The Problem

When a Mac goes to sleep, the connection to AirPlay (HomePods) devices is dropped. This is particularly annoying with Mac minis connected to TVs using HomePods as speakers - every time the mini wakes up, you have to manually re-select the HomePods as the audio output.

## The Solution

This app automatically re-selects your AirPlay (HomePods) device whenever your Mac wakes from sleep. Hook it up to run at login, and the problem disappears.

## Features

- Automatically checks and prompts for accessibility permissions
- Runs automatically when screen is unlocked
- Configurable device name
- Launch at login (macOS 13.0+)
- Stores settings in `~/.config/LivingRoom/config.json`
- App with minimal UI, sits in the Dock by default so that it can be easily run with command-r
- Menu bar icon with quick access to Run Now and all settings
- Optional: hide the Dock icon and run from the menu bar only

## Getting Started

Download `LivingRoom.zip` from [GitHub Releases](https://github.com/lookfirst/LivingRoom/releases), unzip it, and move `LivingRoom.app` to Applications. The release works on both Apple silicon and Intel Macs.

To build from source, clone the repository:

```bash
git clone https://github.com/lookfirst/LivingRoom.git
cd LivingRoom
```

## Building

```bash
./build.sh
```

`./build.sh --universal` builds for both Apple silicon and Intel. GitHub Actions uses this mode and uploads an ad-hoc-signed `LivingRoom.zip` on pull requests and pushes to `main`. macOS may require manual approval to open these test builds.

## Running

```bash
open build/LivingRoom.app
```

## Installing

```bash
cp -r build/LivingRoom.app /Applications/
```

## Usage

1. Launch the app - it will appear in the dock as "LivingRoom"
2. In System Settings → Privacy & Security → Accessibility, enable LivingRoom. If macOS asks whether LivingRoom can control System Events, allow it.
3. Click the app title (or the AirPlay icon in the menu bar) and select "Set Device Name..." (command-,)
4. Enter your AirPlay device name (e.g., "Living Room")
5. Enable "Launch at Login" to start the app automatically when your Mac boots
6. The app will now run the AirPlay script whenever your machine wakes up
7. You can also manually trigger it via "Run Now" (command-r) in the menu
8. Choose **Hide Dock Icon** to remove LivingRoom from the Dock and app switcher without quitting. To restore it, click the sofa-and-speakers icon in the menu bar and choose **Show Dock Icon**, or reopen LivingRoom from Finder. The setting is saved in `config.json`.
9. Enable **Automatically Check for Updates** in the LivingRoom menu to receive update notifications. When an update is available, LivingRoom shows the release notes and installs and relaunches only after you approve it. The setting is off by default and stays set across launches.

If your version does not have this menu item, download and install a newer release manually once. Move the app to Applications before enabling updates.

Note, if you replace the app with a new version, you might have to do the Accessibility dance again by removing the app first and then adding it back in again.

Set Sound to always show in the macOS menu bar in System Settings. The script searches every menu bar in MenuBarAgent, ControlCenter, and SystemUIServer, including controls nested inside groups. It identifies Sound by its Accessibility identifier (`com.apple.menuextra.sound`), with description matching for older macOS versions. Device selection still uses the ControlCenter Sound popup. If no Sound control is found, the script reports that explicitly.

## Privacy and Terms

Automatic update checks are off by default. If you enable them, LivingRoom fetches a public release feed from GitHub and compares versions on your Mac. The request includes your installed app version, and GitHub can see standard request information such as your IP address. LivingRoom's maintainers don't receive or review individual update request logs. Your AirPlay device name stays on your Mac, and the app sends no analytics.

See the [Privacy Policy](PRIVACY.md) and [Terms of Use](TERMS.md). LivingRoom is licensed under the [MIT License](LICENSE).

## Requirements

- macOS 13.0+
- Accessibility permissions for System Events control

## Publishing a release

Merging a pull request into `main` creates a `vMAJOR.MINOR.PATCH` tag. A Conventional Commit PR title ending its type with `!` (such as `feat!:`) bumps the major version; `feat:` or `feat(scope):` bumps minor; other titles bump patch. Direct pushes don't create release tags, and a commit already included in a release tag isn't tagged again.

Pushing a release tag starts the signing workflow. It signs and notarizes the universal app, staples Apple's notarization ticket, and publishes `LivingRoom.zip` and a signed `appcast.xml` with the release notes to GitHub Releases. It does not publish if notarization or either signature fails. If that workflow fails, rerun it for the same tag.

### One-time repository setup

1. Install a private GitHub App on **only** `lookfirst/LivingRoom`. Give it **Contents: Read and write** and disable its webhook. The default Actions token cannot create protected tags or trigger another workflow by pushing a tag.
2. Keep the `v*` release tag rules, but split creation from updates and deletions into separate rulesets. Keep the existing administrator bypass on both; add the App as a bypass actor **only** on the creation ruleset.
3. Create the `release-tagging` Actions environment and allow deployments only from the `main` branch. Add the App's client ID as the `RELEASE_APP_CLIENT_ID` environment variable and its private key as the `RELEASE_APP_PRIVATE_KEY` environment secret.

Keep the `release` Actions environment restricted to protected `v*` tags. It needs these signing secrets:

| Secret | Value |
| --- | --- |
| `DEVELOPER_ID_P12_BASE64` | Base64-encoded `.p12` export of a dedicated [Developer ID Application certificate and private key](https://developer.apple.com/help/account/certificates/create-developer-id-certificates/) |
| `DEVELOPER_ID_P12_PASSWORD` | Password used to export the `.p12` |
| `NOTARY_APPLE_ID` | Apple Account email for notarization |
| `NOTARY_TEAM_ID` | Apple Developer Team ID |
| `NOTARY_APP_PASSWORD` | [App-specific password](https://support.apple.com/en-us/102654) created for LivingRoom notarization |
| `SPARKLE_ED25519_PRIVATE_KEY` | Sparkle private key matching `SUPublicEDKey` in `Info.plist`; keep a secure backup of the key |

For example, upload the certificate without printing it:

```bash
base64 -i LivingRoom-signing.p12 | gh secret set DEVELOPER_ID_P12_BASE64 --env release --repo lookfirst/LivingRoom
```

The Sparkle key is stored in the maintainer's macOS Keychain under the `com.livingroom.app` account. To export and upload it from that Mac without printing it:

```bash
(
    set -e
    key_dir=$(mktemp -d)
    trap 'rm -rf "$key_dir"' EXIT
    build/sparkle/bin/generate_keys --account com.livingroom.app -x "$key_dir/key"
    gh secret set SPARKLE_ED25519_PRIVATE_KEY --env release --repo lookfirst/LivingRoom < "$key_dir/key"
)
```

## License

MIT
