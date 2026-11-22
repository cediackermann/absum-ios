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
    
    @State private var showDeleteConfirmation = false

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

                Button("Konto löschen", role: .destructive) {
                    showDeleteConfirmation = true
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
        .confirmationDialog("Konto endgültig löschen?",
                            isPresented: $showDeleteConfirmation,
                            titleVisibility: .visible) {
            Button("Konto löschen", role: .destructive) {
            }
            Button("Abbrechen", role: .cancel) { }
        } message: {
            Text("Dein Konto und deine Daten werden gelöscht. Das kann nicht rückgängig gemacht werden.")
        }
    }
}

#Preview {
    NavigationStack {
    }
}
