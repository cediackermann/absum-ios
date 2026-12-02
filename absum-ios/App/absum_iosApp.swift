//
//  absum_iosApp.swift
//  absum-ios
//
//  Created by cediackermann on 12.10.2026.
//

import SwiftUI
import FirebaseCore
import FirebaseAuth
import FirebaseFirestore
import UserNotifications

final class AppDelegate: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate {
    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil
    ) -> Bool {
        UNUserNotificationCenter.current().delegate = self
        ReminderScheduler.registerCategories()
        return true
    }

    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        [.banner, .sound, .list]
    }

    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse
    ) async {
        if let answer = ReminderScheduler.answer(from: response) {
            await send(answer)
            return
        }
        guard let eventId = response.notification.request.content.userInfo["eventId"] as? String else { return }
        await MainActor.run { AppRouter.shared.openEvent(eventId) }
    }

    private nonisolated func send(_ answer: ReminderScheduler.Answer) async {
        WidgetStore.recordAnswer(eventId: answer.eventId, response: answer.status.rawValue)
        guard let uid = Auth.auth().currentUser?.uid,
              let pending = WidgetStore.pendingAnswers().first(where: { $0.eventId == answer.eventId })
        else { return }

        do {
            try await EventResponsesService.send(answer, uid: uid, clientTime: pending.tappedAt)
            WidgetStore.removePending([pending])
        } catch {
            if (error as NSError).code == FirestoreErrorCode.permissionDenied.rawValue {
                WidgetStore.removePending([pending])
            }
        }
    }
}

@main
struct absum_iosApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) var delegate
    @State private var viewModel: AuthenticationViewModel
    @State private var auth: AuthService
    @State private var teams: ClubService
    @State private var events: EventService

    init() {
        FirebaseApp.configure()
        _viewModel = State(initialValue: AuthenticationViewModel())
        _auth = State(initialValue: AuthService())
        _teams = State(initialValue: ClubService())
        _events = State(initialValue: EventService())
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(viewModel)
                .environment(auth)
                .environment(teams)
                .environment(events)
        }
    }
}
