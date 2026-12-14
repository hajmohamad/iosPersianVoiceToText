import Foundation

/// Supported language modes for Whisper transcription.
enum TranscriptionLanguage: String, CaseIterable, Identifiable, Codable {
    case auto
    case persian
    case english

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .auto: return "خودکار (Auto)"
        case .persian: return "فارسی"
        case .english: return "English"
        }
    }

    /// ISO 639-1 code passed to WhisperKit `DecodingOptions`, or `nil` for auto-detection.
    var whisperCode: String? {
        switch self {
        case .auto: return nil
        case .persian: return "fa"
        case .english: return "en"
        }
    }
}

/// Curated WhisperKit CoreML model variants suited for iOS devices.
enum WhisperModelOption: String, CaseIterable, Identifiable, Codable {
    case small = "openai_whisper-small"
    case largeV3Turbo = "openai_whisper-large-v3_turbo"
    case base = "openai_whisper-base"
    case tiny = "openai_whisper-tiny"

    var id: String { rawValue }

    var title: String {
        switch self {
        case .small: return "Small (پیشنهادی برای فارسی)"
        case .largeV3Turbo: return "Large v3 Turbo (بالاترین دقت)"
        case .base: return "Base (سبک و سریع)"
        case .tiny: return "Tiny (خیلی سبک - دقت کمتر برای فارسی)"
        }
    }

    var approximateSize: String {
        switch self {
        case .small: return "~250 MB"
        case .largeV3Turbo: return "~630 MB"
        case .base: return "~140 MB"
        case .tiny: return "~70 MB"
        }
    }

    var descriptionText: String {
        switch self {
        case .small:
            return "تعادل عالی بین سرعت و دقت برای فارسی و انگلیسی روی اکثر آیفون‌ها."
        case .largeV3Turbo:
            return "بهترین کیفیت تشخیص گفتار فارسی؛ مناسب آیفون‌های جدیدتر با رم ۶ گیگ به بالا."
        case .base:
            return "سریع و کم‌حجم؛ برای انگلیسی عالی و برای فارسی قابل قبول."
        case .tiny:
            return "حداقل حجم و بالاترین سرعت؛ بیشتر مناسب انگلیسی و تست سریع."
        }
    }
}

/// A timestamped segment produced by transcription.
struct VoiceSegment: Identifiable, Codable, Equatable {
    let id: UUID
    let start: Float
    let end: Float
    let text: String

    init(id: UUID = UUID(), start: Float, end: Float, text: String) {
        self.id = id
        self.start = start
        self.end = end
        self.text = text
    }

    var formattedRange: String {
        "\(Self.formatTime(start)) – \(Self.formatTime(end))"
    }

    private static func formatTime(_ seconds: Float) -> String {
        let total = max(0, Int(seconds.rounded(.down)))
        let mins = total / 60
        let secs = total % 60
        return String(format: "%02d:%02d", mins, secs)
    }
}

/// Saved transcription entry stored locally on the device.
struct TranscriptionItem: Identifiable, Codable, Equatable {
    let id: UUID
    let fileName: String
    let createdAt: Date
    let languageUsed: TranscriptionLanguage
    let detectedLanguage: String?
    let modelId: String
    let durationSeconds: Double?
    let text: String
    let segments: [VoiceSegment]

    init(
        id: UUID = UUID(),
        fileName: String,
        createdAt: Date = Date(),
        languageUsed: TranscriptionLanguage,
        detectedLanguage: String?,
        modelId: String,
        durationSeconds: Double?,
        text: String,
        segments: [VoiceSegment]
    ) {
        self.id = id
        self.fileName = fileName
        self.createdAt = createdAt
        self.languageUsed = languageUsed
        self.detectedLanguage = detectedLanguage
        self.modelId = modelId
        self.durationSeconds = durationSeconds
        self.text = text
        self.segments = segments
    }
}
