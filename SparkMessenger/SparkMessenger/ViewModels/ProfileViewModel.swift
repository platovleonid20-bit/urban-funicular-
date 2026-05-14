import Foundation

@MainActor
class ProfileViewModel: ObservableObject {
    @Published var isEditingProfile = false

    func updateProfile(displayName: String, bio: String) {
        // Profile updates would sync to the server
    }
}
