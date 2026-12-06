import Sparkle
import SwiftUI
import MacParakeetCore
import MacParakeetViewModels

enum SidebarItem: String, CaseIterable, Identifiable {
    case ask = "Ask"
    case sharedPages = "Shared pages"
    case dictations = "Dictations"
    case vocabulary = "Vocabulary"
    case settings = "Settings"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .ask: return "text.bubble"
        case .sharedPages: return "link"
        case .dictations: return "clock.arrow.circlepath"
        case .vocabulary: return "book.fill"
        case .settings: return "gearshape"
        }
    }

    var isAvailable: Bool {
        switch self {
        case .ask: return AppFeatures.isAskWorkspaceAvailable()
        case .sharedPages: return AppFeatures.isShareLinksAvailable()
        case .dictations, .vocabulary, .settings: return true
        }
    }

    /// Primary features — the core things users do.
    static var primaryItems: [SidebarItem] {
        var items: [SidebarItem] = []
        if AppFeatures.isAskWorkspaceAvailable() { items.append(.ask) }
        items.append(.dictations)
        if AppFeatures.isShareLinksAvailable() { items.append(.sharedPages) }
        return items
    }

    /// Configuration and support items.
    static var configItems: [SidebarItem] {
        [.vocabulary, .settings]
    }
}

struct MainWindowView: View {
    @Bindable var state: MainWindowState
    @State private var showGlobalCancelConfirmation = false
    @State private var showingPromptLibrary = false
    @State private var askHandoffError: String?

    let transcriptionViewModel: TranscriptionViewModel
    let historyViewModel: DictationHistoryViewModel
    let settingsViewModel: SettingsViewModel
    let llmSettingsViewModel: LLMSettingsViewModel
    let voiceProfilesViewModel: VoiceProfilesViewModel
    let chatViewModel: TranscriptChatViewModel
    let promptResultsViewModel: PromptResultsViewModel
    let promptsViewModel: PromptsViewModel
    let transformsViewModel: TransformsViewModel
    let customWordsViewModel: CustomWordsViewModel
    let textSnippetsViewModel: TextSnippetsViewModel
    let vocabularyBackupViewModel: VocabularyBackupViewModel
    let libraryViewModel: TranscriptionLibraryViewModel
    let askWorkspaceViewModel: AskWorkspaceViewModel
    let meetingsWorkspaceViewModel: MeetingsWorkspaceViewModel
    let meetingPillViewModel: MeetingRecordingPillViewModel
    let meetingSplitViewModel: MeetingSplitViewModel
    let shareManagementViewModel: ShareManagementViewModel?
    let updater: SPUUpdater?
    let onRecordMeeting: () -> Void
    let onOpenAskSource: (UUID) -> Void
    let onPauseToggleMeeting: (() -> Void)?
    /// Routed to `AppHotkeyCoordinator.suspend` / `resume` while a hotkey
    /// recorder is active. Passed through to `SettingsView`.
    let onHotkeyRecordingStateChanged: (Bool) -> Void

    var body: some View {
        VStack(spacing: 0) {
            NavigationSplitView {
                List(selection: $state.selectedItem) {
                    Section {
                        ForEach(SidebarItem.primaryItems) { item in
                            SidebarItemLabel(item: item)
                                .tag(item)
                                .accessibilityIdentifier("sidebar-\(item.rawValue)")
                                .accessibilityAction { state.selectedItem = item }
                        }
                    }

                    Section {
                        ForEach(SidebarItem.configItems) { item in
                            Label(item.rawValue, systemImage: item.icon)
                                .tag(item)
                        }
                    }
                }
                .listStyle(.sidebar)
                .tint(DesignSystem.Colors.accent)
                .navigationSplitViewColumnWidth(min: 170, ideal: DesignSystem.Layout.sidebarMinWidth, max: 240)
            } detail: {
                Group {
                    switch state.selectedItem {
                    case .ask:
                        if AppFeatures.isAskWorkspaceAvailable() {
                            AskWorkspaceView(
                                model: askWorkspaceViewModel,
                                onOpenAISettings: { state.navigateToSettings(tab: .ai) },
                                onOpenSource: onOpenAskSource
                            )
                        }
                    case .dictations:
                        DictationHistoryView(viewModel: historyViewModel)
                    case .sharedPages:
                        if let sharing = shareManagementViewModel {
                            SharedSharesView(model: sharing) { state.selectedItem = .dictations }
                        }
                    case .vocabulary:
                        VocabularyView(
                            settingsViewModel: settingsViewModel,
                            customWordsViewModel: customWordsViewModel,
                            textSnippetsViewModel: textSnippetsViewModel,
                            backupViewModel: vocabularyBackupViewModel
                        )
                    case .settings:
                        SettingsView(
                            viewModel: settingsViewModel,
                            llmSettingsViewModel: llmSettingsViewModel,
                            voiceProfilesViewModel: voiceProfilesViewModel,
                            updater: updater,
                            transformHotkeys: transformsViewModel.transforms,
                            requestedTab: state.requestedSettingsTab,
                            requestedAnchor: state.requestedSettingsAnchor,
                            requestedTabRevision: state.requestedSettingsTabRevision,
                            onRequestedTabConsumed: {
                                state.consumeRequestedSettingsTab()
                            },
                            onHotkeyRecordingStateChanged: onHotkeyRecordingStateChanged
                        )
                    }
                }
            }

            if showGlobalProgressBar {
                globalTranscriptionBottomBar
            }
        }
        .frame(
            minWidth: 860,
            minHeight: DesignSystem.Layout.windowMinHeight
        )
        .environment(\.shareManagement, shareManagementViewModel)
        // Presented from the window root, not the Library list: a finishing
        // transcription or menu navigation replaces the list while the sheet
        // may hold an unsaved prompt edit.
        .sheet(
            isPresented: $showingPromptLibrary,
            onDismiss: {
                promptsViewModel.editingPrompt = nil
                promptResultsViewModel.loadVisiblePrompts()
            }
        ) {
            PromptLibraryView(viewModel: promptsViewModel)
        }
        .sheet(item: Binding(get: { shareManagementViewModel?.draft }, set: { shareManagementViewModel?.draft = $0 })) {
            draft in
            if let sharing = shareManagementViewModel {
                ShareTranscriptSheet(draft: draft, management: sharing)
                    .onDisappear { Task { await sharing.refresh() } }
            }
        }
        .alert(
            "Could not open Ask",
            isPresented: Binding(
                get: { askHandoffError != nil },
                set: { if !$0 { askHandoffError = nil } }
            )
        ) {
            Button("OK", role: .cancel) { askHandoffError = nil }
        } message: {
            Text(askHandoffError ?? "")
        }
        .alert("Cancel All Transcriptions?", isPresented: $showGlobalCancelConfirmation) {
            Button("Cancel All", role: .destructive) {
                transcriptionViewModel.cancelBatch()
            }
            Button("Continue", role: .cancel) {}
        } message: {
            Text("This stops the remaining files in the batch. Files already transcribed are kept in your Library.")
        }
        .onChange(of: transcriptionViewModel.isTranscribing) { _, isTranscribing in
            if !isTranscribing {
                state.showingProgressDetail = false
            }
        }
        .onChange(of: state.selectedItem) { _, newItem in
            // Bulk-selection mode is a History-only affordance living on a
            // process-lifetime singleton, so tear it down at the navigation
            // boundary when the user leaves the Dictations section. Handled here
            // rather than via `DictationHistoryView.onDisappear`, which can fire
            // on transient macOS view-lifecycle events and reset an active
            // selection mid-browse.
            if newItem != .dictations {
                historyViewModel.exitBulkSelection()
            }
        }
    }

    /// Show the global bottom bar when transcribing on any tab except Transcribe (which has its own detailed view)
    private var showGlobalProgressBar: Bool {
        transcriptionViewModel.isTranscribing || transcriptionViewModel.isBatchActive
    }

    private var globalTranscriptionBottomBar: some View {
        HStack(spacing: DesignSystem.Spacing.md) {
            SpinnerRingView(size: 18, revolutionDuration: 2.0, tintColor: DesignSystem.Colors.accent)

            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text(transcriptionViewModel.transcribingFileName)
                        .font(DesignSystem.Typography.caption.weight(.semibold))
                        .lineLimit(1)
                        .truncationMode(.middle)

                    Text("On-device")
                        .font(.system(size: 9, weight: .bold, design: .rounded))
                        .foregroundStyle(DesignSystem.Colors.successGreen)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Capsule().fill(DesignSystem.Colors.successGreen.opacity(0.12)))
                }

                HStack(spacing: 6) {
                    Text(
                        transcriptionViewModel.isBatchActive
                            ? transcriptionViewModel.batchStatusHeadline
                            : transcriptionViewModel.progressHeadline
                    )
                    .font(DesignSystem.Typography.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)

                    Text("\u{00B7}")
                        .foregroundStyle(.tertiary)

                    Text("Safe to browse elsewhere")
                        .font(DesignSystem.Typography.micro)
                        .foregroundStyle(.tertiary)
                }
            }

            if let fraction = transcriptionViewModel.transcriptionProgress {
                Spacer(minLength: DesignSystem.Spacing.sm)

                HStack(spacing: DesignSystem.Spacing.sm) {
                    ProgressView(value: fraction)
                        .progressViewStyle(.linear)
                        .tint(DesignSystem.Colors.accent)
                        .frame(width: 96)

                    Text("\(Int((fraction * 100).rounded()))%")
                        .font(DesignSystem.Typography.caption.monospacedDigit().weight(.semibold))
                        .foregroundStyle(.secondary)
                        .frame(minWidth: 32, alignment: .trailing)
                }
            }

            Spacer()

            if transcriptionViewModel.isBatchActive {
                Button {
                    showGlobalCancelConfirmation = true
                } label: {
                    Text("Cancel all")
                        .font(DesignSystem.Typography.caption.weight(.semibold))
                        .foregroundStyle(DesignSystem.Colors.errorRed)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(
                            RoundedRectangle(cornerRadius: DesignSystem.Layout.buttonCornerRadius)
                                .fill(DesignSystem.Colors.errorRed.opacity(0.1))
                        )
                }
                .buttonStyle(.plain)
            } else {
                Button {
                    transcriptionViewModel.currentTranscription = nil
                } label: {
                    Text("View")
                        .font(DesignSystem.Typography.caption.weight(.semibold))
                        .foregroundStyle(DesignSystem.Colors.accent)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(
                            RoundedRectangle(cornerRadius: DesignSystem.Layout.buttonCornerRadius)
                                .fill(DesignSystem.Colors.accent.opacity(0.1))
                        )
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, DesignSystem.Spacing.lg)
        .padding(.vertical, DesignSystem.Spacing.sm)
        .background(DesignSystem.Colors.cardBackground)
        .overlay(alignment: .top) {
            Divider()
        }
    }
}

private struct SidebarItemLabel: View {
    let item: SidebarItem

    var body: some View {
        Label(item.rawValue, systemImage: item.icon)
    }
}
