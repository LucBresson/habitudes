import Foundation
import UserNotifications

enum ReminderScheduler {
    static func requestPermission() async -> Bool {
        let center = UNUserNotificationCenter.current()
        let settings = await center.notificationSettings()
        switch settings.authorizationStatus {
        case .authorized, .provisional, .ephemeral:
            return true
        case .denied:
            return false
        case .notDetermined:
            do {
                return try await center.requestAuthorization(options: [.alert, .sound])
            } catch {
                return false
            }
        @unknown default:
            return false
        }
    }

    static func status() async -> UNAuthorizationStatus {
        await UNUserNotificationCenter.current().notificationSettings().authorizationStatus
    }

    static func reschedule(_ habits: [Habit]) async {
        let center = UNUserNotificationCenter.current()
        center.removeAllPendingNotificationRequests()
        let settings = await center.notificationSettings()
        guard settings.authorizationStatus == .authorized || settings.authorizationStatus == .provisional else {
            return
        }
        for habit in habits where habit.reminderEnabled {
            for request in requests(for: habit) {
                try? await center.add(request)
            }
        }
    }

    private static func requests(for habit: Habit) -> [UNNotificationRequest] {
        let content = UNMutableNotificationContent()
        content.title = habit.name
        content.body = "C’est le moment."
        content.sound = .default

        if habit.cadence == .daily {
            var components = DateComponents()
            components.hour = habit.reminderHour
            components.minute = habit.reminderMinute
            let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: true)
            return [
                UNNotificationRequest(
                    identifier: "rappel.\(habit.uuid.uuidString)",
                    content: content,
                    trigger: trigger
                )
            ]
        }

        return (0..<7).compactMap { index in
            guard Weekdays.contains(habit.reminderWeekdayMask, index: index) else { return nil }
            var components = DateComponents()
            components.weekday = Weekdays.calendarWeekday(mondayIndex: index)
            components.hour = habit.reminderHour
            components.minute = habit.reminderMinute
            let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: true)
            return UNNotificationRequest(
                identifier: "rappel.\(habit.uuid.uuidString).\(index)",
                content: content,
                trigger: trigger
            )
        }
    }
}
