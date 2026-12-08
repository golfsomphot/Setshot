import AVFoundation
import Speech

/// Push-to-talk speech recognition that never leaves the phone: if the language has no
/// on-device model, listening is refused instead of sending audio to a server.
final class SpeechListener {
    private let engine = AVAudioEngine()
    private var request: SFSpeechAudioBufferRecognitionRequest?
    private var task: SFSpeechRecognitionTask?
    private var timeout: DispatchWorkItem?
    private var completion: ((String?, String?) -> Void)?
    private var transcript = ""

    static func support(localeIdentifier: String) -> [String: Any] {
        let recognizer = SFSpeechRecognizer(locale: Locale(identifier: localeIdentifier))
        let authorization: String
        switch SFSpeechRecognizer.authorizationStatus() {
        case .authorized: authorization = "authorized"
        case .denied: authorization = "denied"
        case .restricted: authorization = "restricted"
        case .notDetermined: authorization = "notDetermined"
        @unknown default: authorization = "unknown"
        }
        return [
            "locale": localeIdentifier,
            "available": recognizer?.isAvailable ?? false,
            "onDevice": recognizer?.supportsOnDeviceRecognition ?? false,
            "authorization": authorization,
        ]
    }

    /// `partial` gets the text heard so far; `completion` gets the final text or an error code.
    func start(localeIdentifier: String, partial: @escaping (String) -> Void,
               completion: @escaping (String?, String?) -> Void) {
        guard self.completion == nil else { return completion(nil, "SPEECH_BUSY") }
        self.completion = completion
        transcript = ""
        SFSpeechRecognizer.requestAuthorization { status in
            DispatchQueue.main.async {
                guard status == .authorized else { return self.finish(nil, "SPEECH_PERMISSION_DENIED") }
                AVCaptureDevice.requestAccess(for: .audio) { granted in
                    DispatchQueue.main.async {
                        guard granted else { return self.finish(nil, "SPEECH_PERMISSION_DENIED") }
                        self.listen(localeIdentifier: localeIdentifier, partial: partial)
                    }
                }
            }
        }
    }

    private func listen(localeIdentifier: String, partial: @escaping (String) -> Void) {
        guard let recognizer = SFSpeechRecognizer(locale: Locale(identifier: localeIdentifier)), recognizer.isAvailable else {
            return finish(nil, "SPEECH_UNAVAILABLE")
        }
        guard recognizer.supportsOnDeviceRecognition else { return finish(nil, "SPEECH_ON_DEVICE_UNSUPPORTED") }
        let request = SFSpeechAudioBufferRecognitionRequest()
        request.requiresOnDeviceRecognition = true
        request.shouldReportPartialResults = true
        self.request = request
        do {
            let audioSession = AVAudioSession.sharedInstance()
            try audioSession.setCategory(.record, mode: .measurement, options: .duckOthers)
            try audioSession.setActive(true, options: .notifyOthersOnDeactivation)
            let input = engine.inputNode
            input.installTap(onBus: 0, bufferSize: 1024, format: input.outputFormat(forBus: 0)) { buffer, _ in
                request.append(buffer)
            }
            engine.prepare()
            try engine.start()
        } catch {
            return finish(nil, "SPEECH_FAILED")
        }
        task = recognizer.recognitionTask(with: request) { [weak self] result, error in
            DispatchQueue.main.async {
                guard let self = self else { return }
                if let result {
                    self.transcript = result.bestTranscription.formattedString
                    partial(self.transcript)
                    if result.isFinal { return self.finish(self.transcript, nil) }
                }
                if error != nil { self.finish(self.transcript.isEmpty ? nil : self.transcript, self.transcript.isEmpty ? "SPEECH_FAILED" : nil) }
            }
        }
        let limit = DispatchWorkItem { [weak self] in self?.stop() }
        timeout = limit
        DispatchQueue.main.asyncAfter(deadline: .now() + 7, execute: limit)
    }

    /// Stops listening; the recognizer then reports the final text.
    func stop() {
        guard completion != nil else { return }
        if engine.isRunning {
            engine.stop()
            engine.inputNode.removeTap(onBus: 0)
        }
        request?.endAudio()
        // If the recognizer never reports a final result, answer with what was heard.
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { [weak self] in
            guard let self = self, self.completion != nil else { return }
            self.finish(self.transcript.isEmpty ? nil : self.transcript, self.transcript.isEmpty ? "SPEECH_FAILED" : nil)
        }
    }

    private func finish(_ text: String?, _ error: String?) {
        guard let completion else { return }
        self.completion = nil
        timeout?.cancel()
        timeout = nil
        if engine.isRunning {
            engine.stop()
            engine.inputNode.removeTap(onBus: 0)
        }
        task?.cancel()
        task = nil
        request = nil
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
        completion(text, error)
    }
}
