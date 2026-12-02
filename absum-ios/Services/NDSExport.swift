import Foundation

enum NDSExport {
    struct Participant {
        let personId: String
        let isLeader: Bool
    }

    static let header = "PERSONENNUMMER;FUNKTION;DATUM;AKTIVITAETSTYP;ZEIT;DAUER;ORT"

    private static let lineEnding = "\r\n"

    static func activityType(for type: EventType) -> String? {
        switch type {
        case .training: "Training"
        case .game, .tournament: "Wettkampf"
        case .other: nil
        }
    }

    static func csv(for event: Event, participants: [Participant], timeZone: TimeZone = .current) -> String? {
        guard let activity = activityType(for: event.type) else { return nil }

        let isTraining = event.type == .training
        let date = formatter("dd.MM.yyyy", timeZone: timeZone).string(from: event.startAt)
        let time = isTraining ? formatter("HH:mm", timeZone: timeZone).string(from: event.startAt) : ""
        let duration = String(max(0, Int(event.endAt.timeIntervalSince(event.startAt) / 60)))
        let place = isTraining ? sanitize(event.location?.name ?? "") : ""

        let rows = participants.map { participant in
            [
                participant.personId,
                participant.isLeader ? "Leiter/in" : "Teilnehmer/in",
                date,
                activity,
                time,
                duration,
                place
            ].joined(separator: ";")
        }

        return ([header] + rows).map { $0 + lineEnding }.joined()
    }

    static func fileName(for event: Event) -> String {
        let date = formatter("yyyy-MM-dd", timeZone: .current).string(from: event.startAt)
        let activity = activityType(for: event.type) ?? "Aktivitaet"
        return "NDS_\(date)_\(activity).csv"
    }

    static func writeFile(_ csv: String, named name: String) throws -> URL {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(name)
        try Data(csv.utf8).write(to: url, options: .atomic)
        return url
    }

    // MARK: - Private

    private static func formatter(_ format: String, timeZone: TimeZone) -> DateFormatter {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "de_CH")
        formatter.timeZone = timeZone
        formatter.dateFormat = format
        return formatter
    }

    private static func sanitize(_ value: String) -> String {
        value
            .replacingOccurrences(of: ";", with: ",")
            .replacingOccurrences(of: "\r\n", with: " ")
            .replacingOccurrences(of: "\n", with: " ")
            .replacingOccurrences(of: "\r", with: " ")
    }
}
