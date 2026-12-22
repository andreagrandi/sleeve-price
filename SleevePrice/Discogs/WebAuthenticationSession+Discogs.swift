import AuthenticationServices
import SleevePriceKit
import SwiftUI

extension WebAuthenticationSession {
    /// Opens discogs.com in the system sign-in sheet. The app never sees the password.
    /// Returns nil when the user closes the sheet.
    @MainActor
    func openSignInPage(_ page: URL) async throws -> URL? {
        do {
            return try await authenticate(using: page, callbackURLScheme: DiscogsSignIn.callbackScheme)
        } catch let error as ASWebAuthenticationSessionError where error.code == .canceledLogin {
            return nil
        }
    }
}
