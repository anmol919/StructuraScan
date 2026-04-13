//
//  LegalContentViewController.swift
//  StructuraScan
//

import UIKit

enum LegalContentType {
    case privacyPolicy
    case termsOfService

    var title: String {
        switch self {
        case .privacyPolicy: return "Privacy Policy"
        case .termsOfService: return "Terms of Service"
        }
    }

    var content: NSAttributedString {
        switch self {
        case .privacyPolicy:
            return Self.buildContent(sections: [
                ("", "Last updated: March 2026\n\nStructuraScan (\"we\", \"us\", or \"our\") operates the StructuraScan mobile application. This page informs you of our policies regarding the collection, use, and disclosure of personal data when you use our app."),
                ("1. Information We Collect", "We collect information you provide when creating an account, such as your name, email address, and phone number. We also collect inspection data (such as images and measurements) and reports you create within the app."),
                ("2. How We Use Your Data",
                """
                We use your data to provide and improve the app's features, to authenticate your identity, and to generate and store reports securely.

                To generate your inspection report, StructuraScan needs to send your captured images and inspection data to third-party AI services and on-device frameworks.

                This data is used only to provide results (crack detection and report generation) and is not used for advertising or AI model training.
                """
                ),
                ("3. Third-Party Services",
                """
                We use trusted third-party services to support app functionality:

                - Supabase: For secure cloud storage and authentication.

                - Hugging Face: Captured photos are securely sent here for crack detection analysis.

                - Apple Intelligence: Inspection measurements and report details are processed here strictly for report generation.

                We obtain your explicit consent before sending any data to these third-party AI services or processing it on-device. Your data is not sold or shared with anyone else.
                """
                ),
                ("4. Data Security", "Your data is encrypted in transit and stored securely on cloud infrastructure. We maintain strict safeguards to protect your personal information."),
                ("5. Data Retention", "Your data is retained as long as your account is active. You may request deletion of your account and associated data at any time."),
                ("6. Changes to This Policy", "We may update this Privacy Policy from time to time. We will notify you of any changes by posting the new policy on this page."),
                ("7. Contact Us", "If you have any questions about this Privacy Policy, please contact us at structurascan.support@gmail.com."),
            ])

        case .termsOfService:
            return Self.buildContent(sections: [
                ("", "Last updated: March 2026\n\nPlease read these Terms of Service carefully before using the StructuraScan app."),
                ("1. Acceptance of Terms", "By accessing or using the app, you agree to be bound by these Terms of Service. If you disagree with any part of the terms, you may not access the app."),
                ("2. Use License", "Permission is granted to use the app for personal and professional building inspection purposes. This is the grant of a license, not a transfer of title."),
                ("3. User Accounts", "You are responsible for maintaining the confidentiality of your account and password. You agree to accept responsibility for all activities that occur under your account."),
                ("4. Disclaimer", "StructuraScan is provided \"as is\". We make no warranties, expressed or implied, and hereby disclaim all warranties including without limitation warranties of merchantability and fitness for a particular purpose."),
                ("5. Limitations", "In no event shall StructuraScan be liable for any damages arising out of the use or inability to use the app."),
                ("6. Governing Law", "These Terms shall be governed by and construed in accordance with applicable law."),
                ("7. Contact", "For any questions regarding these Terms, please contact us at structurascan.support@gmail.com."),
            ])
        }
    }

    private static func buildContent(sections: [(heading: String, body: String)]) -> NSAttributedString {
        let result = NSMutableAttributedString()
        let headingFont = UIFont.boldSystemFont(ofSize: 17)
        let bodyFont = UIFont.systemFont(ofSize: 15)
        let bodyColor = UIColor.secondaryLabel
        let paragraphStyle = NSMutableParagraphStyle()
        paragraphStyle.lineSpacing = 4
        paragraphStyle.paragraphSpacing = 12

        for (i, section) in sections.enumerated() {
            if !section.heading.isEmpty {
                let heading = NSAttributedString(string: "\(section.heading)\n", attributes: [
                    .font: headingFont,
                    .foregroundColor: UIColor.label,
                    .paragraphStyle: paragraphStyle,
                ])
                result.append(heading)
            }

            let body = NSAttributedString(string: section.body + (i < sections.count - 1 ? "\n\n" : ""), attributes: [
                .font: bodyFont,
                .foregroundColor: bodyColor,
                .paragraphStyle: paragraphStyle,
            ])
            result.append(body)
        }
        return result
    }
}

class LegalContentViewController: UIViewController {

    private let type: LegalContentType

    init(type: LegalContentType) {
        self.type = type
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) { fatalError() }

    // MARK: - UI

    private let scrollView: UIScrollView = {
        let sv = UIScrollView()
        sv.translatesAutoresizingMaskIntoConstraints = false
        return sv
    }()

    private let cardView: UIView = {
        let v = UIView()
        v.backgroundColor = .secondarySystemGroupedBackground
        v.layer.cornerRadius = 12
        v.translatesAutoresizingMaskIntoConstraints = false
        return v
    }()

    private let contentLabel: UILabel = {
        let lbl = UILabel()
        lbl.numberOfLines = 0
        lbl.translatesAutoresizingMaskIntoConstraints = false
        return lbl
    }()

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        title = type.title
        view.backgroundColor = .systemGroupedBackground
        contentLabel.attributedText = type.content
        setupLayout()
        
        if navigationController?.viewControllers.first == self {
            let b = UIButton(type: .system)
            let config = UIImage.SymbolConfiguration(pointSize: 16, weight: .medium)
            b.setImage(UIImage(systemName: "xmark", withConfiguration: config), for: .normal)
            b.tintColor = .black
            b.backgroundColor = .white
            b.layer.cornerRadius = 20
            b.layer.shadowColor = UIColor.black.cgColor
            b.layer.shadowOpacity = 0.1
            b.layer.shadowOffset = CGSize(width: 0, height: 2)
            b.layer.shadowRadius = 6
            b.addTarget(self, action: #selector(dismissModal), for: .touchUpInside)
            
            b.translatesAutoresizingMaskIntoConstraints = false
            NSLayoutConstraint.activate([
                b.widthAnchor.constraint(equalToConstant: 40),
                b.heightAnchor.constraint(equalToConstant: 40)
            ])
            
            navigationItem.leftBarButtonItem = UIBarButtonItem(customView: b)
        }
    }

    @objc private func dismissModal() {
        dismiss(animated: true)
    }

    private func setupLayout() {
        view.addSubview(scrollView)
        scrollView.addSubview(cardView)
        cardView.addSubview(contentLabel)

        NSLayoutConstraint.activate([
            scrollView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            scrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            scrollView.bottomAnchor.constraint(equalTo: view.bottomAnchor),

            cardView.topAnchor.constraint(equalTo: scrollView.topAnchor, constant: 20),
            cardView.leadingAnchor.constraint(equalTo: scrollView.leadingAnchor, constant: 16),
            cardView.trailingAnchor.constraint(equalTo: scrollView.trailingAnchor, constant: -16),
            cardView.bottomAnchor.constraint(equalTo: scrollView.bottomAnchor, constant: -24),
            cardView.widthAnchor.constraint(equalTo: scrollView.widthAnchor, constant: -32),

            contentLabel.topAnchor.constraint(equalTo: cardView.topAnchor, constant: 20),
            contentLabel.leadingAnchor.constraint(equalTo: cardView.leadingAnchor, constant: 16),
            contentLabel.trailingAnchor.constraint(equalTo: cardView.trailingAnchor, constant: -16),
            contentLabel.bottomAnchor.constraint(equalTo: cardView.bottomAnchor, constant: -20),
        ])
    }
}
