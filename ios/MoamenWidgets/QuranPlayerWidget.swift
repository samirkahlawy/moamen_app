import SwiftUI
import WidgetKit

struct QuranPlayerEntry: TimelineEntry {
    let date: Date
    let reciter: String
    let surah: String
    let isPlaying: Bool
}

struct QuranPlayerProvider: TimelineProvider {
    func placeholder(in context: Context) -> QuranPlayerEntry {
        QuranPlayerEntry(date: Date(), reciter: "القارئ", surah: "السورة", isPlaying: false)
    }

    func getSnapshot(in context: Context, completion: @escaping (QuranPlayerEntry) -> Void) {
        completion(currentEntry())
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<QuranPlayerEntry>) -> Void) {
        // مفيش تحديث دوري: التطبيق هو اللي بيطلب تحديث الويدجت لما الحالة تتغير.
        completion(Timeline(entries: [currentEntry()], policy: .never))
    }

    private func currentEntry() -> QuranPlayerEntry {
        QuranPlayerEntry(
            date: Date(),
            reciter: QuranWidgetShared.reciter,
            surah: QuranWidgetShared.surah,
            isPlaying: QuranWidgetShared.isPlaying
        )
    }
}

struct QuranPlayerWidget: Widget {
    let kind: String = "QuranPlayerWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: QuranPlayerProvider()) { entry in
            QuranPlayerWidgetView(entry: entry)
        }
        .configurationDisplayName("مشغّل القرآن")
        .description("تشغيل السورة وإيقافها والتنقل بين السور من الشاشة الرئيسية.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

struct QuranPlayerWidgetView: View {
    @Environment(\.widgetFamily) private var family

    let entry: QuranPlayerEntry

    private let accent = Color(red: 0.078, green: 0.537, blue: 0.478)
    private let ink = Color(red: 0.059, green: 0.090, blue: 0.165)

    var body: some View {
        if #available(iOS 17.0, *) {
            content.containerBackground(for: .widget) { glassBackdrop }
        } else {
            ZStack {
                glassBackdrop
                content
            }
        }
    }

    // MARK: - الخلفية الزجاجية

    /// على iOS ده زجاج حقيقي: النظام بياخد ورق الحائط اللي ورا الويدجت
    /// ويعمل blur حقيقي عن طريق .ultraThinMaterial، وفوقه طبقة ألوان بتاعتنا.
    private var glassBackdrop: some View {
        ZStack {
            LinearGradient(
                colors: [
                    accent.opacity(0.55),
                    Color(red: 0.33, green: 0.45, blue: 0.78).opacity(0.45)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .blur(radius: 24)

            Rectangle().fill(.ultraThinMaterial)

            LinearGradient(
                colors: [Color.white.opacity(0.55), Color.white.opacity(0.05), Color.clear],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }
    }

    // MARK: - المحتوى

    private var content: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(entry.reciter.isEmpty ? "مشغّل القرآن" : entry.reciter)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(ink.opacity(0.6))
                .lineLimit(1)

            Text(entry.surah.isEmpty ? "افتح التطبيق واختار سورة" : entry.surah)
                .font(.system(size: family == .systemSmall ? 17 : 16, weight: .bold))
                .foregroundStyle(ink)
                .lineLimit(family == .systemSmall ? 2 : 1)
                .minimumScaleFactor(0.7)

            Text(entry.isPlaying ? "قيد التشغيل" : "متوقف")
                .font(.system(size: 10, weight: .medium))
                .foregroundStyle(entry.isPlaying ? accent : ink.opacity(0.35))

            Spacer(minLength: 4)

            controls
        }
        .padding(12)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    @ViewBuilder
    private var controls: some View {
        if #available(iOS 17.0, *) {
            HStack(spacing: 10) {
                Button(intent: PreviousSurahIntent()) {
                    icon("backward.end.fill", size: 30)
                }
                .buttonStyle(.plain)

                Button(intent: TogglePlaybackIntent()) {
                    icon(entry.isPlaying ? "pause.fill" : "play.fill", size: 36)
                }
                .buttonStyle(.plain)

                Button(intent: NextSurahIntent()) {
                    icon("forward.end.fill", size: 30)
                }
                .buttonStyle(.plain)
            }
        } else {
            // iOS 16 وأقدم: مفيش أزرار تفاعلية جوه الويدجت، فالضغط بيفتح التطبيق.
            Link(destination: URL(string: "moamen://player")!) {
                HStack(spacing: 10) {
                    icon("backward.end.fill", size: 30)
                    icon(entry.isPlaying ? "pause.fill" : "play.fill", size: 36)
                    icon("forward.end.fill", size: 30)
                }
            }
        }
    }

    private func icon(_ symbol: String, size: CGFloat) -> some View {
        ZStack {
            Circle()
                .fill(Color.white.opacity(0.35))
                .overlay(Circle().stroke(Color.white.opacity(0.75), lineWidth: 1))
            Image(systemName: symbol)
                .font(.system(size: size * 0.42, weight: .bold))
                .foregroundStyle(ink)
        }
        .frame(width: size, height: size)
    }
}
