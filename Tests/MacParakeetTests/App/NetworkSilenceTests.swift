import XCTest
import MacParakeetCore
@testable import MacParakeet
@testable import MacParakeetViewModels

@MainActor
final class NetworkSilenceTests: XCTestCase {
    func testPhoneHomeSurfacesAreCompileTimeOff() {
        XCTAssertFalse(AppFeatures.discoverEnabled)
        XCTAssertFalse(AppFeatures.feedbackEnabled)
        XCTAssertFalse(AppFeatures.sparkleUpdatesEnabled)
        XCTAssertFalse(AppFeatures.telemetryNetworkEnabled)
    }

    func testSidebarOmitsFeedbackWhenDisabled() {
        XCTAssertFalse(SidebarItem.configItems.contains(.feedback))
        XCTAssertTrue(SidebarItem.configItems.contains(.vocabulary))
        XCTAssertTrue(SidebarItem.configItems.contains(.settings))
    }

    func testDiscoverAndFeedbackNavigationFallBack() {
        let state = MainWindowState()

        state.navigate(to: .discover)
        XCTAssertEqual(state.selectedItem, .dictations)

        state.navigate(to: .feedback)
        XCTAssertEqual(state.selectedItem, .settings)
    }

    func testSettingsSearchHidesPhoneHomeDestinations() {
        let ids = Set(SettingsSearchIndex.entries.map(\.id))
        XCTAssertFalse(ids.contains("system.appearance.discover"))
        XCTAssertFalse(ids.contains("system.updates"))
        XCTAssertFalse(ids.contains("system.updates.autoCheck"))
        XCTAssertFalse(ids.contains("system.updates.autoDownload"))
        XCTAssertFalse(ids.contains("system.updates.manualCheck"))
        XCTAssertFalse(ids.contains("system.privacy"))
        XCTAssertFalse(ids.contains("system.privacy.telemetry"))
    }
}
