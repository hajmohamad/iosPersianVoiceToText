import SwiftUI

@main
struct VoiceToTextApp: App {
    @State private var transcriptionService = WhisperTranscriptionService()
    @State private var historyStore = TranscriptionHistoryStore()
    @State private var incomingURL: URL?

    var body: some Scene {
        WindowGroup {
            ContentView(
                service: transcriptionService,
                historyStore: historyStore,
                incomingURL: $incomingURL
            )
            .onOpenURL { url in
                incomingURL = url
            }
        }
    }
}
