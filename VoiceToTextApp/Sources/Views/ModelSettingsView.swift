import SwiftUI

struct ModelSettingsView: View {
    @Environment(\.dismiss) private var dismiss
    let service: WhisperTranscriptionService

    var body: some View {
        NavigationStack {
            List {
                Section {
                    ForEach(WhisperModelOption.allCases) { option in
                        Button {
                            Task {
                                await service.prepareModel(option)
                            }
                        } label: {
                            HStack(alignment: .top, spacing: 12) {
                                Image(systemName: service.selectedModel == option ? "checkmark.circle.fill" : "circle")
                                    .foregroundStyle(service.selectedModel == option ? .blue : .secondary)
                                    .font(.title3)
                                    .padding(.top, 2)

                                VStack(alignment: .leading, spacing: 4) {
                                    HStack {
                                        Text(option.title)
                                            .font(.headline)
                                            .foregroundStyle(.primary)
                                        Spacer()
                                        Text(option.approximateSize)
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                            .padding(.horizontal, 8)
                                            .padding(.vertical, 2)
                                            .background(Color.secondary.opacity(0.12), in: Capsule())
                                    }

                                    Text(option.descriptionText)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                        .multilineTextAlignment(.leading)
                                }
                            }
                            .padding(.vertical, 4)
                        }
                        .disabled(service.modelState.isBusy || service.isTranscribing)
                    }
                } header: {
                    Text("انتخاب مدل لوکال Whisper")
                } footer: {
                    Text("مدل‌ها فقط یک‌بار دانلود می‌شوند و بعد از آن کاملاً آفلاین روی گوشی اجرا می‌شوند. برای زبان فارسی مدل Small یا Large v3 Turbo پیشنهاد می‌شود.")
                }

                Section("وضعیت فعلی") {
                    ModelStatusRow(state: service.modelState)
                }
            }
            .navigationTitle("تنظیمات مدل")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("بستن") {
                        dismiss()
                    }
                }
            }
        }
        .environment(\.layoutDirection, .rightToLeft)
    }
}

struct ModelStatusRow: View {
    let state: ModelLoadState

    var body: some View {
        switch state {
        case .unloaded:
            Label("مدل هنوز بارگذاری نشده است", systemImage: "arrow.down.circle")
                .foregroundStyle(.secondary)
        case .downloading(let progress):
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text("در حال دانلود مدل...")
                    Spacer()
                    Text("\(Int(progress * 100))%")
                        .monospacedDigit()
                }
                .font(.subheadline)
                ProgressView(value: progress)
            }
        case .loading:
            HStack(spacing: 10) {
                ProgressView()
                Text("در حال آماده‌سازی مدل روی CoreML...")
                    .font(.subheadline)
            }
        case .ready(let modelName):
            Label("آماده: \(modelName)", systemImage: "checkmark.seal.fill")
                .foregroundStyle(.green)
        case .failed(let message):
            Label("خطا: \(message)", systemImage: "exclamationmark.triangle.fill")
                .foregroundStyle(.red)
        }
    }
}
