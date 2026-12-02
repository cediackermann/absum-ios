//
//  AbsumWidget.swift
//  AbsumWidget
//
//  Created by cediackermann on 27.11.2026.
//

import WidgetKit
import SwiftUI
import AppIntents

// MARK: - Timeline

struct EventsEntry: TimelineEntry {
    let date: Date
    let events: [WidgetEvent]
}

struct Provider: TimelineProvider {
    func placeholder(in context: Context) -> EventsEntry {
        EventsEntry(date: .now, events: WidgetEvent.samples)
    }

    func getSnapshot(in context: Context, completion: @escaping (EventsEntry) -> Void) {
        let events = WidgetStore.load()?.events ?? []
        completion(EventsEntry(date: .now, events: context.isPreview && events.isEmpty ? WidgetEvent.samples : events))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<EventsEntry>) -> Void) {
        let events = WidgetStore.load()?.events ?? []
        let now = Date.now

        let dates = [now] + events.map(\.endAt).filter { $0 > now }
        let entries = dates.map { date in
            EventsEntry(date: date, events: events.filter { $0.endAt > date })
        }

        completion(Timeline(entries: entries, policy: .atEnd))
    }
}

// MARK: - Views

struct AbsumWidgetEntryView: View {
    @Environment(\.widgetFamily) private var family
    let entry: EventsEntry

    var body: some View {
        switch family {
        case .accessoryInline:
            InlineView(event: entry.events.first, now: entry.date)
        case .accessoryCircular:
            CircularView(event: entry.events.first, now: entry.date)
        case .accessoryRectangular:
            RectangularView(event: entry.events.first, now: entry.date)
        default:
            if entry.events.isEmpty {
                EmptyWidgetView()
            } else if family == .systemSmall {
                NextEventView(event: entry.events[0], now: entry.date)
            } else {
                EventListView(
                    events: Array(entry.events.prefix(family == .systemLarge ? 5 : 3)),
                    now: entry.date
                )
            }
        }
    }
}

private struct NextEventView: View {
    let event: WidgetEvent
    let now: Date

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 6) {
                Image(systemName: event.systemImage)
                    .foregroundStyle(.tint)
                Text(event.teamName)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }

            Text(event.title)
                .font(.headline)
                .strikethrough(event.isCancelled)
                .lineLimit(2)

            Spacer(minLength: 0)

            if event.isCancelled {
                Text("Abgesagt")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.red)
            } else {
                HStack(spacing: 4) {
                    Text(dayLabel(for: event.startAt, now: now))
                    Text(event.startAt, format: .dateTime.hour().minute())
                        .foregroundStyle(.secondary)
                }
                .font(.caption.weight(.semibold))

                AnswerButtons(event: event, now: now, size: 28)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct EventListView: View {
    let events: [WidgetEvent]
    let now: Date

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Nächste Termine")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)

            ForEach(events) { event in
                HStack(spacing: 10) {
                    VStack(alignment: .leading, spacing: 0) {
                        Text(dayLabel(for: event.startAt, now: now))
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                        Text(event.startAt, format: .dateTime.hour().minute())
                            .font(.subheadline.weight(.semibold))
                    }
                    .frame(width: 52, alignment: .leading)

                    Image(systemName: event.systemImage)
                        .foregroundStyle(.tint)
                        .frame(width: 20)

                    VStack(alignment: .leading, spacing: 0) {
                        Text(event.title)
                            .font(.subheadline)
                            .strikethrough(event.isCancelled)
                            .lineLimit(1)
                        Text(event.isCancelled ? "Abgesagt" : event.teamName)
                            .font(.caption)
                            .foregroundStyle(event.isCancelled ? .red : .secondary)
                            .lineLimit(1)
                    }

                    Spacer(minLength: 0)

                    if !event.isCancelled {
                        AnswerButtons(event: event, now: now, size: 22)
                    }
                }
            }

            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// MARK: - Answering

private enum WidgetAnswer: String, CaseIterable {
    case yes, unsure, no

    var systemImage: String {
        switch self {
        case .yes: "checkmark.circle.fill"
        case .unsure: "questionmark.circle.fill"
        case .no: "xmark.circle.fill"
        }
    }

    var color: Color {
        switch self {
        case .yes: .green
        case .unsure: .orange
        case .no: .red
        }
    }

    var title: LocalizedStringResource {
        switch self {
        case .yes: "Zusage"
        case .unsure: "Unsicher"
        case .no: "Absage"
        }
    }
}

private struct AnswerButtons: View {
    let event: WidgetEvent
    let now: Date
    var size: CGFloat = 26

    var body: some View {
        HStack(spacing: 6) {
            ForEach(WidgetAnswer.allCases, id: \.self) { answer in
                let isSelected = event.myResponse == answer.rawValue

                Button(intent: RespondIntent(eventId: event.id, response: answer.rawValue)) {
                    Image(systemName: answer.systemImage)
                        .resizable()
                        .scaledToFit()
                        .frame(width: size, height: size)
                        .foregroundStyle(isSelected ? answer.color : answer.color.opacity(0.3))
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Text(answer.title))
            }
        }
        .disabled(!event.canAnswer(at: now))
    }
}

private struct EmptyWidgetView: View {
    var body: some View {
        VStack(spacing: 6) {
            Image(systemName: "calendar")
                .font(.title2)
                .foregroundStyle(.secondary)
            Text("Keine Termine")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

private func dayLabel(for date: Date, now: Date) -> String {
    let calendar = Calendar.current
    if calendar.isDate(date, inSameDayAs: now) { return String(localized: "Heute") }
    if let tomorrow = calendar.date(byAdding: .day, value: 1, to: now),
       calendar.isDate(date, inSameDayAs: tomorrow) { return String(localized: "Morgen") }
    return date.formatted(.dateTime.weekday(.abbreviated))
}

// MARK: - Widget

struct AbsumWidget: Widget {
    let kind = "AbsumWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: Provider()) { entry in
            AbsumWidgetEntryView(entry: entry)
                .containerBackground(.fill.tertiary, for: .widget)
        }
        .configurationDisplayName("Nächste Termine")
        .description("Zeigt die nächsten Termine deiner Teams.")
        .supportedFamilies([
            .systemSmall, .systemMedium, .systemLarge,
            .accessoryInline, .accessoryCircular, .accessoryRectangular
        ])
    }
}

// MARK: - Lock Screen

private struct InlineView: View {
    let event: WidgetEvent?
    let now: Date

    var body: some View {
        if let event {
            Label {
                Text("\(event.title) · \(dayLabel(for: event.startAt, now: now)) \(event.startAt, format: .dateTime.hour().minute())")
            } icon: {
                Image(systemName: event.systemImage)
            }
        } else {
            Label("Keine Termine", systemImage: "calendar")
        }
    }
}

private struct CircularView: View {
    let event: WidgetEvent?
    let now: Date

    var body: some View {
        ZStack {
            AccessoryWidgetBackground()

            if let event {
                VStack(spacing: 1) {
                    Image(systemName: event.systemImage)
                        .font(.body)
                    Group {
                        if Calendar.current.isDate(event.startAt, inSameDayAs: now) {
                            Text(event.startAt, format: .dateTime.hour().minute())
                        } else {
                            Text(event.startAt, format: .dateTime.weekday(.abbreviated))
                        }
                    }
                    .font(.system(size: 12, weight: .semibold))
                    .minimumScaleFactor(0.7)
                }
            } else {
                Image(systemName: "calendar")
            }
        }
        .widgetAccentable()
    }
}

private struct RectangularView: View {
    let event: WidgetEvent?
    let now: Date

    var body: some View {
        if let event {
            VStack(alignment: .leading, spacing: 2) {
                Label(event.title, systemImage: event.systemImage)
                    .font(.headline)
                    .lineLimit(1)
                    .widgetAccentable()

                Text("\(dayLabel(for: event.startAt, now: now)) \(event.startAt, format: .dateTime.hour().minute())")
                    .font(.caption)

                if event.isCancelled {
                    Text("Abgesagt")
                        .font(.caption.weight(.semibold))
                } else {
                    AnswerButtons(event: event, now: now, size: 18)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        } else {
            Label("Keine Termine", systemImage: "calendar")
                .font(.headline)
        }
    }
}

// MARK: - Sample data (placeholder and previews)

extension WidgetEvent {
    static var samples: [WidgetEvent] {
        let start = Calendar.current.date(bySettingHour: 18, minute: 0, second: 0, of: .now) ?? .now
        return [
            WidgetEvent(id: "1", title: "Training", teamName: "U20 Männer", systemImage: "figure.run",
                        startAt: start, endAt: start.addingTimeInterval(90 * 60), lockAt: nil, isCancelled: false, myResponse: "yes"),
            WidgetEvent(id: "2", title: "Heimspiel", teamName: "U20 Männer", systemImage: "sportscourt",
                        startAt: start.addingTimeInterval(2 * 86_400), endAt: start.addingTimeInterval(2 * 86_400 + 3 * 3600),
                        lockAt: nil, isCancelled: false, myResponse: nil),
            WidgetEvent(id: "3", title: "Training", teamName: "Herren 2", systemImage: "figure.run",
                        startAt: start.addingTimeInterval(3 * 86_400), endAt: start.addingTimeInterval(3 * 86_400 + 5400),
                        lockAt: nil, isCancelled: true, myResponse: nil)
        ]
    }
}

#Preview(as: .systemSmall) {
    AbsumWidget()
} timeline: {
    EventsEntry(date: .now, events: WidgetEvent.samples)
    EventsEntry(date: .now, events: [])
}

#Preview(as: .systemMedium) {
    AbsumWidget()
} timeline: {
    EventsEntry(date: .now, events: WidgetEvent.samples)
}
