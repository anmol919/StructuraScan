import Foundation
import Supabase

class AuthService {
    
    static let shared = AuthService()
    private let client = SupabaseManager.shared.client
    
    // Guest Mode Support
    private(set) var isGuestUser: Bool = false
    
    private init() {}
    
    func enterGuestMode() {
        isGuestUser = true
        // Clear any existing Supabase session to be safe
        Task {
            try? await client.auth.signOut()
        }
        print("DEBUG: [AuthService] Entered Guest Mode")
    }
    
    func deleteUserPermanently() async throws {
        try await client.database.rpc("delete_user_permanently").execute()
    }
    
    func clearGuestMode() {
        isGuestUser = false
        print("DEBUG: [AuthService] Exited Guest Mode")
    }
    
    // MARK: - Sign Up
    func signUp(email: String, password: String, completion: @escaping (Result<Auth.User, Error>) -> Void) {
        Task {
            do {
                let response = try await client.auth.signUp(
                    email: email,
                    password: password,
                    redirectTo: URL(string: "structurascan://login-callback")
                )
                
                completion(.success(response.user))
            } catch {
                completion(.failure(error))
            }
        }
    }
    
    // MARK: - Resend Signup OTP
    func resendSignupOTP(email: String, completion: @escaping (Error?) -> Void) {
        Task {
            do {
                try await client.auth.resend(email: email, type: .signup)
                completion(nil)
            } catch {
                completion(error)
            }
        }
    }
    
    // MARK: - Sign In
    func signIn(email: String, password: String, completion: @escaping (Result<Auth.User, Error>) -> Void) {
        Task {
            do {
                let response = try await client.auth.signIn(email: email, password: password)
                
                // Assuming `users` table matches the `id` from `auth.users`
                // Here we would typically fetch the custom User model from the `users` table
                completion(.success(response.user))
            } catch {
                completion(.failure(error))
            }
        }
    }
    
    // MARK: - Sign Out
    func signOut(completion: @escaping (Error?) -> Void) {
        Task {
            do {
                try await client.auth.signOut()
                completion(nil)
            } catch {
                completion(error)
            }
        }
    }
    
    // MARK: - Current Session User
    func getCurrentUser() async throws -> Auth.User {
        return try await client.auth.session.user
    }

    // Ensure user session restored 
    func restoreSession() async throws -> Session {
        return try await client.auth.session
    }

    // MARK: - Password Reset
    func resetPassword(email: String, completion: @escaping (Error?) -> Void) {
        Task {
            do {
                try await client.auth.resetPasswordForEmail(
                    email,
                    redirectTo: URL(string: "structurascan://reset-password-callback")
                )
                completion(nil)
            } catch {
                completion(error)
            }
        }
    }
    
    // MARK: - Verify OTP
    func verifyOTP(email: String, token: String, type: EmailOTPType, completion: @escaping (Error?) -> Void) {
        Task {
            do {
                try await client.auth.verifyOTP(
                    email: email,
                    token: token,
                    type: type
                )
                completion(nil)
            } catch {
                completion(error)
            }
        }
    }
    
    // MARK: - Update Password
    func updatePassword(newPassword: String, completion: @escaping (Error?) -> Void) {
        Task {
            do {
                _ = try await client.auth.update(user: UserAttributes(password: newPassword))
                completion(nil)
            } catch {
                completion(error)
            }
        }
    }
    
    // MARK: - Verify Password (for security checks)
    func verifyPassword(password: String) async throws {
        guard let email = try await getCurrentUser().email else {
            throw NSError(domain: "AuthService", code: 401, userInfo: [NSLocalizedDescriptionKey: "User email not found"])
        }
        _ = try await client.auth.signIn(email: email, password: password)
    }
    
    // MARK: - Send OTP via Magic Link (for re-registration after deletion)
    func sendReRegistrationOTP(email: String, completion: @escaping (Error?) -> Void) {
        Task {
            do {
                try await client.auth.signInWithOTP(
                    email: email,
                    redirectTo: URL(string: "structurascan://login-callback"),
                    shouldCreateUser: false
                )
                completion(nil)
            } catch {
                completion(error)
            }
        }
    }
    
    func deleteUserAccount(completion: @escaping (Error?) -> Void) {
        Task {
            do {
                let user = try await getCurrentUser()
                
                // 1. Cascading delete of all user data (Projects, Inspections, Reports)
                try await DataService.shared.deleteAllUserData(userId: user.id)
                
                // 2. Delete user profile from public.users table (RLS should allow owner deletion)
                // This ensures all associated data is cleaned up via DB foreign keys if configured
                try await client.database
                    .from("users")
                    .delete()
                    .eq("id", value: user.id)
                    .execute()
                
                // 3. PERMANENTLY DELETE AUTH USER (Requires setup in Supabase SQL editor)
                // This RPC function removes the user from auth.users, freeing up the email.
                try await client.database
                    .rpc("delete_user_permanently")
                    .execute()

                // 4. Sign Out immediately after record deletion
                try await client.auth.signOut()
                
                completion(nil)
            } catch {
                completion(error)
            }
        }
    }
}
