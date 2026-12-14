import SwiftUI
import UIKit

struct TranscriptionDetailView: View {
    let item: TranscriptionItem
    @State private var showTimestamps = false
    @State private var copiedFeedback = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                metadataCard

                HStack {
                    Button {
                        UIPasteboard.general.string = item.text
                        copiedFeedback = true
                        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                            copiedFeedback = false
                        }
                    } label: {
                        Label(copiedFeedback ? "کپی شد!" : "کپی متن", systemImage: copiedFeedback ? "checkmark" : "doc.on.doc")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)

                    ShareLink(item: item.text) {
                        Label("اشتراک‌گذاری", systemImage: "square.and.arrow.up")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                }

                if !item.segments.isEmpty {
                    Toggle("نمایش زمان‌بندی جملات", isOn: $showTimestamps)
                        .font(.subheadline)
                }

                if showTimestamps && !item.segments.isEmpty {
                    VStack(alignment: .leading, spacing: 10) {
                        ForEach(item.segments) { segment in
                            VStack(alignment: .leading, spacing: 4) {
                                Text(segment.formattedRange)
                                    .font(.caption.monospacedDigit())
                                    .foregroundStyle(.secondary)
                                Text(segment.text)
                                    .textSelection(.enabled)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                            }
                            .padding(12)
                            .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 12))
                        }
                    }
                } else {
                    Text(item.text)
                        .font(.body)
                        .lineSpacing(6)
                        .textSelection(.enabled)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(16)
                        .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 14))
                }
            }
            .padding()
        }
        .navigationTitle(item.fileName)
        .navigationBarTitleDisplayMode(.inline)
    }

    private var metadataCard: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Label(item.languageUsed.displayName, systemImage: "globe")
                if let detected = item.detectedLanguage {
                    Text("(\(detected))")
                        .foregroundStyle(.secondary)
                }
                Spacer()
                if let duration = item.durationSeconds {
                    Label(formatDuration(duration), systemImage: "clock")
                        .monospacedDigit()
                }
            }
            .font(.caption)

            Text(item.createdAt.formatted(date: .abbreviated, time: .shortened))
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .padding(12)
        .background(Color(.tertiarySystemBackground), in: RoundedRectangle(cornerRadius: 12))
    }

    private func formatDuration(_ seconds: Double) -> String {
        let total = max(0, Int(seconds.rounded()))
        return String(format: "%02d:%02d", total / 60, total % 60)
    }
}
