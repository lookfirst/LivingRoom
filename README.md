<img src="logo.png" alt="LivingRoom Logo" width="50%">

# LivingRoom

> **Note:** [HomePod Software 27.3](https://www.iclarified.com/104433/homepod-software-version-273-release-notes) may fix the sleep/wake disconnects that LivingRoom addresses on HomePod mini 2 and HomePod (2nd generation). I haven't tested this yet, but running LivingRoom shouldn't interfere with Apple's fix.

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

## Usage

1. Launch the app - it will appear in the dock as "LivingRoom"
2. In System Settings → Privacy & Security → Accessibility, enable LivingRoom. If macOS asks whether LivingRoom can control System Events, allow it.
3. Click the app title (or the AirPlay icon in the menu bar) and select "Set Device Name..." (command-,)
4. Enter your AirPlay device name (e.g., "Living Room"). The current name appears above **Set Device Name...** in both menus.
5. Enable "Launch at Login" to start the app automatically when your Mac boots
6. The app will now run the AirPlay script whenever your machine wakes up
7. You can also manually trigger it via "Run Now" (command-r) in the menu
8. Choose **Hide Dock Icon** to remove LivingRoom from the Dock and app switcher without quitting. To restore it, click the sofa-and-speakers icon in the menu bar and choose **Show Dock Icon**, or reopen LivingRoom from Finder. The setting is saved in `config.json`.
9. Choose **Check for Updates…** in the LivingRoom menu to check now. Enable **Automatically Check for Updates** to check in the background at startup and periodically while LivingRoom is running. Automatic checks are off by default. When an update is available, LivingRoom shows the release notes and installs and relaunches only after you approve it.

If your version does not have these menu items, download and install a newer release manually once. Move the app to Applications before updating.

Note, if you replace the app with a new version, you might have to do the Accessibility dance again by removing the app first and then adding it back in again.

Set Sound to always show in the macOS menu bar in System Settings. The script searches every menu bar in MenuBarAgent, ControlCenter, and SystemUIServer, including controls nested inside groups. It identifies Sound by its Accessibility identifier (`com.apple.menuextra.sound`), with description matching for older macOS versions. Device selection still uses the ControlCenter Sound popup. If no Sound control is found, the script reports that explicitly.

## Privacy and Terms

When you check for updates manually or enable automatic checks, LivingRoom fetches a public release feed from GitHub and compares versions on your Mac. The request includes your installed app version, and GitHub can see standard request information such as your IP address. LivingRoom's maintainers don't receive or review individual update request logs. Your AirPlay device name stays on your Mac, and the app sends no analytics.

See the [Privacy Policy](PRIVACY.md) and [Terms of Use](TERMS.md). LivingRoom is licensed under the [MIT License](LICENSE).

## Requirements

- macOS 13.0+
- Accessibility permissions for System Events control

## Development

- [Build from source and set up your editor](docs/building.md)
- [Publish releases and configure signing](docs/releases.md)

## License

MIT
