//
//  EventDetailView.swift
//  absum-ios
//
//  Created by cediackermann on 22.11.2026.
//

import Foundation
import SwiftUI

struct EventDetailView: View {
    let eventId: String
    
    var body: some View {
        Text(eventId)
    }
}

#Preview {
    EventDetailView(eventId: "preview")
}
