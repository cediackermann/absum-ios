//
//  Attendance.swift
//  absum-ios
//
//  Created by cediackermann on 22.11.2026.
//

import Foundation
import SwiftUI
import FirebaseFirestore

struct EventResponse: Codable, Identifiable {
    @DocumentID var id: String?
    var uid: String
    var teamId: String
    var clubId: String
    var eventStartAt: Date
    var status: ResponseStatus
    var setByStaff: Bool
    var clientTime: Date
    @ServerTimestamp var updatedAt: Date?
    var updatedBy: String
}

enum ResponseStatus: String, Codable, CaseIterable, Identifiable {
    case yes, unsure , no 

    var id: Self { self }

    var title: LocalizedStringResource {
        switch self {
        case .yes: "Zusage"
        case .no: "Absage"
        case .unsure: "Unsicher"
        }
    }

    var systemImage: String {
        switch self {
        case .yes: "checkmark.circle.fill"
        case .no: "xmark.circle.fill"
        case .unsure: "questionmark.circle.fill"
        }
    }
    
    var color: Color {
            switch self {
            case .yes: .green
            case .unsure: .orange
            case .no: .red
            }
        }
}

struct EventReason: Codable, Identifiable {
    @DocumentID var id: String?
    var uid: String
    var teamId: String
    var clubId: String
    var eventStartAt: Date
    var text: String
    @ServerTimestamp var updatedAt: Date?
    var updatedBy: String
}

struct AttendanceRecord: Codable, Identifiable {
    @DocumentID var id: String?
    var uid: String
    var teamId: String
    var clubId: String
    var eventStartAt: Date
    var status: AttendanceStatus
    var recordedBy: String
    @ServerTimestamp var recordedAt: Date?
}

enum AttendanceStatus: String, Codable, CaseIterable, Identifiable {
    case present, excused, unexcused

    var id: Self { self }

    var title: LocalizedStringResource {
        switch self {
        case .present: "Anwesend"
        case .excused: "Entschuldigt"
        case .unexcused: "Unentschuldigt"
        }
    }
    
    static func suggested(from response: ResponseStatus?) -> AttendanceStatus {
        switch response {
        case .yes: .present
        case .no: .excused
        case .unsure, nil: .unexcused
        }
    }
    
    var systemImage: String {
        switch self {
        case .present: "checkmark.circle.fill"
        case .excused: "minus.circle.fill"
        case .unexcused: "xmark.circle.fill"
        }
    }
}

extension EventResponse {
    static func make(for event: Event, uid: String, status: ResponseStatus,
                     writtenBy writer: String, clientTime: Date = .now) -> EventResponse {
        EventResponse(
            id: nil,
            uid: uid,
            teamId: event.teamId,
            clubId: event.clubId,
            eventStartAt: event.startAt,
            status: status,
            setByStaff: uid != writer,
            clientTime: clientTime,
            updatedAt: nil,
            updatedBy: writer
        )
    }
}

extension EventReason {
    static func make(for event: Event, uid: String, text: String, writtenBy writer: String) -> EventReason {
        EventReason(
            id: nil,
            uid: uid,
            teamId: event.teamId,
            clubId: event.clubId,
            eventStartAt: event.startAt,
            text: text,
            updatedAt: nil,
            updatedBy: writer
        )
    }
}

extension AttendanceRecord {
    static func make(for event: Event, uid: String, status: AttendanceStatus, recordedBy writer: String) -> AttendanceRecord {
        AttendanceRecord(
            id: nil,
            uid: uid,
            teamId: event.teamId,
            clubId: event.clubId,
            eventStartAt: event.startAt,
            status: status,
            recordedBy: writer,
            recordedAt: nil
        )
    }
}

