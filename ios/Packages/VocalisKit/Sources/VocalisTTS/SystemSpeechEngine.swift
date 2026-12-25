#if canImport(AVFoundation)
  import AVFoundation
  import Foundation
  import VocalisContracts

  /// Thin `AVSpeechSynthesizer` wrapper behind ``SpeechSynthesizing``.
  ///
  /// All AVFoundation and AVAudioSession types stay inside this file and never
  /// cross into ``SystemTTSService`` or the frozen contracts. Playback uses
  /// system voices only and writes no audio files.
  @MainActor
  final class SystemSpeechEngine: NSObject, SpeechSynthesizing, AVSpeechSynthesizerDelegate {
    private let synthesizer = AVSpeechSynthesizer()
    private var activeUtterance: AVSpeechUtterance?
    private var activeEventHandler: (@MainActor @Sendable (SpeechEngineEvent) -> Void)?
    #if os(iOS)
      private var isAudioSessionActive = false
    #endif

    override init() {
      super.init()
      synthesizer.delegate = self
      #if os(iOS)
        observeAudioSession()
      #endif
    }

    func speak(
      _ request: SpeechRequest,
      onEvent: @escaping @MainActor @Sendable (SpeechEngineEvent) -> Void
    ) throws(SpeechEngineError) {
      let voice = try resolveVoice(for: request)
      #if os(iOS)
        try activateAudioSession()
      #endif
      let utterance = AVSpeechUtterance(string: request.text)
      utterance.voice = voice
      utterance.rate = Float(request.rate)
      utterance.pitchMultiplier = Float(request.pitch)
      utterance.volume = 1
      activeUtterance = utterance
      activeEventHandler = onEvent
      synthesizer.speak(utterance)
    }

    func stop() {
      activeUtterance = nil
      activeEventHandler = nil
      _ = synthesizer.stopSpeaking(at: .immediate)
      #if os(iOS)
        deactivateAudioSession()
      #endif
    }

    private func resolveVoice(for request: SpeechRequest) throws(SpeechEngineError)
      -> AVSpeechSynthesisVoice
    {
      if let requested = request.voice {
        guard let voice = AVSpeechSynthesisVoice(identifier: requested.identifier) else {
          throw .voiceUnavailable
        }
        return voice
      }
      guard let voice = AVSpeechSynthesisVoice(language: request.language.rawValue) else {
        throw .voiceUnavailable
      }
      return voice
    }

    nonisolated func speechSynthesizer(
      _ synthesizer: AVSpeechSynthesizer,
      didStart utterance: AVSpeechUtterance
    ) {
      schedule(.started, for: ObjectIdentifier(utterance))
    }

    nonisolated func speechSynthesizer(
      _ synthesizer: AVSpeechSynthesizer,
      didFinish utterance: AVSpeechUtterance
    ) {
      schedule(.finished, for: ObjectIdentifier(utterance))
    }

    nonisolated func speechSynthesizer(
      _ synthesizer: AVSpeechSynthesizer,
      didCancel utterance: AVSpeechUtterance
    ) {
      schedule(.cancelled, for: ObjectIdentifier(utterance))
    }

    private nonisolated func schedule(_ event: SpeechEngineEvent, for utteranceID: ObjectIdentifier)
    {
      Task { @MainActor [weak self] in
        self?.deliver(event, for: utteranceID)
      }
    }

    private func deliver(_ event: SpeechEngineEvent, for utteranceID: ObjectIdentifier) {
      guard let active = activeUtterance,
        ObjectIdentifier(active) == utteranceID,
        let handler = activeEventHandler
      else {
        return
      }
      switch event {
      case .finished, .cancelled:
        activeUtterance = nil
        activeEventHandler = nil
        #if os(iOS)
          deactivateAudioSession()
        #endif
      case .started, .failed:
        break
      }
      handler(event)
    }

    #if os(iOS)
      private func observeAudioSession() {
        let center = NotificationCenter.default
        center.addObserver(
          self, selector: #selector(audioSessionInterrupted),
          name: AVAudioSession.interruptionNotification, object: nil)
        center.addObserver(
          self, selector: #selector(audioRouteChanged),
          name: AVAudioSession.routeChangeNotification, object: nil)
      }

      @objc private nonisolated func audioSessionInterrupted(_ notification: Notification) {
        let type = notification.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt
        guard type == AVAudioSession.InterruptionType.began.rawValue else { return }
        scheduleDisruption()
      }

      /// Headphones or a speaker went away: speech must not move on unnoticed.
      @objc private nonisolated func audioRouteChanged(_ notification: Notification) {
        let reason = notification.userInfo?[AVAudioSessionRouteChangeReasonKey] as? UInt
        guard reason == AVAudioSession.RouteChangeReason.oldDeviceUnavailable.rawValue else {
          return
        }
        scheduleDisruption()
      }

      private nonisolated func scheduleDisruption() {
        Task { @MainActor [weak self] in
          self?.audioWasDisrupted()
        }
      }

      /// Ends any playback and reports it, so it is never taken as spoken.
      private func audioWasDisrupted() {
        guard let handler = activeEventHandler else { return }
        stop()
        handler(.failed(.audioUnavailable))
      }

      private func activateAudioSession() throws(SpeechEngineError) {
        guard !isAudioSessionActive else {
          return
        }
        let session = AVAudioSession.sharedInstance()
        do {
          try session.setCategory(.playback, mode: .spokenAudio, options: [])
          try session.setActive(true)
        } catch {
          throw .audioUnavailable
        }
        isAudioSessionActive = true
      }

      private func deactivateAudioSession() {
        guard isAudioSessionActive else {
          return
        }
        isAudioSessionActive = false
        try? AVAudioSession.sharedInstance().setActive(
          false,
          options: .notifyOthersOnDeactivation
        )
      }
    #endif
  }
#else
  import VocalisContracts

  /// Fallback engine when AVFoundation is unavailable on the host platform.
  @MainActor
  final class UnavailableSpeechEngine: SpeechSynthesizing {
    func speak(
      _ request: SpeechRequest,
      onEvent: @escaping @MainActor @Sendable (SpeechEngineEvent) -> Void
    ) throws(SpeechEngineError) {
      throw .voiceUnavailable
    }

    func stop() {}
  }
#endif
