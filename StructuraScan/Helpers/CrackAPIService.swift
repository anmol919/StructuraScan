//
//  CrackAPIService.swift
//  StructuraScan
//
//  API client for Hugging Face crack detection endpoint.
//  Stateless — each call is independent.
//

import UIKit

// MARK: - Detection Result Model
struct CrackDetectionResult {
    let bbox: [CGFloat]       // [x1, y1, x2, y2] in original image coords
    let confidence: CGFloat
    let maskBase64: String?   // optional segmentation mask (base64 PNG/JPEG)
}

// MARK: - Letterbox Metadata
struct LetterboxMetadata {
    let scale: CGFloat        // Scale factor used for fitting into 640x640
    let paddingX: CGFloat     // Padding added on left/right
    let paddingY: CGFloat     // Padding added on top/bottom
    let originalSize: CGSize  // Original image size before letterboxing
}

// MARK: - API Service
final class CrackAPIService {

    static let shared = CrackAPIService()

    private let apiURL = URL(string: "https://vasu2402-crack-detection.hf.space/api/predict")!
    private let session: URLSession

    private init() {
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 60 // HF spaces can take ~45s to wake up from a cold start
        config.timeoutIntervalForResource = 60
        session = URLSession(configuration: config)
    }

    // MARK: - Image Preprocessing (Letterbox)

    /// Prepares image for YOLOv8 input: scales to 640x640 maintaining aspect ratio,
    /// then pads with gray pixels to preserve crack geometry.
    /// Returns: (letterboxedImage, metadata for inverse transform)
    private func prepareImageForYOLO(_ image: UIImage) -> (UIImage, LetterboxMetadata) {
        let targetSize: CGFloat = 640
        let widthRatio = targetSize / image.size.width
        let heightRatio = targetSize / image.size.height
        let scale = min(widthRatio, heightRatio) // Maintain aspect ratio

        let scaledSize = CGSize(
            width: image.size.width * scale,
            height: image.size.height * scale
        )

        // Calculate padding
        let paddingX = (targetSize - scaledSize.width) / 2
        let paddingY = (targetSize - scaledSize.height) / 2

        // Create a gray canvas (160, 160, 160 = neutral gray)
        let canvasSize = CGSize(width: targetSize, height: targetSize)
        let canvasRect = CGRect(origin: .zero, size: canvasSize)

        UIGraphicsBeginImageContextWithOptions(canvasSize, true, 1.0)
        defer { UIGraphicsEndImageContext() }

        // Fill canvas with gray
        UIColor(red: 0.627, green: 0.627, blue: 0.627, alpha: 1.0).setFill()
        UIRectFill(canvasRect)

        // Scale and draw image centered
        let scaledRect = CGRect(
            x: paddingX,
            y: paddingY,
            width: scaledSize.width,
            height: scaledSize.height
        )
        image.draw(in: scaledRect)

        guard let letterboxedCGImage = UIGraphicsGetImageFromCurrentImageContext() else {
            // Fallback: return original if processing fails
            let fallbackMetadata = LetterboxMetadata(
                scale: 1.0,
                paddingX: 0,
                paddingY: 0,
                originalSize: image.size
            )
            return (image, fallbackMetadata)
        }

        let metadata = LetterboxMetadata(
            scale: scale,
            paddingX: paddingX,
            paddingY: paddingY,
            originalSize: image.size
        )

        return (letterboxedCGImage, metadata)
    }

    // MARK: - Public API

    /// Sends a UIImage to the HF crack detection API after letterbox preprocessing.
    /// Returns parsed detections or an error.
    /// The completion includes the letterbox metadata needed to reverse the transform.
    func detect(
        image: UIImage,
        completion: @escaping (Result<([CrackDetectionResult], LetterboxMetadata), Error>) -> Void
    ) {
        // App Store Privacy safety check (Guidelines 5.1.1(i) & 5.1.2(i))
        // The UI should prevent getting here without consent, this is a safety backstop.
        guard AIPrivacyConsentManager.shared.hasConsent(for: .crackDetection) else {
            completion(.failure(CrackAPIError.missingConsent))
            return
        }

        // 1. Apply letterbox preprocessing
        let (letterboxedImage, metadata) = prepareImageForYOLO(image)

        guard let imageData = letterboxedImage.jpegData(compressionQuality: 0.7) else {
            completion(.failure(CrackAPIError.imageConversionFailed))
            return
        }

        let base64String = imageData.base64EncodedString()

        let payload: [String: Any] = [
            "data": [base64String]
        ]

        var request = URLRequest(url: apiURL)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        do {
            request.httpBody = try JSONSerialization.data(withJSONObject: payload)
        } catch {
            completion(.failure(error))
            return
        }

        session.dataTask(with: request) { data, response, error in
            if let error = error {
                print(" API Error:", error.localizedDescription)
                completion(.failure(error))
                return
            }

            guard let data = data else {
                completion(.failure(CrackAPIError.noData))
                return
            }

            // Check HTTP status
            if let httpResponse = response as? HTTPURLResponse,
               !(200...299).contains(httpResponse.statusCode) {
                print(" API HTTP \(httpResponse.statusCode)")
                completion(.failure(CrackAPIError.httpError(httpResponse.statusCode)))
                return
            }

            do {
                let json = try JSONSerialization.jsonObject(with: data, options: [])
                print("API Response received")
                let results = CrackAPIService.parseResponse(json)
                completion(.success((results, metadata)))
            } catch {
                print(" JSON Parse Error:", error)
                completion(.failure(error))
            }
        }.resume()
    }

    // MARK: - Response Parsing

    /// Parses the HF /api/predict response into CrackDetectionResult array.
    /// Expected format: { "data": [ { "bbox": [x1,y1,x2,y2], "confidence": Float, "mask": String? }, ... ] }
    private static func parseResponse(_ response: Any) -> [CrackDetectionResult] {
        guard let dict = response as? [String: Any],
              let data = dict["data"] as? [[String: Any]] else {
            // Some HF endpoints wrap results differently — try flat array
            if let dict = response as? [String: Any],
               let dataArray = dict["data"] as? [Any],
               let firstItem = dataArray.first {
                // If first item is a string (JSON-encoded), try to decode
                if let jsonString = firstItem as? String,
                   let jsonData = jsonString.data(using: .utf8),
                   let parsed = try? JSONSerialization.jsonObject(with: jsonData) as? [[String: Any]] {
                    return parsed.compactMap { parseDetection($0) }
                }
                // If first item is already an array of detections
                if let items = firstItem as? [[String: Any]] {
                    return items.compactMap { parseDetection($0) }
                }
            }
            print("️ Unexpected API response format: \(response)")
            return []
        }

        return data.compactMap { parseDetection($0) }
    }

    private static func parseDetection(_ item: [String: Any]) -> CrackDetectionResult? {
        // bbox can be [Int], [Double], or [CGFloat]
        let bbox: [CGFloat]
        if let bboxArray = item["bbox"] as? [CGFloat] {
            bbox = bboxArray
        } else if let bboxArray = item["bbox"] as? [Double] {
            bbox = bboxArray.map { CGFloat($0) }
        } else if let bboxArray = item["bbox"] as? [NSNumber] {
            bbox = bboxArray.map { CGFloat($0.doubleValue) }
        } else {
            return nil
        }

        guard bbox.count >= 4 else { return nil }

        let confidence: CGFloat
        if let conf = item["confidence"] as? CGFloat {
            confidence = conf
        } else if let conf = item["confidence"] as? Double {
            confidence = CGFloat(conf)
        } else if let conf = item["confidence"] as? NSNumber {
            confidence = CGFloat(conf.doubleValue)
        } else {
            confidence = 0
        }

        let maskBase64 = item["mask"] as? String

        return CrackDetectionResult(
            bbox: bbox,
            confidence: confidence,
            maskBase64: maskBase64
        )
    }
}

// MARK: - Error Types
enum CrackAPIError: LocalizedError {
    case imageConversionFailed
    case missingConsent
    case noData
    case httpError(Int)

    var errorDescription: String? {
        switch self {
        case .imageConversionFailed:
            return "Failed to convert image to JPEG"
        case .missingConsent:
            return "User consent required for AI analysis"
        case .noData:
            return "No data received from API"
        case .httpError(let code):
            return "API returned HTTP \(code)"
        }
    }
}
