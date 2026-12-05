import Cocoa
import Foundation
import ServiceManagement
import Sparkle

class AppDelegate: NSObject, NSApplicationDelegate, NSMenuItemValidation {
    let appName = "LivingRoom"
    var statusItem: NSStatusItem!
    var deviceName: String = "Living Room" {
        didSet {
            guard deviceName != oldValue, !deviceNameItems.isEmpty else { return }
            let title = deviceNameTitle
            for item in deviceNameItems {
                item.title = title
            }
        }
    }
    private var deviceNameItems: [NSMenuItem] = []
    private var deviceNameTitle: String { "Device: \(deviceName)" }
    var hideDockIcon: Bool = false
    private var dockIconCommand: String { hideDockIcon ? "Show Dock Icon" : "Hide Dock Icon" }
    let configDir = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".config/LivingRoom")
    let configFile = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".config/LivingRoom/config.json")
    private let updater = SPUUpdater(
        hostBundle: .main, applicationBundle: .main,
        userDriver: SPUStandardUserDriver(hostBundle: .main, delegate: nil), delegate: nil
    )

    func applicationWillFinishLaunching(_ notification: Notification) {
        // Start as a menu bar agent; only opt into the Dock when the preference calls for it.
        loadConfig()
        if !hideDockIcon {
            hideDockIcon = !NSApp.setActivationPolicy(.regular)
        }

        NSApp.mainMenu = makeMainMenu()
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        setUpStatusItem()

        // Check for accessibility permissions
        checkAccessibilityPermissions()

        // Register for screen unlock notifications
        registerForScreenUnlockNotifications()

        print("LivingRoom app started. Device name: \(deviceName)")

        do {
            try updater.start()
            if updater.automaticallyChecksForUpdates {
                updater.checkForUpdatesInBackground()
            }
        } catch {
            NSLog("Could not start the updater: %@", error.localizedDescription)
        }
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows: Bool) -> Bool {
        guard hideDockIcon, !hasVisibleWindows else { return true }
        guard sender.modalWindow == nil else { return false }

        sender.activate(ignoringOtherApps: true)
        let alert = NSAlert()
        alert.messageText = "The Dock icon is hidden"
        alert.informativeText = "LivingRoom is still running. Use the sofa-and-speakers icon in the menu bar, or show the Dock icon now."
        alert.addButton(withTitle: dockIconCommand)
        alert.addButton(withTitle: "Keep Hidden")
        if alert.runModal() == .alertFirstButtonReturn {
            setDockIconHidden(false)
        }
        return false
    }

    func checkAccessibilityPermissions() {
        let accessEnabled = AXIsProcessTrusted()

        if !accessEnabled {
            print("Accessibility permissions not granted. Prompting user...")
            let options: NSDictionary = [kAXTrustedCheckOptionPrompt.takeRetainedValue() as String: true]
            AXIsProcessTrustedWithOptions(options)
        }
    }

    func registerForScreenUnlockNotifications() {
        let dnc = DistributedNotificationCenter.default()
        dnc.addObserver(
            self,
            selector: #selector(screenUnlocked),
            name: NSNotification.Name("com.apple.screenIsUnlocked"),
            object: nil
        )
    }

    @objc func screenUnlocked() {
        print("Screen unlocked, running AirPlay script...")
        runScript()
    }

    @objc func runScript() {
        let scriptPath = Bundle.main.path(forResource: "AirPlay", ofType: "scpt")

        guard let path = scriptPath else {
            showAlert(message: "AirPlay.scpt not found in bundle")
            return
        }

        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/osascript")
        process.arguments = [path, deviceName]

        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = pipe

        do {
            try process.run()
            process.waitUntilExit()

            let data = pipe.fileHandleForReading.readDataToEndOfFile()
            let output = String(data: data, encoding: .utf8) ?? ""

            if !output.isEmpty {
                print("Script output: \(output)")
            }

            if process.terminationStatus != 0 {
                let errorMessage = output.isEmpty ? "Script failed with status \(process.terminationStatus)" : "Script failed with status \(process.terminationStatus):\n\n\(output)"
                showAlert(message: errorMessage)
            }
        } catch {
            showAlert(message: "Failed to run script: \(error.localizedDescription)")
        }
    }

    @objc func openSettings() {
        NSApp.activate(ignoringOtherApps: true)
        let alert = NSAlert()
        alert.informativeText = "Enter the AirPlay device name:"
        alert.addButton(withTitle: "Save")
        alert.addButton(withTitle: "Cancel")

        let textField = NSTextField(frame: NSRect(x: 0, y: 0, width: 200, height: 24))
        textField.stringValue = deviceName
        alert.accessoryView = textField

        let response = alert.runModal()
        if response == .alertFirstButtonReturn {
            deviceName = textField.stringValue
            saveConfig()
            print("Device name updated to: \(deviceName)")
        }
    }

    func loadConfig() {
        guard FileManager.default.fileExists(atPath: configFile.path) else {
            return
        }

        do {
            let data = try Data(contentsOf: configFile)
            if let json = try JSONSerialization.jsonObject(with: data) as? [String: Any] {
                if let name = json["deviceName"] as? String {
                    deviceName = name
                }
                if let hide = json["hideDockIcon"] as? Bool {
                    hideDockIcon = hide
                }
            }
        } catch {
            print("Failed to load config: \(error)")
        }
    }

    func saveConfig() {
        do {
            // Create config directory if it doesn't exist
            if !FileManager.default.fileExists(atPath: configDir.path) {
                try FileManager.default.createDirectory(at: configDir, withIntermediateDirectories: true)
            }

            let json: [String: Any] = ["deviceName": deviceName, "hideDockIcon": hideDockIcon]
            let data = try JSONSerialization.data(withJSONObject: json, options: .prettyPrinted)
            try data.write(to: configFile)
            print("Config saved to: \(configFile.path)")
        } catch {
            showAlert(message: "Failed to save config: \(error.localizedDescription)")
        }
    }

    func showAlert(message: String) {
        NSApp.activate(ignoringOtherApps: true)
        let alert = NSAlert()
        alert.messageText = "LivingRoom"
        alert.informativeText = message
        alert.alertStyle = .warning
        alert.addButton(withTitle: "OK")
        alert.runModal()
    }

    @objc func quit() {
        NSApplication.shared.terminate(nil)
    }

    @objc func toggleLaunchAtLogin(_ sender: NSMenuItem) {
        if #available(macOS 13.0, *) {
            let service = SMAppService.mainApp
            let isEnabled = service.status == .enabled

            do {
                if isEnabled {
                    try service.unregister()
                    sender.state = .off
                } else {
                    try service.register()
                    sender.state = .on
                }
            } catch {
                showAlert(message: "Failed to toggle launch at login: \(error.localizedDescription)")
            }
        } else {
            // Fallback for older macOS versions
            showAlert(message: "Launch at login requires macOS 13.0 or later")
        }
    }

    func isLaunchAtLoginEnabled() -> Bool {
        if #available(macOS 13.0, *) {
            return SMAppService.mainApp.status == .enabled
        }
        return false
    }

    @objc func checkForUpdates() {
        updater.checkForUpdates()
    }

    @objc func toggleAutomaticUpdateChecks(_ sender: NSMenuItem) {
        updater.automaticallyChecksForUpdates.toggle()
        sender.state = updater.automaticallyChecksForUpdates ? .on : .off
    }

    @objc func toggleDockIcon(_ sender: NSMenuItem) {
        if hideDockIcon {
            setDockIconHidden(false)
            return
        }

        NSApp.activate(ignoringOtherApps: true)
        let alert = NSAlert()
        alert.messageText = "Hide the Dock icon?"
        alert.informativeText = "LivingRoom will keep running. To show the Dock icon again, use the sofa-and-speakers icon in the menu bar or reopen LivingRoom from Finder."
        alert.addButton(withTitle: dockIconCommand)
        alert.addButton(withTitle: "Cancel")
        if alert.runModal() == .alertFirstButtonReturn {
            setDockIconHidden(true)
        }
    }

    private func setDockIconHidden(_ hidden: Bool) {
        guard NSApp.setActivationPolicy(hidden ? .accessory : .regular) else {
            showAlert(message: "macOS could not \(hidden ? "hide" : "show") the Dock icon.")
            return
        }

        hideDockIcon = hidden
        if !hidden {
            NSApp.activate(ignoringOtherApps: true)
        }
        saveConfig()
    }

    // Keeps labels and checkmarks in sync across the app menu and the menu bar menu.
    func validateMenuItem(_ menuItem: NSMenuItem) -> Bool {
        switch menuItem.action {
        case #selector(toggleLaunchAtLogin(_:)):
            menuItem.state = isLaunchAtLoginEnabled() ? .on : .off
        case #selector(checkForUpdates):
            return updater.canCheckForUpdates
        case #selector(toggleAutomaticUpdateChecks(_:)):
            menuItem.state = updater.automaticallyChecksForUpdates ? .on : .off
        case #selector(toggleDockIcon(_:)):
            menuItem.title = dockIconCommand
        default:
            break
        }
        return true
    }

    func setUpStatusItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if let button = statusItem.button {
            button.image = makeStatusItemImage()
            button.toolTip = appName
        }

        let menu = NSMenu()
        addCommonItems(to: menu)
        menu.addItem(NSMenuItem.separator())
        let aboutItem = NSMenuItem(title: "About \(appName)", action: #selector(showAbout), keyEquivalent: "")
        aboutItem.target = self
        menu.addItem(aboutItem)
        menu.addItem(NSMenuItem(title: "Quit \(appName)", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))
        statusItem.menu = menu
    }

    // Monochrome take on the app icon (two speakers above a sofa), drawn as a template
    // image so macOS tints it to match the menu bar in light and dark mode.
    func makeStatusItemImage() -> NSImage {
        let config = NSImage.SymbolConfiguration(pointSize: 16, weight: .regular)
        let speaker = NSImage(systemSymbolName: "hifispeaker.fill", accessibilityDescription: nil)?.withSymbolConfiguration(config)
        let sofa = NSImage(systemSymbolName: "sofa.fill", accessibilityDescription: nil)?.withSymbolConfiguration(config)

        let image = NSImage(size: NSSize(width: 22, height: 18), flipped: false) { rect in
            func draw(_ symbol: NSImage?, height: CGFloat, centerX: CGFloat, y: CGFloat) {
                guard let symbol = symbol, symbol.size.height > 0 else { return }
                let width = symbol.size.width * height / symbol.size.height
                symbol.draw(in: NSRect(x: centerX - width / 2, y: y, width: width, height: height))
            }
            draw(sofa, height: 9.5, centerX: rect.midX, y: 0)
            draw(speaker, height: 7.5, centerX: 4.5, y: rect.height - 7.5)
            draw(speaker, height: 7.5, centerX: rect.width - 4.5, y: rect.height - 7.5)
            return true
        }
        image.isTemplate = true
        image.accessibilityDescription = appName
        return image
    }

    @objc func showAbout() {
        NSApp.activate(ignoringOtherApps: true)
        NSApp.orderFrontStandardAboutPanel(nil)
    }

    func makeMainMenu() -> NSMenu {
        let mainMenu = NSMenu()
        let appMenuItem = NSMenuItem()
        mainMenu.addItem(appMenuItem)

        let appMenu = NSMenu()
        appMenu.addItem(NSMenuItem(title: "About \(appName)", action: #selector(NSApplication.orderFrontStandardAboutPanel(_:)), keyEquivalent: ""))
        appMenu.addItem(NSMenuItem.separator())
        addCommonItems(to: appMenu)
        appMenu.addItem(NSMenuItem.separator())
        appMenu.addItem(NSMenuItem(title: "Quit \(appName)", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))

        appMenuItem.submenu = appMenu
        return mainMenu
    }

    func addCommonItems(to menu: NSMenu) {
        let runItem = NSMenuItem(title: "Run Now", action: #selector(runScript), keyEquivalent: "r")
        runItem.target = self
        runItem.image = NSImage(systemSymbolName: "play.fill", accessibilityDescription: "Run")
        menu.addItem(runItem)

        menu.addItem(NSMenuItem.separator())
        let deviceNameItem = NSMenuItem(title: deviceNameTitle, action: nil, keyEquivalent: "")
        deviceNameItem.isEnabled = false
        menu.addItem(deviceNameItem)
        deviceNameItems.append(deviceNameItem)

        let settingsItem = NSMenuItem(title: "Set Device Name...", action: #selector(openSettings), keyEquivalent: ",")
        settingsItem.target = self
        menu.addItem(settingsItem)

        menu.addItem(NSMenuItem.separator())
        let launchAtLoginItem = NSMenuItem(title: "Launch at Login", action: #selector(toggleLaunchAtLogin(_:)), keyEquivalent: "")
        launchAtLoginItem.target = self
        launchAtLoginItem.image = NSImage(systemSymbolName: "power", accessibilityDescription: "Launch at Login")
        menu.addItem(launchAtLoginItem)

        let checkForUpdatesItem = NSMenuItem(title: "Check for Updates…", action: #selector(checkForUpdates), keyEquivalent: "")
        checkForUpdatesItem.target = self
        menu.addItem(checkForUpdatesItem)

        let updatesItem = NSMenuItem(title: "Automatically Check for Updates", action: #selector(toggleAutomaticUpdateChecks(_:)), keyEquivalent: "")
        updatesItem.target = self
        menu.addItem(updatesItem)

        let dockItem = NSMenuItem(title: dockIconCommand, action: #selector(toggleDockIcon(_:)), keyEquivalent: "")
        dockItem.target = self
        menu.addItem(dockItem)
    }
}

// Main entry point
let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.run()
