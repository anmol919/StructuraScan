import Foundation
import Supabase

class StorageService {
    
    static let shared = StorageService()
    private let client = SupabaseManager.shared.client
    
    private init() {}
    
    /// Uploads an image to Supabase Storage and returns the public URL
    func uploadImage(_ data: Data, fileName: String? = nil, bucket: String = "images") async throws -> String {
        let actualFileName = fileName ?? (UUID().uuidString + ".jpg")
        
        try await client.storage
            .from(bucket)
            .upload(
                actualFileName,
                data: data,
                options: FileOptions(contentType: "image/jpeg")
            )
        
        return try client.storage.from(bucket).getPublicURL(path: actualFileName).absoluteString
    }
    
    /// Legacy wrapper for uploadImage
    func uploadImage(_ data: Data, bucket: String = "images", completion: @escaping (Result<String, Error>) -> Void) {
        Task {
            do {
                let url = try await uploadImage(data, bucket: bucket)
                completion(.success(url))
            } catch {
                completion(.failure(error))
            }
        }
    }
    
    /// Uploads a PDF report to Supabase Storage and returns the public URL.
    /// Includes retry logic to handle transient simulator network errors (-1005).
    func uploadPDF(_ data: Data, fileName: String? = nil, bucket: String = "reports") async throws -> String {
        let actualFileName = fileName ?? ("Report-" + UUID().uuidString + ".pdf")
        
        try await retryOnNetworkError {
            try await self.client.storage
                .from(bucket)
                .upload(
                    actualFileName,
                    data: data,
                    options: FileOptions(contentType: "application/pdf")
                )
        }
        
        return try client.storage.from(bucket).getPublicURL(path: actualFileName).absoluteString
    }
    
    // MARK: - Retry Helper
    
    /// Retries the given async operation up to `maxRetries` times when a transient
    /// network error is encountered (e.g. "The network connection was lost" in Simulator).
    private func retryOnNetworkError<T>(
        maxRetries: Int = 3,
        initialDelay: TimeInterval = 1.0,
        operation: @escaping () async throws -> T
    ) async throws -> T {
        var lastError: Error?
        
        for attempt in 0..<maxRetries {
            do {
                return try await operation()
            } catch {
                let nsError = error as NSError
                let isTransient = nsError.code == NSURLErrorNetworkConnectionLost   // -1005
                                || nsError.code == NSURLErrorTimedOut                // -1001
                                || nsError.code == NSURLErrorCannotConnectToHost     // -1004
                                || (nsError.domain == NSURLErrorDomain && nsError.code == -1005)
                
                if isTransient && attempt < maxRetries - 1 {
                    let delay = initialDelay * pow(2.0, Double(attempt))
                    print("️ Network error (attempt \(attempt + 1)/\(maxRetries)): \(error.localizedDescription). Retrying in \(delay)s…")
                    try await Task.sleep(nanoseconds: UInt64(delay * 1_000_000_000))
                    lastError = error
                } else {
                    throw error
                }
            }
        }
        
        throw lastError ?? NSError(domain: "StorageService", code: -1, userInfo: [NSLocalizedDescriptionKey: "Upload failed after \(maxRetries) retries"])
    }
    
    /// Legacy wrapper for uploadPDF
    func uploadPDF(_ data: Data, bucket: String = "reports", completion: @escaping (Result<String, Error>) -> Void) {
        Task {
            do {
                let url = try await uploadPDF(data, bucket: bucket)
                completion(.success(url))
            } catch {
                completion(.failure(error))
            }
        }
    }
}
