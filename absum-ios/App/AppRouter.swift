//
//  AppRouter.swift
//  absum-ios
//
//  Created by cediackermann on 27.11.2026.
//

import Observation

@MainActor
@Observable
final class AppRouter {
    static let shared = AppRouter()

    enum AppTab: Hashable { case events, profile }

    var selectedTab: AppTab = .events
    var eventsPath: [EventRoute] = []

    func openEvent(_ eventId: String) {
        selectedTab = .events
        eventsPath = [EventRoute(eventId: eventId)]
    }
}
