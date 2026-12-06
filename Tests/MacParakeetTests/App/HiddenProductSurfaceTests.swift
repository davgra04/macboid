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
    }

    func testSidebarShowsDictationLoopOnly() {
        XCTAssertEqual(SidebarItem.primaryItems, [.dictations])
        XCTAssertEqual(SidebarItem.configItems, [.vocabulary, .settings])
        XCTAssertFalse(SidebarItem.transcribe.isAvailable)
        XCTAssertFalse(SidebarItem.library.isAvailable)
        XCTAssertFalse(SidebarItem.meetings.isAvailable)
        XCTAssertTrue(SidebarItem.dictations.isAvailable)
        XCTAssertTrue(SidebarItem.vocabulary.isAvailable)
        XCTAssertTrue(SidebarItem.settings.isAvailable)
    }

    func testSettingsCatalogHidesUnusedTabsAndWorkflows() {
        XCTAssertEqual(SettingsTab.visibleCases, [.capture, .engine, .system])
        XCTAssertEqual(SettingsCaptureWorkflow.visibleCases, [.dictation])
    }

    func testHiddenSidebarNavigationFallsBack() {
        let state = MainWindowState()

        state.navigate(to: .transcribe)
        XCTAssertEqual(state.selectedItem, .dictations)

        state.navigate(to: .library)
        XCTAssertEqual(state.selectedItem, .dictations)

        state.navigate(to: .meetings)
        XCTAssertEqual(state.selectedItem, .dictations)

        state.navigate(to: .transforms)
        XCTAssertEqual(state.selectedItem, .settings)
    }
}
