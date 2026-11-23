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
    @Environment(AuthService.self) private var auth
    
    @State private var responseService = EventResponsesService()
    @State private var roster = RosterService()
    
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
                
            let attending = members(answered: .yes)
            if !attending.isEmpty {
                Section("Zugesagt") {
                    ForEach(attending) { member in
                        Text(member.displayName)
                    }
                }
            }
            
            let maybeAttending = members(answered: .unsure)
            if !maybeAttending.isEmpty {
                Section("Unsicher") {
                    ForEach(maybeAttending) { member in
                        Text(member.displayName)
                    }
                }
            }
            
            let notAttending = members(answered: .no)
            if !notAttending.isEmpty {
                Section("Abgemeldet") {
                    ForEach(notAttending) { member in
                        Text(member.displayName)
                    }
                }
            }
            
            let open = noAnswer
            if !open.isEmpty {
                Section("Keine Antwort") {
                    ForEach(open) { member in
                        Text(member.displayName)
                    }
                }
            }
        }
        .task {
            guard let eventId = event.id else { return }
            responseService.start(eventId: eventId)
            roster.start(teamId: event.teamId, clubId: event.clubId)
        }
        .onDisappear {
            responseService.stop()
            roster.stop()
        }
        .navigationBarTitleDisplayMode(.inline)
    }
    
    //MARK: - Lists
    
    private var activeMembers: [Membership] {
        roster.memberships
            .filter { $0.status == .active}
    }
    
    private func members(answered status: ResponseStatus) -> [Membership] {
        activeMembers
            .filter { responseService.responses[$0.uid]?.status == status }
            .sorted { $0.displayName < $1.displayName }
    }

    private var noAnswer: [Membership] {
        activeMembers
            .filter { responseService.responses[$0.uid] == nil }
            .sorted { $0.displayName < $1.displayName }
    }
}

#Preview {
    EventDetailView(eventId: "preview")
}
