import XCTest
import MacParakeetCore
@testable import MacParakeet
@testable import MacParakeetViewModels

@MainActor
final class NetworkSilenceTests: XCTestCase {
    func testPhoneHomeSurfacesAreCompileTimeOff() {
        XCTAssertFalse(AppFeatures.sparkleUpdatesEnabled)
        XCTAssertFalse(AppFeatures.telemetryNetworkEnabled)
        XCTAssertFalse(AppFeatures.licenseNetworkEnabled)
    }

    func testSettingsSearchHidesPhoneHomeDestinations() {
        let ids = Set(SettingsSearchIndex.entries.map(\.id))
        XCTAssertFalse(ids.contains("system.updates"))
        XCTAssertFalse(ids.contains("system.updates.autoCheck"))
        XCTAssertFalse(ids.contains("system.updates.autoDownload"))
        XCTAssertFalse(ids.contains("system.updates.manualCheck"))
        XCTAssertFalse(ids.contains("system.privacy"))
        XCTAssertFalse(ids.contains("system.privacy.telemetry"))
    }
}
