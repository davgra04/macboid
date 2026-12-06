import Foundation

/// Pure checks that used to refuse a Sparkle update. Sparkle is unlinked in
/// this fork. The predicates stay so tests still cover dev-build and
/// meeting-recording cases.
///
/// Gates update checks against two conditions where letting an update
/// proceed would lose user data or be wrong:
///
/// 1. **Active meeting recording.** ADR-019's recording-lock recovery covers a
///    crash, but a Sparkle-driven `Quit + relaunch` is an *orderly* terminate
///    that wouldn't trip the lock-file recovery path the same way -- and the
///    user would still lose the in-flight live notes from the 250 ms debounce
///    window. Easier to refuse the check entirely while a recording is in
///    progress and let the user re-check after they stop.
///
/// 2. **Dev / sentinel build versions.** A locally-built `0.0.0` / `dev` /
///    `*pdx*` binary running in release config could otherwise auto-update
///    itself to whatever's currently shipped at
///    `https://macparakeet.com/appcast.xml`, which is the wrong outcome -- a
///    developer running their work-in-progress shouldn't suddenly find their
///    app replaced with the production build mid-session.
///
enum SparkleUpdateGuard {
    enum BlockReason: Equatable {
        case devBuild(version: String?)
        case meetingRecordingActive
    }

    /// Returns `true` for the local-build sentinel versions that should never
    /// have triggered an update. Treats `nil` and the empty string as "dev"
    /// because a missing `CFBundleShortVersionString` is itself a sign of a
    /// non-released build.
    static func isDevBuildVersion(_ version: String?) -> Bool {
        guard let raw = version else { return true }
        let normalized = raw.trimmingCharacters(in: .whitespaces).lowercased()
        if normalized.isEmpty { return true }
        if normalized == "0.0.0" || normalized == "dev" { return true }
        if normalized.contains("pdx") { return true }
        return false
    }

    static func blockReason(appVersion: String?, isMeetingRecordingActive: Bool) -> BlockReason? {
        if isDevBuildVersion(appVersion) {
            return .devBuild(version: appVersion)
        }
        if isMeetingRecordingActive {
            return .meetingRecordingActive
        }
        return nil
    }
}
