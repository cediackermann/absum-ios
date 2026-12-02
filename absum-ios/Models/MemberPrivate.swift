//
//  MemberPrivate.swift
//  absum-ios
//
//  Created by cediackermann on 02.12.2026.
//

import Foundation
import FirebaseFirestore

struct MemberPrivate: Codable, Identifiable {
    @DocumentID var id: String?
    var ndsPersonId: String?
    @ServerTimestamp var updatedAt: Date?
    var updatedBy: String
}
