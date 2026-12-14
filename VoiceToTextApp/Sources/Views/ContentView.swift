import SwiftUI
import UniformTypeIdentifiers

struct ContentView: View {
    let service: WhisperTranscriptionService
    let historyStore: TranscriptionHistoryStore
    @Binding var incomingURL: URL?

    @State private var selectedLanguage: TranscriptionLanguage = .auto
    @State private var isFileImporterPresented = false
    @State private var showModelSettings = false
    @State private var activeResult: TranscriptionItem?
    @State private var errorMessage: String?

    private static let supportedAudioTypes: [UTType] = {
        var types: [UTType] = [.audio, .mpeg4Audio, .mp3, .wav]
        if let ogg = UTType(filenameExtension: "ogg") {
            types.append(ogg)
        }
        return types
    }()

    var body: some View {
        NavigationStack {
            List {
                modelSection
                importSection

                if let activeResult {
                    Section("آخرین نتیجه") {
                        NavigationLink {
                            TranscriptionDetailView(item: activeResult)
                        } label: {
                            VStack(alignment: .leading, spacing: 6) {
                                Text(activeResult.fileName)
                                    .font(.subheadline.bold())
                                Text(activeResult.text)
                                    .font(.body)
                                    .lineLimit(4)
                                    .foregroundStyle(.secondary)
                            }
                            .padding(.vertical, 4)
                        }
                    }
                }

                if !historyStore.items.isEmpty {
                    Section {
                        ForEach(historyStore.items) { item in
                            NavigationLink {
                                TranscriptionDetailView(item: item)
                            } label: {
                                VStack(alignment: .leading, spacing: 4) {
                                    HStack {
                                        Text(item.fileName)
                                            .font(.subheadline.weight(.medium))
                                            .lineLimit(1)
                                        Spacer()
                                        Text(item.createdAt, style: .time)
                                            .font(.caption2)
                                            .foregroundStyle(.secondary)
                                    }
                                    Text(item.text)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                        .lineLimit(2)
                                }
                                .padding(.vertical, 2)
                            }
                        }
                        .onDelete(perform: historyStore.delete)
                    } header: {
                        HStack {
                            Text("تاریخچه")
                            Spacer()
                            Button("پاک کردن همه", role: .destructive) {
                                historyStore.clearAll()
                            }
                            .font(.caption)
                        }
                    }
                }
            }
            .navigationTitle("تبدیل ویس به متن")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showModelSettings = true
                    } label: {
                        Image(systemName: "cpu")
                    }
                    .accessibilityLabel("تنظیمات مدل")
                }
            }
            .fileImporter(
                isPresented: $isFileImporterPresented,
                allowedContentTypes: Self.supportedAudioTypes,
                allowsMultipleSelection: false
            ) { result in
                switch result {
                case .success(let urls):
                    if let url = urls.first {
                        startTranscription(for: url)
                    }
                case .failure(let error):
                    errorMessage = error.localizedDescription
                }
            }
            .sheet(isPresented: $showModelSettings) {
                ModelSettingsView(service: service)
            }
            .alert("خطا", isPresented: Binding(
                get: { errorMessage != nil },
                set: { if !$0 { errorMessage = nil } }
            )) {
                Button("باشه", role: .cancel) { errorMessage = nil }
            } message: {
                Text(errorMessage ?? "")
            }
            .onChange(of: incomingURL) { _, newURL in
                guard let url = newURL else { return }
                incomingURL = nil
                startTranscription(for: url)
            }
            .task {
                if case .unloaded = service.modelState {
                    await service.prepareModel()
                }
            }
        }
        .environment(\.layoutDirection, .rightToLeft)
    }

    private var modelSection: some View {
        Section("وضعیت مدل آفلاین") {
            ModelStatusRow(state: service.modelState)

            Button {
                showModelSettings = true
            } label: {
                HStack {
                    Text("مدل انتخاب‌شده")
                    Spacer()
                    Text(service.selectedModel.title)
                        .foregroundStyle(.secondary)
                        .font(.caption)
                }
            }
        }
    }

    private var importSection: some View {
        Section("تبدیل فایل صوتی") {
            Picker("زبان ویس", selection: $selectedLanguage) {
                ForEach(TranscriptionLanguage.allCases) { lang in
                    Text(lang.displayName).tag(lang)
                }
            }

            Button {
                isFileImporterPresented = true
            } label: {
                HStack(spacing: 10) {
                    if service.isTranscribing {
                        ProgressView()
                        Text("در حال تبدیل ویس به متن...")
                    } else {
                        Image(systemName: "waveform.badge.plus")
                        Text("انتخاب فایل صوتی (m4a, mp3, wav, ogg)")
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 6)
            }
            .buttonStyle(.borderedProminent)
            .disabled(service.isTranscribing || service.modelState.isBusy)
        }
    }

    private func startTranscription(for url: URL) {
        Task {
            do {
                let item = try await service.transcribeFile(at: url, language: selectedLanguage)
                historyStore.add(item)
                activeResult = item
            } catch {
                errorMessage = error.localizedDescription
            }
        }
    }
}
