import Foundation

#if canImport(Supabase)
import Supabase

/// A singleton manager to handle the Supabase client initialization.
class SupabaseManager {
    static let shared = SupabaseManager()

    private let supabaseURL = URL(string: "https://afwatnyybemgcmlxjuoj.supabase.co")!
    private let supabaseKey = "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImFmd2F0bnl5YmVtZ2NtbHhqdW9qIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NzI3MDU0NTUsImV4cCI6MjA4ODI4MTQ1NX0.XQsv6_79Ppn3bmDZcDpfs_P1icDCBlbGl9VjA4XFTvI"

    let client: SupabaseClient

    private init() {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        
        self.client = SupabaseClient(
            supabaseURL: supabaseURL, 
            supabaseKey: supabaseKey,
            options: .init(
                db: .init(
                    encoder: encoder,
                    decoder: decoder
                )
            )
        )
    }
}
#else

/// Fallback stub so the project compiles when the Supabase package isn't installed.
/// Add the Supabase Swift package to your project to enable real functionality:
/// https://github.com/supabase-community/supabase-swift
class SupabaseManager {
    static let shared = SupabaseManager()

    // Expose a placeholder to avoid compile errors where `client` is referenced.
    // Accessing it will clearly indicate the missing dependency.
    var client: Any {
        fatalError("Supabase package is not installed. Add the 'supabase-swift' package to use SupabaseManager.")
    }

    private init() { }
}

#endif

