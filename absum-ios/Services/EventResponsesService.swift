//
//  EventResponsesService.swift
//  absum-ios
//
//  Created by cediackermann on 22.11.2026.
//

import Foundation
import FirebaseFirestore
import Observation

@MainActor
@Observable
final class EventResponsesService {
    private(set) var responses: [String: EventResponse] = [:]
    private(set) var isLoading: Bool = false
    private(set) var errorMessage: String?
    
    private var eventId: String?
    
    private var eventResponsesListener: ListenerRegistration?
    
    func start(eventId: String) {
        guard self.eventId != eventId else { return }
        
        stop()
        
        self.eventId = eventId
        isLoading = true
        eventResponsesListener = Firestore.firestore()
            .collection("events")
            .document(eventId)
            .collection("responses")
            .addSnapshotListener {
 [weak self] snapshot,
 error in
                if let error {
                    Task { @MainActor in
                        self?.report(error)
                        self?.isLoading = false
                    }
                    return
                }
                let responses = snapshot?.documents.compactMap {
                    try? $0.data(as: EventResponse.self)
                } ?? []
                let responsesByUid = Dictionary(
                    responses.map { ($0.uid, $0) },
                    uniquingKeysWith: { first, _ in first }
                )
                
                Task { @MainActor in
                    guard let self, self.eventId == eventId else { return }
                    self.responses = responsesByUid
                    self.isLoading = false
                }
                
            }
    }
    
    func stop() {
        eventResponsesListener?.remove()
        eventResponsesListener = nil
        responses = [:]
        eventId = nil
    }
    
    func setResponse(_ status: ResponseStatus, for event: Event, uid: String) async throws {
        guard let eventId = event.id else { return }

        let response = EventResponse.make(for: event, uid: uid, status: status, writtenBy: uid)

        try await Firestore.firestore()
            .collection("events").document(eventId)
            .collection("responses").document(uid)
            .setData(Firestore.Encoder().encode(response))
    }
    
    nonisolated static func send(_ answer: ReminderScheduler.Answer, uid: String, clientTime: Date) async throws {
        let response = EventResponse(
            id: nil,
            uid: uid,
            teamId: answer.teamId,
            clubId: answer.clubId,
            eventStartAt: answer.startAt,
            status: answer.status,
            setByStaff: false,
            clientTime: clientTime,
            updatedAt: nil,
            updatedBy: uid
        )

        try await Firestore.firestore()
            .collection("events").document(answer.eventId)
            .collection("responses").document(uid)
            .setData(Firestore.Encoder().encode(response))
    }

    //MARK: - Private
    private func report(_ error: Error) {
#if DEBUG
        print("EventResponsesService:", error)
#endif
        errorMessage = String(localized: "Antworten konnten nicht geladen werden.")
    }
}
