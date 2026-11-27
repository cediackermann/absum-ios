//
//  ReminderScheduler.swift
//  absum-ios
//
//  Created by cediackermann on 27.11.2026.
//

import Foundation
import Foundation
import UserNotifications

enum ReminderScheduler {
    private static let prefix = "reminder-"

    struct Item: Hashable {
        let eventId: String
        let title: String
        let teamName: String
        let startAt: Date
        let fireAt: Date
    }

    static func requestPermission() async {
        _ = try? await UNUserNotificationCenter.current()
            .requestAuthorization(options: [.alert, .sound, .badge])
    }

    static func reschedule(_ items: [Item]) async {
        let center = UNUserNotificationCenter.current()

        let pending = await center.pendingNotificationRequests()
        let ours = pending.map(\.identifier).filter { $0.hasPrefix(prefix) }
        center.removePendingNotificationRequests(withIdentifiers: ours)

        for item in items.prefix(60) {
            let content = UNMutableNotificationContent()
            content.title = item.title
            content.body = String(localized: "\(item.teamName) · \(item.startAt.formatted(.dateTime.weekday(.wide).hour().minute())). Kommst du?")
            content.sound = .default
            content.userInfo = ["eventId": item.eventId]

            let components = Calendar.current.dateComponents(
                [.year, .month, .day, .hour, .minute], from: item.fireAt
            )
            let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)

            let request = UNNotificationRequest(
                identifier: prefix + item.eventId, content: content, trigger: trigger
            )
            try? await center.add(request)
        }
    }

    static func removeAll() async {
        let center = UNUserNotificationCenter.current()
        let pending = await center.pendingNotificationRequests()
        center.removePendingNotificationRequests(
            withIdentifiers: pending.map(\.identifier).filter { $0.hasPrefix(prefix) }
        )
    }
}
