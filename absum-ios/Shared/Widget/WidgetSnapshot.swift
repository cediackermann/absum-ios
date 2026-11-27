//
//  WidgetSnapshot.swift
//  absum-ios
//
//  Created by cediackermann on 27.11.2026.
//

import Foundation

struct WidgetEvent: Codable, Identifiable, Hashable {
    let id: String
    let title: String
    let teamName: String
    let systemImage: String
    let startAt: Date
    let endAt: Date
    let isCancelled: Bool
    let myResponse: String?
}

struct WidgetSnapshot: Codable {
    let events: [WidgetEvent]
    let updatedAt: Date
}

enum WidgetStore {
    static let appGroup = "group.dev.cediackermann.absum"

    private static var fileURL: URL? {
        FileManager.default
            .containerURL(forSecurityApplicationGroupIdentifier: appGroup)?
            .appending(path: "widget-snapshot.json")
    }

    static func save(_ snapshot: WidgetSnapshot) {
        guard let fileURL, let data = try? JSONEncoder().encode(snapshot) else { return }
        try? data.write(to: fileURL, options: .atomic)
    }

    static func load() -> WidgetSnapshot? {
        guard let fileURL, let data = try? Data(contentsOf: fileURL) else { return nil }
        return try? JSONDecoder().decode(WidgetSnapshot.self, from: data)
    }
}
