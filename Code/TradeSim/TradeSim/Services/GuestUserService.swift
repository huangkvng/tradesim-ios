import Foundation

/// Manages guest user identity via a UUID persisted in UserDefaults.
/// Fulfils ONB-04: users can play immediately without registration.
/// No network call, no auth framework, no account creation required.
struct GuestUserService {

    /// Returns the existing guest UUID from UserDefaults, or generates and stores a new one.
    /// Subsequent calls always return the same UUID for the lifetime of the app install.
    @discardableResult
    static func getOrCreateGuestID() -> String {
        if let existing = UserDefaults.standard.string(forKey: AppConstants.guestIDUserDefaultsKey) {
            return existing
        }
        let newID = UUID().uuidString
        UserDefaults.standard.set(newID, forKey: AppConstants.guestIDUserDefaultsKey)
        return newID
    }

    /// Returns the stored guest UUID, or nil if none has been created yet.
    static func currentGuestID() -> String? {
        return UserDefaults.standard.string(forKey: AppConstants.guestIDUserDefaultsKey)
    }

    /// Removes the stored guest UUID from UserDefaults.
    /// Used for testing only — do not call in production flows.
    static func clearGuestID() {
        UserDefaults.standard.removeObject(forKey: AppConstants.guestIDUserDefaultsKey)
    }
}
