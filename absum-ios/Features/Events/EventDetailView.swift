//
//  EventDetailView.swift
//  absum-ios
//
//  Created by cediackermann on 22.11.2026.
//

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
    @Environment(ClubService.self) private var clubService

    @State private var responseService = EventResponsesService()
    @State private var roster = RosterService()

    @State private var isSaving = false
    @State private var errorMessage: String?
    @State private var showExport = false

    let event: Event

    var body: some View {
        List {
            if event.status == .cancelled {
                Section {
                    Label("Dieser Termin wurde abgesagt.", systemImage: "exclamationmark.triangle.fill")
                        .foregroundStyle(.red)
                }
            }

            // MARK: Details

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

            // MARK: Your answer

            if event.status == .scheduled {
                Section {
                    ResponsePicker(selection: myResponse) { status in
                        Task { await answer(status) }
                    }
                    .disabled(!canAnswer)
                } header: {
                    Text("Deine Antwort")
                } footer: {
                    answerFooter
                }
            }

            // MARK: Team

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
        .toolbar {
            if canExport {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("NDS-Export", systemImage: "square.and.arrow.up") {
                        showExport = true
                    }
                }
            }
        }
        .sheet(isPresented: $showExport) {
            NDSExportView(event: event, members: activeMembers, responses: responseService.responses)
        }
    }

    // MARK: - Export

    private var canExport: Bool {
        guard let team = clubService.teams[event.teamId],
              NDSExport.activityType(for: event.type) != nil
        else { return false }
        return clubService.canManageCreateEvents(for: team)
    }

    // MARK: - Your answer

    private var myResponse: ResponseStatus? {
        guard let uid = auth.uid else { return nil }
        return responseService.responses[uid]?.status
    }

    private var canAnswer: Bool {
        guard event.status == .scheduled else { return false }
        guard let lockAt = event.lockAt else { return true }
        return lockAt > .now
    }

    @ViewBuilder
    private var answerFooter: some View {
        if let errorMessage {
            Text(errorMessage)
                .foregroundStyle(.red)
        } else if !canAnswer {
            Text("Antworten sind gesperrt.")
        } else if let lockAt = event.lockAt {
            Text("Änderbar bis \(lockAt, format: .dateTime.weekday().day().month().hour().minute())")
        }
    }

    private func answer(_ status: ResponseStatus) async {
        guard let uid = auth.uid, status != myResponse else { return }

        isSaving = true
        errorMessage = nil
        defer { isSaving = false }

        do {
            try await responseService.setResponse(status, for: event, uid: uid)
        } catch {
            errorMessage = String(localized: "Antwort konnte nicht gespeichert werden.")
        }
    }

    // MARK: - Lists

    private var activeMembers: [Membership] {
        roster.memberships
            .filter { $0.status == .active }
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
    NavigationStack {
        EventDetailView(eventId: "preview")
    }
    .environment(EventService())
}
