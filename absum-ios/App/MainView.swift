//
//  MainView.swift
//  absum-ios
//
//  Created by cediackermann on 17.10.2026.
//

import SwiftUI
import WidgetKit

struct MainView: View {
    @Environment(AuthenticationViewModel.self) private var viewModel
    @Environment(ClubService.self) private var clubService
    @Environment(EventService.self) private var eventService
    @Environment(\.scenePhase) private var scenePhase

    @Bindable private var router = AppRouter.shared


    var body: some View {
        TabView(selection: $router.selectedTab) {
              Tab("Termine", systemImage: "calendar", value: .events) {
                  NavigationStack(path: $router.eventsPath) {
                      EventsView()
                  }
              }
              Tab("Profil", systemImage: "person", value: .profile) {
                  NavigationStack {
                      ProfileView()
                  }
              }
          }
        .task(id: Set(clubService.teams.keys)) {
            eventService.sync(teamIds: Set(clubService.teams.keys))
        }
        .onChange(of: widgetEvents, initial: true) { _, events in
            WidgetStore.save(WidgetSnapshot(events: events, updatedAt: .now))
            print("Widget snapshot:", WidgetStore.load()?.events.map(\.title) ?? [])
            WidgetCenter.shared.reloadAllTimelines()
        }
        .task(id: eventService.events.map(\.id)) {
            await eventService.sendPendingWidgetAnswers()
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                Task { await eventService.sendPendingWidgetAnswers() }
            }
        }
        .task {
            await ReminderScheduler.requestPermission()
        }
        .task(id: reminderItems) {
            await ReminderScheduler.reschedule(reminderItems)
        }
    }
    
    private var widgetEvents: [WidgetEvent] {
        eventService.events
            .filter { $0.endAt > .now }
            .prefix(5)
            .compactMap { event in
                guard let id = event.id else { return nil }
                return WidgetEvent(
                    id: id,
                    title: event.title,
                    teamName: clubService.teams[event.teamId]?.name ?? "",
                    systemImage: event.type.systemImage,
                    startAt: event.startAt,
                    endAt: event.endAt,
                    lockAt: event.lockAt,
                    isCancelled: event.status == .cancelled,
                    myResponse: eventService.myResponses[id]?.rawValue
                )
            }
    }
    
    private var reminderItems: [ReminderScheduler.Item] {
        eventService.events.compactMap { event in
            guard let id = event.id,
                  event.status == .scheduled,
                  let fireAt = event.reminderAt, fireAt > .now,
                  eventService.myResponses[id] == nil
            else { return nil }

            return ReminderScheduler.Item(
                eventId: id,
                teamId: event.teamId,
                clubId: event.clubId,
                title: event.title,
                teamName: clubService.teams[event.teamId]?.name ?? "",
                startAt: event.startAt,
                fireAt: fireAt
            )
        }
    }
}
