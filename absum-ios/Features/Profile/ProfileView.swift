//
//  ProfileView.swift
//  absum-ios
//
//  Created by cediackermann on 17.10.2026.
//

import SwiftUI

struct ProfileView: View {
    @Environment(AuthService.self) private var auth
    @Environment(ClubService.self) private var clubService

    var body: some View {
        Form {
            Section {
                VStack(spacing: 4) {
                    Text(auth.displayName)
                        .font(.title2.bold())
                }
                .frame(maxWidth: .infinity)
            }
            .listRowBackground(Color.clear)
            
            TeamsSection()
            
            ClubsSection()

            Section {
                Button("Abmelden") {
                    do {
                        try auth.signOut()
                        } catch {
                    }
                }
                .frame(maxWidth: .infinity)
            }
        }
        .navigationTitle("Profil")
        .navigationDestination(for: TeamRoute.self) {
            TeamDetailView(teamId: $0.teamId)
        }
        .navigationDestination(for: EventRoute.self) {
            EventDetailView(eventId: $0.eventId)
        }
    }
}

#Preview {
    NavigationStack {
    }
}
