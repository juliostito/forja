import Foundation
import Combine
import UserNotifications

/// Controlador de descanso local con notificación de UNUserNotificationCenter (sin push ni HealthKit).
@MainActor
final class RestTimerController: ObservableObject {
    static let standardSeconds = 90
    static let isometricSeconds = 45

    @Published private(set) var remainingSeconds: Int = 0
    @Published private(set) var isRunning: Bool = false

    private var timer: Timer?
    private var endDate: Date?
    private let notificationCenter: UNUserNotificationCenter
    private let notificationIdentifier = "forja.rest.timer.done"

    init(notificationCenter: UNUserNotificationCenter = .current()) {
        self.notificationCenter = notificationCenter
    }

    deinit {
        timer?.invalidate()
    }

    static func duration(isIsometric: Bool) -> Int {
        isIsometric ? isometricSeconds : standardSeconds
    }

    func start(isIsometric: Bool) {
        let seconds = Self.duration(isIsometric: isIsometric)
        stopTimerOnly()
        remainingSeconds = seconds
        isRunning = true
        let targetDate = Date().addingTimeInterval(TimeInterval(seconds))
        endDate = targetDate

        scheduleLocalNotification(seconds: seconds, isIsometric: isIsometric)

        let scheduled = Timer(timeInterval: 1.0, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.tick()
            }
        }
        RunLoop.main.add(scheduled, forMode: .common)
        timer = scheduled
    }

    func stop() {
        stopTimerOnly()
        remainingSeconds = 0
        isRunning = false
        cancelLocalNotification()
    }

    func syncWithClock(now: Date = Date()) {
        guard isRunning, let endDate else { return }
        let diff = Int(ceil(endDate.timeIntervalSince(now)))
        if diff <= 0 {
            stopTimerOnly()
            remainingSeconds = 0
            isRunning = false
        } else {
            remainingSeconds = diff
        }
    }

    private func tick() {
        guard isRunning, let endDate else {
            stop()
            return
        }
        let diff = Int(ceil(endDate.timeIntervalSinceNow))
        if diff <= 0 {
            stopTimerOnly()
            remainingSeconds = 0
            isRunning = false
        } else {
            remainingSeconds = diff
        }
    }

    private func stopTimerOnly() {
        timer?.invalidate()
        timer = nil
        endDate = nil
    }

    private func scheduleLocalNotification(seconds: Int, isIsometric: Bool) {
        cancelLocalNotification()

        let content = UNMutableNotificationContent()
        content.title = "Descanso terminado"
        content.body = isIsometric
            ? "Listo el descanso isométrico de 45 s. Vuelve a la serie."
            : "Listo el descanso de 90 s. Vuelve a la serie."
        content.sound = .default

        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: TimeInterval(max(1, seconds)), repeats: false)
        let request = UNNotificationRequest(identifier: notificationIdentifier, content: content, trigger: trigger)

        notificationCenter.getNotificationSettings { [notificationCenter] settings in
            switch settings.authorizationStatus {
            case .authorized, .provisional, .ephemeral:
                notificationCenter.add(request, withCompletionHandler: nil)
            case .notDetermined:
                notificationCenter.requestAuthorization(options: [.alert, .sound]) { granted, _ in
                    guard granted else { return }
                    notificationCenter.add(request, withCompletionHandler: nil)
                }
            case .denied:
                break
            @unknown default:
                break
            }
        }
    }

    private func cancelLocalNotification() {
        notificationCenter.removePendingNotificationRequests(withIdentifiers: [notificationIdentifier])
        notificationCenter.removeDeliveredNotifications(withIdentifiers: [notificationIdentifier])
    }
}
