import Foundation
import FirebaseFirestore
import Observation

enum MemberPrivateError: Error {
    case invalidPersonId
}

@MainActor
@Observable
final class MemberPrivateService {
    private(set) var personIds: [String: String] = [:]
    private(set) var isLoading: Bool = false
    private(set) var errorMessage: String?

    private var teamId: String?

    private var memberPrivateListener: ListenerRegistration?

    func start(teamId: String) {
        guard self.teamId != teamId else { return }

        stop()

        self.teamId = teamId
        isLoading = true
        memberPrivateListener = Firestore.firestore()
            .collection("teams")
            .document(teamId)
            .collection("memberPrivate")
            .addSnapshotListener { [weak self] snapshot, error in
                if let error {
                    Task { @MainActor in
                        self?.report(error)
                        self?.isLoading = false
                    }
                    return
                }
                let entries = snapshot?.documents.compactMap { document -> (String, String)? in
                    guard let memberPrivate = try? document.data(as: MemberPrivate.self),
                          let personId = memberPrivate.ndsPersonId,
                          !personId.isEmpty
                    else { return nil }
                    return (document.documentID, personId)
                } ?? []
                let personIds = Dictionary(entries, uniquingKeysWith: { first, _ in first })

                Task { @MainActor in
                    guard let self, self.teamId == teamId else { return }
                    self.personIds = personIds
                    self.isLoading = false
                }
            }
    }

    func stop() {
        memberPrivateListener?.remove()
        memberPrivateListener = nil
        personIds = [:]
        isLoading = false
        errorMessage = nil
        teamId = nil
    }

    func setNdsPersonId(_ input: String, for uid: String, teamId: String, by writer: String) async throws {
        let trimmed = input.trimmingCharacters(in: .whitespacesAndNewlines)

        let personId: String?
        if trimmed.isEmpty {
            personId = nil
        } else {
            guard (1...40).contains(trimmed.count),
                  trimmed.allSatisfy({ $0.isASCII && $0.isNumber })
            else { throw MemberPrivateError.invalidPersonId }
            personId = trimmed
        }

        let memberPrivate = MemberPrivate(
            id: nil,
            ndsPersonId: personId,
            updatedAt: nil,
            updatedBy: writer
        )

        try await Firestore.firestore()
            .collection("teams").document(teamId)
            .collection("memberPrivate").document(uid)
            .setData(Firestore.Encoder().encode(memberPrivate))
    }

    // MARK: - Private

    private func report(_ error: Error) {
        #if DEBUG
        print("MemberPrivateService:", error)
        #endif
        errorMessage = String(localized: "Personennummern konnten nicht geladen werden.")
    }
}
