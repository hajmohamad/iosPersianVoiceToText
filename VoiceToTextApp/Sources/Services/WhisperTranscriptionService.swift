import AVFoundation
import CoreMedia
import Foundation
import Observation
import WhisperKit

/// Represents the current lifecycle state of the on-device WhisperKit model.
enum ModelLoadState: Equatable {
    case unloaded
    case downloading(progress: Double)
    case loading
    case ready(modelName: String)
    case failed(message: String)

    var isReady: Bool {
        if case .ready = self { return true }
        return false
    }

    var isBusy: Bool {
        switch self {
        case .downloading, .loading:
            return true
        default:
            return false
        }
    }
}

/// Manages downloading, loading, and running WhisperKit CoreML models locally on iOS.
@MainActor
@Observable
final class WhisperTranscriptionService {
    private static let modelRepo = "argmaxinc/whisperkit-coreml"
    private static let selectedModelDefaultsKey = "selectedWhisperModel"

    var selectedModel: WhisperModelOption {
        didSet {
            UserDefaults.standard.set(selectedModel.rawValue, forKey: Self.selectedModelDefaultsKey)
        }
    }

    var modelState: ModelLoadState = .unloaded
    var isTranscribing: Bool = false

    private var pipe: WhisperKit?
    private var loadedModelId: String?

    init() {
        if let saved = UserDefaults.standard.string(forKey: Self.selectedModelDefaultsKey),
           let option = WhisperModelOption(rawValue: saved) {
            self.selectedModel = option
        } else {
            self.selectedModel = .small
        }
    }

    /// Downloads (if needed) and initializes the selected WhisperKit model.
    func prepareModel(_ option: WhisperModelOption? = nil) async {
        let target = option ?? selectedModel
        if let option {
            selectedModel = option
        }

        if loadedModelId == target.rawValue, pipe != nil, modelState.isReady {
            return
        }

        pipe = nil
        loadedModelId = nil
        modelState = .downloading(progress: 0)

        do {
            let modelFolder = try await WhisperKit.download(
                variant: target.rawValue,
                from: Self.modelRepo,
                progressCallback: { [weak self] progress in
                    let fraction = progress.fractionCompleted
                    Task { @MainActor [weak self] in
                        guard let self else { return }
                        if case .downloading = self.modelState {
                            self.modelState = .downloading(progress: fraction)
                        }
                    }
                }
            )

            modelState = .loading

            let config = WhisperKitConfig(
                model: target.rawValue,
                modelFolder: modelFolder.path
            )
            config.verbose = false
            config.prewarm = true
            config.load = true
            config.download = false
            let initializedPipe = try await WhisperKit(config)
            self.pipe = initializedPipe
            self.loadedModelId = target.rawValue
            self.modelState = .ready(modelName: target.title)
        } catch {
            self.modelState = .failed(message: error.localizedDescription)
        }
    }

    /// Copies a user-selected audio URL into a temporary sandbox file, loads the model if needed, and transcribes it locally.
    func transcribeFile(at sourceURL: URL, language: TranscriptionLanguage) async throws -> TranscriptionItem {
        isTranscribing = true
        defer { isTranscribing = false }

        if pipe == nil || loadedModelId != selectedModel.rawValue {
            await prepareModel(selectedModel)
        }

        guard let pipe else {
            if case .failed(let message) = modelState {
                throw TranscriptionError.modelUnavailable(message)
            }
            throw TranscriptionError.modelUnavailable("مدل هنوز آماده نشده است.")
        }

        let localURL = try copyToTemporaryLocation(sourceURL)
        defer { try? FileManager.default.removeItem(at: localURL) }

        let duration = await extractDurationSeconds(for: localURL)

        var decodeOptions = DecodingOptions(
            task: .transcribe,
            language: language.whisperCode,
            temperature: 0.0
        )
        decodeOptions.skipSpecialTokens = true
        decodeOptions.wordTimestamps = false
        decodeOptions.chunkingStrategy = .vad

        let results = try await pipe.transcribe(
            audioPath: localURL.path,
            decodeOptions: decodeOptions
        )

        let combinedText = results
            .map { $0.text.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
            .joined(separator: " ")

        let segments: [VoiceSegment] = results.flatMap { result in
            result.segments.map { seg in
                VoiceSegment(
                    start: seg.start,
                    end: seg.end,
                    text: seg.text.trimmingCharacters(in: .whitespacesAndNewlines)
                )
            }
        }

        let detectedLanguage = results.first?.language

        return TranscriptionItem(
            fileName: sourceURL.lastPathComponent,
            languageUsed: language,
            detectedLanguage: detectedLanguage,
            modelId: selectedModel.rawValue,
            durationSeconds: duration,
            text: combinedText.isEmpty ? "(متنی تشخیص داده نشد)" : combinedText,
            segments: segments
        )
    }

    /// Copies a security-scoped or external URL into the app's temporary directory so WhisperKit can read it safely.
    func copyToTemporaryLocation(_ sourceURL: URL) throws -> URL {
        let didAccess = sourceURL.startAccessingSecurityScopedResource()
        defer {
            if didAccess {
                sourceURL.stopAccessingSecurityScopedResource()
            }
        }

        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("VoiceImports", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)

        let ext = sourceURL.pathExtension.isEmpty ? "m4a" : sourceURL.pathExtension
        let destination = tempDir.appendingPathComponent("\(UUID().uuidString).\(ext)")

        if FileManager.default.fileExists(atPath: destination.path) {
            try FileManager.default.removeItem(at: destination)
        }
        try FileManager.default.copyItem(at: sourceURL, to: destination)
        return destination
    }

    private func extractDurationSeconds(for url: URL) async -> Double? {
        let asset = AVURLAsset(url: url)
        do {
            let duration = try await asset.load(.duration)
            let seconds = CMTimeGetSeconds(duration)
            return seconds.isFinite && seconds > 0 ? seconds : nil
        } catch {
            return nil
        }
    }
}

enum TranscriptionError: LocalizedError {
    case modelUnavailable(String)

    var errorDescription: String? {
        switch self {
        case .modelUnavailable(let reason):
            return "خطا در آماده‌سازی مدل: \(reason)"
        }
    }
}
