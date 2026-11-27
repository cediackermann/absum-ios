//
//  WidgetSnapshot.swift
//  absum-ios
//
//  Created by cediackermann on 27.11.2026.
//

import AppIntents
import WidgetKit
import Foundation

struct PendingAnswer: Codable, Hashable {
    let eventId: String
    let response: String
    let tappedAt: Date
}

struct WidgetEvent: Codable, Identifiable, Hashable {
    let id: String
    let title: String
    let teamName: String
    let systemImage: String
    let startAt: Date
    let endAt: Date
    let lockAt: Date?
    let isCancelled: Bool
    var myResponse: String?

    func canAnswer(at date: Date) -> Bool {
        guard !isCancelled else { return false }
        guard let lockAt else { return true }
        return date < lockAt
    }
}

struct WidgetSnapshot: Codable {
    let events: [WidgetEvent]
    let updatedAt: Date
}

nonisolated enum WidgetStore {
    static let appGroup = "group.dev.cediackermann.absum"

    private static func url(_ name: String) -> URL? {
        FileManager.default
            .containerURL(forSecurityApplicationGroupIdentifier: appGroup)?
            .appending(path: name)
    }

    private static func read<T: Decodable>(_ type: T.Type, from name: String) -> T? {
        guard let url = url(name), let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode(type, from: data)
    }

    private static func write<T: Encodable>(_ value: T, to name: String) {
        guard let url = url(name), let data = try? JSONEncoder().encode(value) else { return }
        try? data.write(to: url, options: .atomic)
    }

    // MARK: Snapshot (written by the app, read by the widget)

    static func save(_ snapshot: WidgetSnapshot) {
        write(snapshot, to: "widget-snapshot.json")
    }

    static func load() -> WidgetSnapshot? {
        read(WidgetSnapshot.self, from: "widget-snapshot.json")
    }

    // MARK: Answers from the widget (written by the widget, sent by the app)

    static func recordAnswer(eventId: String, response: String) {
        if var snapshot = load(),
           let index = snapshot.events.firstIndex(where: { $0.id == eventId }) {
            var events = snapshot.events
            events[index].myResponse = response
            snapshot = WidgetSnapshot(events: events, updatedAt: .now)
            save(snapshot)
        }

        var pending = pendingAnswers().filter { $0.eventId != eventId }
        pending.append(PendingAnswer(eventId: eventId, response: response, tappedAt: .now))
        write(pending, to: "widget-pending.json")
    }

    static func pendingAnswers() -> [PendingAnswer] {
        read([PendingAnswer].self, from: "widget-pending.json") ?? []
    }

    static func removePending(_ sent: [PendingAnswer]) {
        let remaining = pendingAnswers().filter { !sent.contains($0) }
        write(remaining, to: "widget-pending.json")
    }
}

struct RespondIntent: AppIntent {
    static let title: LocalizedStringResource = "Auf Termin antworten"
    static let isDiscoverable = false

    @Parameter(title: "Termin") var eventId: String
    @Parameter(title: "Antwort") var response: String

    init() {}

    init(eventId: String, response: String) {
        self.eventId = eventId
        self.response = response
    }

    @MainActor
    func perform() async throws -> some IntentResult {
        WidgetStore.recordAnswer(eventId: eventId, response: response)
        return .result()
    }
}
