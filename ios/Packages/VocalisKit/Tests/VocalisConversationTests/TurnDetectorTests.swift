import Foundation
import Testing
import VocalisContracts
import VocalisConversation

private let step = 0.1

/// Feeds 100 ms frames described as (speech, seconds) runs.
private struct Script {
  var detector: TurnDetector
  var frames = 0
  var events: [TurnEvent] = []

  init(_ profile: EndpointingProfile = .standard) {
    detector = TurnDetector(profile: profile)
  }

  var time: Double { Double(frames) * step }

  mutating func run(speech: Bool, _ seconds: Double, level: Double? = nil) {
    for _ in 0..<Int((seconds / step).rounded()) {
      let activity = VoiceActivity(isSpeech: speech, level: level ?? (speech ? 0.2 : 0))
      events += detector.ingest(activity, at: time, duration: step)
      frames += 1
    }
  }

  var ends: [TurnEndReason] {
    events.compactMap { if case .hardEndpoint(let reason, _) = $0 { reason } else { nil } }
  }
}

@Suite("Turn detector")
struct TurnDetectorTests {
  @Test func softThenHardEndpoint() {
    var script = Script()
    script.run(speech: false, 0.5)
    script.run(speech: true, 1)
    script.run(speech: false, 0.4)
    #expect(!script.events.contains(.softEndpoint))
    script.run(speech: false, 0.1)
    #expect(script.events.last == .softEndpoint)
    script.run(speech: false, 0.7)
    #expect(script.ends == [.silence])
    #expect(!script.detector.isTurnOpen)
  }

  @Test func speechStartCarriesThePreRoll() {
    var script = Script()
    script.run(speech: false, 1)
    script.run(speech: true, 0.3)
    guard case .speechStarted(let at) = script.events.first else {
      Issue.record("no start")
      return
    }
    #expect(abs(at - 0.7) < 0.001)
  }

  @Test func pauseBetweenTheEndpointsContinuesTheTurn() {
    var script = Script()
    script.run(speech: true, 0.5)
    script.run(speech: false, 0.8)
    script.run(speech: true, 0.5)
    #expect(script.events.contains(.speechResumed))
    #expect(script.ends.isEmpty)
  }

  @Test func shortNoisesAreNotTurns() {
    var script = Script()
    for _ in 0..<5 {
      script.run(speech: true, 0.1)
      script.run(speech: false, 1.5)
    }
    #expect(script.events.isEmpty)
  }

  @Test func patientAndManualWait() {
    var patient = Script(.patient)
    patient.run(speech: true, 1)
    patient.run(speech: false, 2.4)
    #expect(patient.ends.isEmpty)
    patient.run(speech: false, 0.1)
    #expect(patient.ends == [.silence])

    var manual = Script(.manual)
    manual.run(speech: true, 1)
    manual.run(speech: false, 8)
    #expect(manual.ends.isEmpty)
    manual.events += manual.detector.closeNow(at: manual.time)
    #expect(manual.ends == [.userDone])
  }

  @Test func keepGoingHoldsOneTurnOnly() {
    var script = Script()
    script.run(speech: true, 0.5)
    script.detector.keepGoing()
    script.run(speech: false, 3)
    #expect(script.ends.isEmpty)
    script.events += script.detector.closeNow(at: script.time)
    script.run(speech: true, 0.5)
    script.run(speech: false, 1.2)
    #expect(script.ends == [.userDone, .silence])
  }

  @Test func doneClosesEvenAVeryShortWord() {
    var script = Script()
    script.run(speech: true, 0.2)
    let events = script.detector.closeNow(at: script.time)
    #expect(events.count == 2)
    #expect(script.detector.closeNow(at: script.time).isEmpty)
  }

  @Test func longTurnIsCutAtTheQuietestPointOfTheLastSecond() {
    var script = Script(EndpointingProfile(maximumTurn: 3))
    script.run(speech: true, 2.4)
    script.run(speech: true, 0.1, level: 0.05)
    script.run(speech: true, 0.5)
    guard case .hardEndpoint(.maximumDuration, let cut) = script.events.last else {
      Issue.record("not cut")
      return
    }
    #expect(abs(cut - 2.5) < 0.001)
  }

  @Test func profileIsLimited() {
    #expect(EndpointingProfile(hardSilence: 0.1).hardSilence == 0.5)
    #expect(EndpointingProfile(hardSilence: 20).hardSilence == 6)
    #expect(EndpointingProfile(softSilence: 2, hardSilence: 0.7).softSilence == 0.7)
  }

  @Test func energyVADSeparatesToneFromQuietAndAdaptsToNoise() {
    var vad = EnergyVAD()
    func frame(_ amplitude: Float) -> AudioFrame {
      AudioFrame(
        samples: (0..<512).map { amplitude * ($0 % 2 == 0 ? 1 : -1) }, time: 0)
    }
    #expect(!vad.process(frame(0)).isSpeech)
    #expect(vad.process(frame(0.2)).isSpeech)
    #expect(!vad.process(frame(0.001)).isSpeech)
    for _ in 0..<200 { _ = vad.process(frame(0.009)) }
    #expect(!vad.process(frame(0.015)).isSpeech)
    #expect(vad.process(frame(0.1)).isSpeech)
    #expect(!vad.process(AudioFrame(samples: [], time: 0)).isSpeech)
  }
}
