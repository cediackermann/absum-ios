//
//  EventDetailView.swift
//  absum-ios
//
//  Created by cediackermann on 22.11.2026.
//

import Foundation
import SwiftUI

struct EventDetailView: View {
    @Environment(EventService.self) private var eventService
    
    let eventId: String
    
    var body: some View {
        if let event = eventService.event(id: eventId) {
            EventDetailContent(event: event)
                .navigationTitle(event.title)
        } else {
            ContentUnavailableView("Termin nicht gefunden", systemImage: "calendar.badge.exclamationmark")
        }
    }
}

private struct EventDetailContent: View {
    @State private var responseService = EventResponsesService()
    
    let event: Event
    
    var body: some View {
        List {
            if event.status == .cancelled {
                Section {
                    Label("Dieser Termin wurde abgesagt.", systemImage: "exclamationmark.triangle.fill")
                        .foregroundStyle(.red)
                }
            }

            Section {
                Label {
                    Text(event.startAt, format: .dateTime.weekday(.wide).day().month(.wide))

                } icon: {
                    Image(systemName: "calendar")
                }
                Label {
                    Text((event.startAt..<event.endAt).formatted(.interval.hour().minute()))
                } icon: {
                    Image(systemName: "clock")
                }

                if let meetAt = event.meetAt {
                    Label {
                        Text("Treffpunkt \(meetAt, format: .dateTime.hour().minute())")
                    } icon: {
                        Image(systemName: "figure.walk")
                    }
                }

                if let location = event.location {
                    Label {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(location.name)
                            if let address = location.address {
                                Text(address)
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    } icon: {
                        Image(systemName: "mappin.and.ellipse")
                    }
                }
            }

            if let notes = event.notes {
                Section("Notizen") {
                    Text(notes)
                }
            }
        }
        .task {
            guard let eventId = event.id else { return }
            responseService.start(eventId: eventId)
        }
        .onDisappear {
            responseService.stop()
        }
        .navigationBarTitleDisplayMode(.inline)
    }
}

#Preview {
    EventDetailView(eventId: "preview")
}
