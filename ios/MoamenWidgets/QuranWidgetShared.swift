import Foundation

/// الحالة المشتركة بين التطبيق وويدجت المشغّل عن طريق App Group.
/// لازم نفس الـ App Group يتسجّل في حساب Apple Developer وفي الـ entitlements
/// للـ Runner والـ extension.
enum QuranWidgetShared {
    static let appGroupId = "group.com.samirkahlawy.moamenpro"

    static let reciterKey = "quran_widget_reciter"
    static let surahKey = "quran_widget_surah"
    static let playingKey = "quran_widget_playing"
    static let commandKey = "quran_widget_command"

    static var defaults: UserDefaults? { UserDefaults(suiteName: appGroupId) }

    static var reciter: String { defaults?.string(forKey: reciterKey) ?? "" }
    static var surah: String { defaults?.string(forKey: surahKey) ?? "" }
    static var isPlaying: Bool { defaults?.bool(forKey: playingKey) ?? false }
    static var hasTrack: Bool { !reciter.isEmpty || !surah.isEmpty }

    /// أمر مستني التطبيق ياخده (toggle / next / previous).
    static var pendingCommand: String? {
        get { defaults?.string(forKey: commandKey) }
        set { defaults?.set(newValue, forKey: commandKey) }
    }
}
