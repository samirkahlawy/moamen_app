import AppIntents
import WidgetKit

/// أزرار الويدجت التفاعلية (iOS 17+).
/// مفيش جلسة صوت جوه الويدجت، فكل زر بيسجّل الأمر ويفتح التطبيق ينفّذه.
@available(iOS 17.0, *)
struct TogglePlaybackIntent: AppIntent {
    static var title: LocalizedStringResource = "تشغيل أو إيقاف"
    static var openAppWhenRun: Bool = true

    func perform() async throws -> some IntentResult {
        QuranWidgetShared.pendingCommand = "toggle"
        WidgetCenter.shared.reloadAllTimelines()
        return .result()
    }
}

@available(iOS 17.0, *)
struct NextSurahIntent: AppIntent {
    static var title: LocalizedStringResource = "السورة التالية"
    static var openAppWhenRun: Bool = true

    func perform() async throws -> some IntentResult {
        QuranWidgetShared.pendingCommand = "next"
        WidgetCenter.shared.reloadAllTimelines()
        return .result()
    }
}

@available(iOS 17.0, *)
struct PreviousSurahIntent: AppIntent {
    static var title: LocalizedStringResource = "السورة السابقة"
    static var openAppWhenRun: Bool = true

    func perform() async throws -> some IntentResult {
        QuranWidgetShared.pendingCommand = "previous"
        WidgetCenter.shared.reloadAllTimelines()
        return .result()
    }
}
