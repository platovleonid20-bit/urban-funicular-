import Foundation
import Combine

enum CallState {
    case idle, calling, connecting, active, ended
}

@MainActor
class CallViewModel: ObservableObject {
    @Published var callState: CallState = .idle
    @Published var isMuted = false
    @Published var isSpeakerOn = false
    @Published var isCameraOn = true
    @Published var callDuration: TimeInterval = 0

    private var timer: Timer?

    var callStatusText: String {
        switch callState {
        case .idle: return "Ожидание..."
        case .calling: return "Вызов..."
        case .connecting: return "Подключение..."
        case .active: return formatDuration(callDuration)
        case .ended: return "Звонок завершён"
        }
    }

    func startCall() {
        callState = .connecting
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { [weak self] in
            self?.callState = .active
            self?.startTimer()
        }
    }

    func endCall() {
        callState = .ended
        stopTimer()
    }

    func toggleMute() {
        isMuted.toggle()
    }

    func toggleSpeaker() {
        isSpeakerOn.toggle()
    }

    func toggleCamera() {
        isCameraOn.toggle()
    }

    private func startTimer() {
        timer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.callDuration += 1
            }
        }
    }

    private func stopTimer() {
        timer?.invalidate()
        timer = nil
    }

    private func formatDuration(_ duration: TimeInterval) -> String {
        let h = Int(duration) / 3600
        let m = (Int(duration) % 3600) / 60
        let s = Int(duration) % 60
        if h > 0 { return String(format: "%d:%02d:%02d", h, m, s) }
        return String(format: "%02d:%02d", m, s)
    }
}
