import Foundation
import Testing
import VocalisContracts

@testable import VocalisTTS

@MainActor
@Suite("VocalisTTS privacy and filesystem audit")
struct TTSAdapterAuditTests {
  private static let sourceDirectory = URL(filePath: #filePath)
    .deletingLastPathComponent()
    .deletingLastPathComponent()
    .deletingLastPathComponent()
    .appending(path: "Sources/VocalisTTS", directoryHint: .isDirectory)

  private func productionSources() throws -> [(name: String, text: String)] {
    let urls = try FileManager.default.contentsOfDirectory(
      at: Self.sourceDirectory,
      includingPropertiesForKeys: nil
    )
    return
      try urls
      .filter { $0.pathExtension == "swift" }
      .sorted { $0.lastPathComponent < $1.lastPathComponent }
      .map { url in
        (
          name: url.lastPathComponent,
          text: try String(contentsOf: url, encoding: .utf8)
        )
      }
  }

  @Test func adapterSourcesEmitNoLogsAndWriteNoAudioOrTemporaryFiles() throws {
    let sources = try productionSources()
    #expect(!sources.isEmpty)
    let forbidden = [
      "print(",
      "debugPrint(",
      "NSLog(",
      "os_log(",
      "Logger(",
      "Log.",
      "writeUtterance(",
      "AVAudioFile",
      "FileManager",
      "Data(contentsOf",
      "String(contentsOf",
      "URLSession",
    ]
    for source in sources {
      for token in forbidden {
        #expect(
          !source.text.contains(token),
          "\(source.name) contains forbidden token \(token)"
        )
      }
    }
  }

  @Test func typedErrorsAndStatesCarryNoUtteranceText() async {
    let secret = "SECRET-UTTERANCE-CONTENT"
    let engine = StubSpeechEngine()
    let service = SystemTTSService(engine: engine)
    let utterance = TTSUtterance(text: secret, language: .english)

    engine.startFailure = .synthesisFailed
    do {
      try await service.speak(utterance)
      Issue.record("expected synthesisFailed")
    } catch {
      #expect(error == .synthesisFailed)
      #expect(error.code == "synthesis-failed")
      #expect(!error.code.contains(secret))
      #expect(!String(describing: error).contains(secret))
    }
    #expect(!String(describing: service.speakingState).contains(secret))
    #expect(service.speakingState == .failed(.synthesisFailed))
  }
}
