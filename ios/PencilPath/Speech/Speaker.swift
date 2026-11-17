import AVFoundation
import SwiftUI

/// "Read to me": reads text aloud at a slower, kid-friendly pace. Works offline with built-in voices.
final class Speaker: NSObject, ObservableObject, AVSpeechSynthesizerDelegate {
    static let shared = Speaker()

    @Published private(set) var isSpeaking = false
    private let synth = AVSpeechSynthesizer()

    override init() {
        super.init()
        synth.delegate = self
    }

    func speak(_ text: String) {
        synth.stopSpeaking(at: .immediate)
        // Spoken audio plays even with the ring/silent switch on, and lowers other audio while talking.
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .spokenAudio, options: [.duckOthers])
        try? AVAudioSession.sharedInstance().setActive(true)
        let utterance = AVSpeechUtterance(string: Speaker.speakable(text))
        utterance.rate = AVSpeechUtteranceDefaultSpeechRate * 0.8
        utterance.voice = AVSpeechSynthesisVoice(language: "en-US")
        synth.speak(utterance)
    }

    func stop() { synth.stopSpeaking(at: .immediate) }

    /// Blanks are read as "blank" instead of being skipped.
    static func speakable(_ text: String) -> String {
        text.replacingOccurrences(of: "_{2,}", with: "blank", options: .regularExpression)
    }

    func speechSynthesizer(_ s: AVSpeechSynthesizer, didStart u: AVSpeechUtterance) { setSpeaking(true) }
    func speechSynthesizer(_ s: AVSpeechSynthesizer, didFinish u: AVSpeechUtterance) { setSpeaking(false) }
    func speechSynthesizer(_ s: AVSpeechSynthesizer, didCancel u: AVSpeechUtterance) { setSpeaking(false) }

    private func setSpeaking(_ value: Bool) {
        DispatchQueue.main.async {
            self.isSpeaking = value
            if !value { try? AVAudioSession.sharedInstance().setActive(false, options: [.notifyOthersOnDeactivation]) }
        }
    }
}

/// The small "Read to me" pill used throughout the app.
struct ReadToMeButton: View {
    let text: String
    var label = "Read to me"
    @ObservedObject private var speaker = Speaker.shared

    var body: some View {
        Button {
            speaker.speak(text)
        } label: {
            Label(label, systemImage: "speaker.wave.2.fill")
                .font(Theme.font(.callout, weight: .bold))
        }
        .buttonStyle(PillButtonStyle())
        .accessibilityHint("Reads the words out loud")
    }
}
