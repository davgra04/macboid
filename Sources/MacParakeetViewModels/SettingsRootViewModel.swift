import Foundation
import MacParakeetCore

public enum SettingsCaptureWorkflow: String, CaseIterable, Identifiable, Sendable {
    case dictation
    case transcription
    case meetings

    public var id: String { rawValue }

    public static let `default`: SettingsCaptureWorkflow = .dictation

    public var isVisible: Bool {
        switch self {
        case .dictation: return true
        case .transcription: return AppFeatures.fileTranscriptionEnabled
        case .meetings: return AppFeatures.meetingRecordingEnabled
        }
    }

    public static var visibleCases: [SettingsCaptureWorkflow] {
        allCases.filter(\.isVisible)
    }
}

/// Coordinator view-model for the tabbed Settings panel.
///
/// Owns purely-UI state that spans tabs:
/// - `activeTab` — currently visible tab; persisted across launches via
///   UserDefaults so a user who lives in System (e.g. while auditing
///   permissions) returns there on next launch.
/// - `activeCaptureWorkflow` — currently selected workflow inside the Capture
///   tab; persisted so reopening Settings keeps the user's place.
/// - `searchQuery` — top-of-panel search text; non-empty switches the panel
///   into flat-results mode.
///
/// Intentionally does not own settings forms or service state. Sub-VMs
/// (`Capture`, `Engine`, `AI`, `System`) will be wired in subsequent commits
/// and addressed by the parent view, not stored here. Keeping this VM small is
/// the explicit remedy for the 1,265-line god-object pattern that motivated
/// the split.
@MainActor
@Observable
public final class SettingsRootViewModel {
    /// UserDefaults key for the last-viewed tab. Scoped to the root VM
    /// because it is a UI-only preference and does not belong in the runtime
    /// preferences contract consumed by Core services.
    public static let lastViewedTabKey = "settings.lastViewedTab"
    public static let lastCaptureWorkflowKey = "settings.capture.lastWorkflow"

    public var activeTab: SettingsTab {
        didSet {
            guard activeTab != oldValue else { return }
            defaults.set(activeTab.rawValue, forKey: Self.lastViewedTabKey)
        }
    }

    public var searchQuery: String = ""

    public var activeCaptureWorkflow: SettingsCaptureWorkflow {
        didSet {
            guard activeCaptureWorkflow != oldValue else { return }
            defaults.set(activeCaptureWorkflow.rawValue, forKey: Self.lastCaptureWorkflowKey)
        }
    }

    /// `true` when the user has typed something into the search field. The
    /// view collapses the tab layout into flat results in this state.
    /// Trims `.whitespacesAndNewlines` so a pasted newline can't enter
    /// search mode while `SettingsSearchIndex.matches` (which also trims
    /// newlines) returns nothing — that mismatch produces a confusing
    /// "No matches" state for what is effectively an empty query.
    public var isSearching: Bool {
        !searchQuery.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private let defaults: UserDefaults

    public init(defaults: UserDefaults = .standard, initialTab: SettingsTab? = nil) {
        self.defaults = defaults
        if let raw = defaults.string(forKey: Self.lastCaptureWorkflowKey),
           let restored = SettingsCaptureWorkflow(rawValue: raw), restored.isVisible {
            self.activeCaptureWorkflow = restored
        } else {
            self.activeCaptureWorkflow = .default
        }
        if let initialTab, initialTab.isVisible {
            self.activeTab = initialTab
            defaults.set(initialTab.rawValue, forKey: Self.lastViewedTabKey)
        } else if let raw = defaults.string(forKey: Self.lastViewedTabKey),
           let restored = SettingsTab(rawValue: raw), restored.isVisible {
            self.activeTab = restored
        } else {
            self.activeTab = .default
        }
    }

    /// Opens Settings to a specific top-level tab and exits search mode so
    /// callers from feature empty states land on the destination itself.
    /// Hidden tabs fall back to the default so a stale request cannot show
    /// a gated surface.
    public func open(tab: SettingsTab) {
        activeTab = tab.isVisible ? tab : .default
        clearSearch()
    }

    /// Clears the search query and returns the panel to the tabbed layout.
    /// Called by the search field's clear button and `Esc` handler.
    public func clearSearch() {
        searchQuery = ""
    }
}
