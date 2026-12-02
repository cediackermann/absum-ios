//
//  ReminderScheduler.swift
//  absum-ios
//
//  Created by cediackermann on 27.11.2026.
//

import Foundation
import UserNotifications

enum ReminderScheduler {
    private static let prefix = "reminder-"
    private static let categoryIdentifier = "event-reminder"
    private static let actionPrefix = "respond-"

    struct Item: Hashable {
        let eventId: String
        let teamId: String
        let clubId: String
        let title: String
        let teamName: String
        let startAt: Date
        let fireAt: Date
    }

    struct Answer {
        let eventId: String
        let teamId: String
        let clubId: String
        let startAt: Date
        let status: ResponseStatus
    }

    static func registerCategories() {
        let actions = [ResponseStatus.yes, .unsure, .no].map { status in
            UNNotificationAction(
                identifier: actionPrefix + status.rawValue,
                title: String(localized: status.title),
                options: status == .no ? [.destructive] : [],
                icon: UNNotificationActionIcon(systemImageName: status.systemImage)
            )
        }
        let category = UNNotificationCategory(
            identifier: categoryIdentifier,
            actions: actions,
            intentIdentifiers: []
        )
        UNUserNotificationCenter.current().setNotificationCategories([category])
    }

    static func answer(from response: UNNotificationResponse) -> Answer? {
        guard response.actionIdentifier.hasPrefix(actionPrefix),
              let status = ResponseStatus(rawValue: String(response.actionIdentifier.dropFirst(actionPrefix.count)))
        else { return nil }

        let userInfo = response.notification.request.content.userInfo
        guard let eventId = userInfo["eventId"] as? String,
              let teamId = userInfo["teamId"] as? String,
              let clubId = userInfo["clubId"] as? String,
              let startAt = userInfo["startAt"] as? TimeInterval
        else { return nil }

        return Answer(
            eventId: eventId,
            teamId: teamId,
            clubId: clubId,
            startAt: Date(timeIntervalSince1970: startAt),
            status: status
        )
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
            content.categoryIdentifier = categoryIdentifier
            content.userInfo = [
                "eventId": item.eventId,
                "teamId": item.teamId,
                "clubId": item.clubId,
                "startAt": item.startAt.timeIntervalSince1970
            ]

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
