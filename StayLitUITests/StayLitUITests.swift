import XCTest

/// Every test launches the app with `-demo`: doubles only, so no `sudo`, `pmset` or `osascript` runs.
nonisolated final class StayLitUITests: XCTestCase {
    private static let states = [
        "asleep", "asleepAgents", "lit", "litAgents",
        "unauthorized", "report", "blockedBattery", "tooHot",
    ]
    private static let appearances = ["light", "dark"]

    @MainActor
    private func launchDemo(_ state: String, appearance: String) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments += ["-demo", state, "-demoAppearance", appearance]
        app.launch()
        // The app is an agent (no Dock icon): without this, the window can stay behind other apps
        // and a window screenshot shows whatever covers it.
        app.activate()
        return app
    }

    @MainActor
    func testCaptureDemoStates() {
        continueAfterFailure = false
        for state in Self.states {
            for appearance in Self.appearances {
                let app = launchDemo(state, appearance: appearance)
                let window = app.windows["Stay Lit demo"]
                XCTAssertTrue(window.waitForExistence(timeout: 10), "\(state)-\(appearance)")
                // Lets the entrance animation settle before the capture.
                Thread.sleep(forTimeInterval: 2)
                let shot = XCTAttachment(screenshot: window.screenshot())
                shot.name = "\(state)-\(appearance)"
                shot.lifetime = .keepAlways
                add(shot)
                app.terminate()
            }
        }
    }

    @MainActor
    func testIdentifiersOnLitAgents() {
        continueAfterFailure = false
        let app = launchDemo("litAgents", appearance: "light")
        defer { app.terminate() }
        XCTAssertTrue(app.windows["Stay Lit demo"].waitForExistence(timeout: 10))
        let identifiers = [
            "sleepStatusLabel", "sleepToggle", "agentsLabel", "sleepDetailLabel",
            "agentsGuardToggle", "agentsDoneDelayPicker", "durationPicker", "batteryGuardToggle", "batteryThresholdPicker",
            "temperatureGuardToggle", "launchAtLoginToggle",
            "removeAuthorizationButton", "quitButton",
        ]
        for identifier in identifiers {
            let element = app.descendants(matching: .any)[identifier]
            XCTAssertTrue(element.waitForExistence(timeout: 5), "missing \(identifier)")
        }
    }

    /// The menus set their value a moment after the click: it must stay, not fall back.
    @MainActor
    func testTheDurationMenuKeepsTheChoice() {
        continueAfterFailure = false
        let app = launchDemo("lit", appearance: "light")
        defer { app.terminate() }
        let menu = app.popUpButtons["durationPicker"]
        XCTAssertTrue(menu.waitForExistence(timeout: 10))
        menu.click()
        app.menuItems["8 hours"].click()
        let chosen = expectation(for: NSPredicate(format: "value == %@", "8 hours"), evaluatedWith: menu)
        wait(for: [chosen], timeout: 5)
        Thread.sleep(forTimeInterval: 1)
        XCTAssertEqual(menu.value as? String, "8 hours")
    }

    /// The menus share one column, and so do the switches.
    @MainActor
    func testTheMenusLineUp() {
        continueAfterFailure = false
        let app = launchDemo("litAgents", appearance: "light")
        defer { app.terminate() }
        let agents = app.popUpButtons["agentsDoneDelayPicker"]
        XCTAssertTrue(agents.waitForExistence(timeout: 10))
        for identifier in ["durationPicker", "batteryThresholdPicker"] {
            let menu = app.popUpButtons[identifier]
            XCTAssertEqual(menu.frame.minX, agents.frame.minX, accuracy: 0.5, identifier)
            XCTAssertEqual(menu.frame.maxX, agents.frame.maxX, accuracy: 0.5, identifier)
        }
    }
}
