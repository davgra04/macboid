import XCTest
import MacParakeetCore
@testable import MacParakeet
@testable import MacParakeetViewModels

@MainActor
final class HiddenProductSurfaceTests: XCTestCase {
    func testUnusedProductSurfacesAreCompileTimeOff() {
        XCTAssertFalse(AppFeatures.meetingRecordingEnabled)
        XCTAssertFalse(AppFeatures.calendarEnabled)
        XCTAssertFalse(AppFeatures.meetingAutoStopEnabled)
        XCTAssertFalse(AppFeatures.meetingCaptureReliabilityEnabled)
        XCTAssertFalse(AppFeatures.meetingActivityDetectionEnabled)
        XCTAssertFalse(AppFeatures.meetingVadLiveChunkingEnabled)
        XCTAssertFalse(AppFeatures.transformsEnabled)
        XCTAssertFalse(AppFeatures.fileTranscriptionEnabled)
        XCTAssertFalse(AppFeatures.libraryEnabled)
        XCTAssertFalse(AppFeatures.aiFeaturesEnabled)
        XCTAssertFalse(AppFeatures.askWorkspaceEnabled)
        XCTAssertFalse(AppFeatures.shareLinksEnabled)
        XCTAssertFalse(AppFeatures.licenseNetworkEnabled)
    }

    func testSidebarShowsDictationLoopOnly() {
        XCTAssertEqual(SidebarItem.primaryItems, [.dictations])
        XCTAssertEqual(SidebarItem.configItems, [.vocabulary, .settings])
        XCTAssertEqual(SidebarItem.allCases, [.dictations, .vocabulary, .settings])
        XCTAssertTrue(SidebarItem.dictations.isAvailable)
        XCTAssertTrue(SidebarItem.vocabulary.isAvailable)
        XCTAssertTrue(SidebarItem.settings.isAvailable)
    }

    func testSettingsCatalogHidesUnusedTabsAndWorkflows() {
        XCTAssertEqual(SettingsTab.visibleCases, [.capture, .engine, .system])
        XCTAssertEqual(SettingsCaptureWorkflow.visibleCases, [.dictation])
    }
}
