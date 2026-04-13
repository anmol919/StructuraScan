//
//  AIPrivacyConsentManager.swift
//  StructuraScan
//
//  Manages the one-time AI data-sharing consent required by
//  App Store guideline 5.1.1(i) & 5.1.2(i).
//

import UIKit

enum AIPrivacyConsentType {
    case crackDetection
    case reportGeneration
}

// MARK: - Consent Manager

final class AIPrivacyConsentManager {

    static let shared = AIPrivacyConsentManager()
    private init() {}

    private func consentKey(for type: AIPrivacyConsentType) -> String {
        let typeString = type == .crackDetection ? "crackDetection" : "reportGeneration"
        if let userId = Datafunctions.shared.currentUser?.id {
            return "ai_privacy_consent_\(typeString)_\(userId)"
        }
        return "ai_privacy_consent_\(typeString)_guest"
    }

    /// Returns true if the user has already granted consent.
    func hasConsent(for type: AIPrivacyConsentType) -> Bool {
        UserDefaults.standard.bool(forKey: consentKey(for: type))
    }

    /// Permanently records that the user has agreed.
    func grantConsent(for type: AIPrivacyConsentType) {
        UserDefaults.standard.set(true, forKey: consentKey(for: type))
    }

    /// Clears stored consent (useful for testing / account reset).
    func revokeConsent(for type: AIPrivacyConsentType) {
        UserDefaults.standard.removeObject(forKey: consentKey(for: type))
    }

    // MARK: - Public Gate

    func presentConsentIfNeeded(for type: AIPrivacyConsentType,
                                from presenter: UIViewController,
                                completion: @escaping (Bool) -> Void) {
        if hasConsent(for: type) {
            completion(true)
            return
        }

        let consentVC = AIPrivacyConsentViewController(type: type)
        consentVC.onDecision = { [weak self] agreed in
            if agreed { self?.grantConsent(for: type) }
            completion(agreed)
        }
        consentVC.modalPresentationStyle = .formSheet
        consentVC.isModalInPresentation = true  // prevent swipe-to-dismiss
        presenter.present(consentVC, animated: true)
    }
}
