import Foundation
import Testing
@testable import absum_ios

private let zurich = TimeZone(identifier: "Europe/Zurich")!

private func makeEvent(type: EventType, locationName: String? = "Sporthalle Nord") -> Event {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = zurich
    let start = calendar.date(from: DateComponents(year: 2026, month: 3, day: 14, hour: 18, minute: 30))!
    return Event(
        id: "event",
        teamId: "team",
        clubId: "club",
        type: type,
        title: "Termin",
        startAt: start,
        endAt: start.addingTimeInterval(90 * 60),
        meetAt: nil,
        location: locationName.map { EventLocation(name: $0, address: nil) },
        notes: nil,
        status: .scheduled,
        reminderAt: nil,
        lockAt: nil,
        remindedAt: nil,
        seriesId: nil,
        isException: nil,
        createdBy: "uid",
        createdAt: nil,
        updatedAt: nil,
        updatedBy: "uid"
    )
}

private func lines(_ csv: String) -> [String] {
    csv.components(separatedBy: "\r\n")
}

@Test func `Header line matches the J+S format`() throws {
    let csv = try #require(NDSExport.csv(for: makeEvent(type: .training), participants: [], timeZone: zurich))
    #expect(csv == "PERSONENNUMMER;FUNKTION;DATUM;AKTIVITAETSTYP;ZEIT;DAUER;ORT\r\n")
}

@Test func `Training row contains time and place`() throws {
    let participants = [
        NDSExport.Participant(personId: "123456", isLeader: false),
        NDSExport.Participant(personId: "987654", isLeader: true)
    ]
    let csv = try #require(NDSExport.csv(for: makeEvent(type: .training), participants: participants, timeZone: zurich))
    #expect(lines(csv) == [
        NDSExport.header,
        "123456;Teilnehmer/in;14.03.2026;Training;18:30;90;Sporthalle Nord",
        "987654;Leiter/in;14.03.2026;Training;18:30;90;Sporthalle Nord",
        ""
    ])
}

@Test(arguments: [EventType.game, .tournament])
func `Wettkampf row has empty time and place`(type: EventType) throws {
    let participants = [NDSExport.Participant(personId: "123456", isLeader: false)]
    let csv = try #require(NDSExport.csv(for: makeEvent(type: type), participants: participants, timeZone: zurich))
    #expect(lines(csv)[1] == "123456;Teilnehmer/in;14.03.2026;Wettkampf;;90;")
}

@Test func `Other events cannot be exported`() {
    #expect(NDSExport.activityType(for: .other) == nil)
    #expect(NDSExport.csv(for: makeEvent(type: .other), participants: [], timeZone: zurich) == nil)
}

@Test func `Semicolons and line breaks in the place are replaced`() throws {
    let event = makeEvent(type: .training, locationName: "Halle A; Feld 2\nEingang Süd")
    let participants = [NDSExport.Participant(personId: "1", isLeader: false)]
    let csv = try #require(NDSExport.csv(for: event, participants: participants, timeZone: zurich))
    #expect(lines(csv)[1] == "1;Teilnehmer/in;14.03.2026;Training;18:30;90;Halle A, Feld 2 Eingang Süd")
}
