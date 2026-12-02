import SwiftUI

struct NDSExportView: View {
    @Environment(AuthService.self) private var auth
    @Environment(\.dismiss) private var dismiss

    @State private var memberPrivateService = MemberPrivateService()

    @State private var fileURL: URL?
    @State private var editingMember: Membership?
    @State private var personIdInput = ""
    @State private var errorMessage: String?

    let event: Event
    let members: [Membership]
    let responses: [String: EventResponse]

    var body: some View {
        NavigationStack {
            List {
                // MARK: Summary

                Section {
                    LabeledContent("Datum") {
                        Text(event.startAt, format: .dateTime.day().month().year())
                    }
                    LabeledContent("Aktivität", value: NDSExport.activityType(for: event.type) ?? "")
                    LabeledContent("Personen im Export", value: included.count, format: .number)
                }

                // MARK: Missing

                if !missing.isEmpty {
                    Section {
                        ForEach(missing) { member in
                            row(for: member)
                        }
                    } header: {
                        Text("Ohne Personennummer")
                    } footer: {
                        Text("Diese Personen fehlen im Export. Tippe auf eine Person, um ihre J+S-Personennummer einzutragen.")
                    }
                }

                // MARK: Included

                if !included.isEmpty {
                    Section("Im Export") {
                        ForEach(included) { member in
                            row(for: member)
                        }
                    }
                }

                // MARK: Error

                if let errorMessage {
                    Section {
                        Text(errorMessage)
                            .foregroundStyle(.red)
                    }
                }
            }
            .navigationTitle("NDS-Export")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(role: .close) {
                        dismiss()
                    }
                }
                if let fileURL, !included.isEmpty {
                    ToolbarItem(placement: .primaryAction) {
                        ShareLink(item: fileURL) {
                            Label("Teilen", systemImage: "square.and.arrow.up")
                        }
                    }
                }
            }
            .alert(
                "J+S-Personennummer",
                isPresented: isEditing,
                presenting: editingMember
            ) { member in
                TextField("Personennummer", text: $personIdInput)
                    .keyboardType(.numberPad)
                Button("Abbrechen", role: .cancel) {}
                Button("Sichern") {
                    let input = personIdInput
                    Task { await save(input, for: member) }
                }
            } message: { member in
                Text(member.displayName)
            }
        }
        .task {
            memberPrivateService.start(teamId: event.teamId)
        }
        .onDisappear {
            memberPrivateService.stop()
        }
        .onChange(of: csv, initial: true) { _, csv in
            writeFile(csv)
        }
    }

    // MARK: - Rows

    private func row(for member: Membership) -> some View {
        Button {
            personIdInput = memberPrivateService.personIds[member.uid] ?? ""
            editingMember = member
        } label: {
            LabeledContent {
                Text(memberPrivateService.personIds[member.uid] ?? String(localized: "fehlt"))
            } label: {
                Text(member.displayName)
                Text(isLeader(member) ? "Leiter/in" : "Teilnehmer/in")
            }
        }
        .tint(.primary)
    }

    private var isEditing: Binding<Bool> {
        Binding(
            get: { editingMember != nil },
            set: { if !$0 { editingMember = nil } }
        )
    }

    // MARK: - Members

    private var exportable: [Membership] {
        members
            .filter { $0.status == .active }
            .filter { member in
                let status = responses[member.uid]?.status
                return member.roleId == .player ? status == .yes : status != .no
            }
            .sorted { $0.displayName < $1.displayName }
    }

    private var included: [Membership] {
        exportable.filter { memberPrivateService.personIds[$0.uid] != nil }
    }

    private var missing: [Membership] {
        exportable.filter { memberPrivateService.personIds[$0.uid] == nil }
    }

    private func isLeader(_ member: Membership) -> Bool {
        member.roleId != .player
    }

    // MARK: - Export

    private var csv: String? {
        let participants = included.compactMap { member -> NDSExport.Participant? in
            guard let personId = memberPrivateService.personIds[member.uid] else { return nil }
            return NDSExport.Participant(personId: personId, isLeader: isLeader(member))
        }
        return NDSExport.csv(for: event, participants: participants)
    }

    private func writeFile(_ csv: String?) {
        guard let csv else {
            fileURL = nil
            return
        }
        fileURL = try? NDSExport.writeFile(csv, named: NDSExport.fileName(for: event))
    }

    // MARK: - Saving

    private func save(_ input: String, for member: Membership) async {
        guard let uid = auth.uid else { return }

        errorMessage = nil

        do {
            try await memberPrivateService.setNdsPersonId(input, for: member.uid, teamId: event.teamId, by: uid)
        } catch MemberPrivateError.invalidPersonId {
            errorMessage = String(localized: "Die Personennummer darf nur Ziffern enthalten.")
        } catch {
            errorMessage = String(localized: "Personennummer konnte nicht gespeichert werden.")
        }
    }
}
