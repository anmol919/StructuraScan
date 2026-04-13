//
//  AIPrivacyConsentViewController.swift
//  StructuraScan
//
//  Full-screen consent sheet shown before the first AI-powered scan or report.
//  Satisfies App Store guidelines 5.1.1(i) and 5.1.2(i).
//

import UIKit

class AIPrivacyConsentViewController: UIViewController {

    let type: AIPrivacyConsentType
    
    // Called with true (agreed) or false (declined).
    var onDecision: ((Bool) -> Void)?

    init(type: AIPrivacyConsentType) {
        self.type = type
        super.init(nibName: nil, bundle: nil)
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    // MARK: - UI Configuration
    private let scrollView = UIScrollView()
    private let contentView = UIView()

    private let topIconView: UIImageView = {
        let iv = UIImageView(image: UIImage(systemName: "hand.raised.fill"))
        iv.tintColor = UIColor(red: 245/255, green: 130/255, blue: 32/255, alpha: 1.0)
        iv.contentMode = .scaleAspectFit
        iv.translatesAutoresizingMaskIntoConstraints = false
        return iv
    }()

    private let titleLabel: UILabel = {
        let l = UILabel()
        l.text = "Allow Data Processing\nfor AI Report"
        l.font = .systemFont(ofSize: 28, weight: .bold)
        l.textAlignment = .center
        l.numberOfLines = 0
        l.translatesAutoresizingMaskIntoConstraints = false
        return l
    }()

    private let introLabel: UILabel = {
        let l = UILabel()
        l.text = "To generate your inspection report, StructuraScan needs to send your captured images and inspection data to third-party AI services."
        l.font = .systemFont(ofSize: 15, weight: .regular)
        l.textColor = .secondaryLabel
        l.textAlignment = .center
        l.numberOfLines = 0
        l.translatesAutoresizingMaskIntoConstraints = false
        return l
    }()

    private let featuresStack: UIStackView = {
        let stack = UIStackView()
        stack.axis = .vertical
        stack.spacing = 24
        stack.translatesAutoresizingMaskIntoConstraints = false
        return stack
    }()

    private let allowButton: UIButton = {
        var config = UIButton.Configuration.filled()
        config.title = "Allow Data Sharing"
        config.baseBackgroundColor = UIColor(red: 245/255, green: 130/255, blue: 32/255, alpha: 1.0)
        config.baseForegroundColor = .white
        config.cornerStyle = .capsule
        config.titleTextAttributesTransformer = UIConfigurationTextAttributesTransformer { incoming in
            var outgoing = incoming
            outgoing.font = UIFont.systemFont(ofSize: 17, weight: .bold)
            return outgoing
        }
        let b = UIButton(configuration: config)
        b.translatesAutoresizingMaskIntoConstraints = false
        return b
    }()

    private let dontAllowButton: UIButton = {
        var config = UIButton.Configuration.filled()
        config.title = "Don't Allow"
        config.baseBackgroundColor = UIColor.systemGray5
        config.baseForegroundColor = .label
        config.cornerStyle = .capsule
        config.titleTextAttributesTransformer = UIConfigurationTextAttributesTransformer { incoming in
            var outgoing = incoming
            outgoing.font = UIFont.systemFont(ofSize: 17, weight: .bold)
            return outgoing
        }
        let b = UIButton(configuration: config)
        b.translatesAutoresizingMaskIntoConstraints = false
        return b
    }()
    
    private let buttonStack: UIStackView = {
        let stack = UIStackView()
        stack.axis = .vertical
        stack.distribution = .fillEqually
        stack.spacing = 16
        stack.translatesAutoresizingMaskIntoConstraints = false
        return stack
    }()
    
    private let footerLabel: UILabel = {
        let l = UILabel()
        l.text = "Your data will only be sent after you provide your consent.\n\nDo you allow StructuraScan to send your data to these third-party services for processing?"
        l.font = .systemFont(ofSize: 13, weight: .regular)
        l.textColor = .secondaryLabel
        l.textAlignment = .center
        l.numberOfLines = 0
        l.translatesAutoresizingMaskIntoConstraints = false
        return l
    }()

    // MARK: - Lifecycle
    override func viewDidLoad() {
        super.viewDidLoad()
        // Pure Apple native clean background
        view.backgroundColor = .systemBackground
        
        setupLayout()

        allowButton.addTarget(self, action: #selector(allowTapped), for: .touchUpInside)
        dontAllowButton.addTarget(self, action: #selector(dontAllowTapped), for: .touchUpInside)
    }

    // MARK: - Layout
    private func setupLayout() {
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        contentView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(scrollView)
        scrollView.addSubview(contentView)

        NSLayoutConstraint.activate([
            scrollView.topAnchor.constraint(equalTo: view.topAnchor),
            scrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            scrollView.bottomAnchor.constraint(equalTo: view.bottomAnchor),

            contentView.topAnchor.constraint(equalTo: scrollView.topAnchor),
            contentView.leadingAnchor.constraint(equalTo: scrollView.leadingAnchor),
            contentView.trailingAnchor.constraint(equalTo: scrollView.trailingAnchor),
            contentView.bottomAnchor.constraint(equalTo: scrollView.bottomAnchor),
            contentView.widthAnchor.constraint(equalTo: scrollView.widthAnchor)
        ])

        // Top Icon
        contentView.addSubview(topIconView)
        NSLayoutConstraint.activate([
            topIconView.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 40),
            topIconView.centerXAnchor.constraint(equalTo: contentView.centerXAnchor),
            topIconView.widthAnchor.constraint(equalToConstant: 60),
            topIconView.heightAnchor.constraint(equalToConstant: 60)
        ])

        // Title
        contentView.addSubview(titleLabel)
        NSLayoutConstraint.activate([
            titleLabel.topAnchor.constraint(equalTo: topIconView.bottomAnchor, constant: 20),
            titleLabel.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 32),
            titleLabel.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -32)
        ])

        // Intro Text
        contentView.addSubview(introLabel)
        NSLayoutConstraint.activate([
            introLabel.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 16),
            introLabel.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 32),
            introLabel.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -32)
        ])

        // Features Stack (Rows)
        featuresStack.addArrangedSubview(makeFeatureRow(
            icon: "doc.text.image",
            title: "This includes:",
            detail: "• Photos you capture\n• Inspection measurements and report details"
        ))
        featuresStack.addArrangedSubview(makeFeatureRow(
            icon: "globe",
            title: "If you allow, your data will be processed by:",
            detail: "• Apple Intelligence (for report generation)\n• Hugging Face (for crack detection)"
        ))
        featuresStack.addArrangedSubview(makeFeatureRow(
            icon: "checkmark.shield.fill",
            iconColor: .systemGreen,
            title: "Usage Guarantee:",
            detail: "This data is used only to provide results and is not used for advertising or AI model training."
        ))
        featuresStack.addArrangedSubview(makePrivacyLinkRow())

        contentView.addSubview(featuresStack)
        NSLayoutConstraint.activate([
            featuresStack.topAnchor.constraint(equalTo: introLabel.bottomAnchor, constant: 40),
            featuresStack.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 32),
            featuresStack.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -32)
        ])

        // Footer Text
        contentView.addSubview(footerLabel)
        NSLayoutConstraint.activate([
            footerLabel.topAnchor.constraint(equalTo: featuresStack.bottomAnchor, constant: 40),
            footerLabel.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 32),
            footerLabel.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -32)
        ])

        // Buttons Stack
        buttonStack.addArrangedSubview(allowButton)
        buttonStack.addArrangedSubview(dontAllowButton)
        contentView.addSubview(buttonStack)

        NSLayoutConstraint.activate([
            allowButton.heightAnchor.constraint(equalToConstant: 54),
            dontAllowButton.heightAnchor.constraint(equalToConstant: 54),
            
            buttonStack.topAnchor.constraint(equalTo: footerLabel.bottomAnchor, constant: 16),
            buttonStack.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 32),
            buttonStack.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -32),
            buttonStack.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -40)
        ])
    }

    // MARK: - Row Builders
    private func makeFeatureRow(icon: String, iconColor: UIColor? = nil, title: String, detail: String) -> UIView {
        let container = UIView()
        container.translatesAutoresizingMaskIntoConstraints = false
        
        let iconView = UIImageView(image: UIImage(systemName: icon))
        iconView.tintColor = iconColor ?? UIColor(red: 245/255, green: 130/255, blue: 32/255, alpha: 1.0)
        iconView.contentMode = .scaleAspectFit
        iconView.translatesAutoresizingMaskIntoConstraints = false
        
        let titleLbl = UILabel()
        titleLbl.text = title
        titleLbl.font = .systemFont(ofSize: 15, weight: .semibold)
        titleLbl.textColor = .label
        titleLbl.numberOfLines = 0
        titleLbl.translatesAutoresizingMaskIntoConstraints = false

        let detailLbl = UILabel()
        detailLbl.text = detail
        detailLbl.font = .systemFont(ofSize: 15, weight: .regular)
        detailLbl.textColor = .secondaryLabel
        detailLbl.numberOfLines = 0
        detailLbl.translatesAutoresizingMaskIntoConstraints = false
        
        // Add paragraph styling for the bullet lists
        let paragraphStyle = NSMutableParagraphStyle()
        paragraphStyle.lineSpacing = 4
        let attributedString = NSAttributedString(string: detail, attributes: [
            .font: UIFont.systemFont(ofSize: 15, weight: .regular),
            .foregroundColor: UIColor.secondaryLabel,
            .paragraphStyle: paragraphStyle
        ])
        detailLbl.attributedText = attributedString

        let textStack = UIStackView(arrangedSubviews: [titleLbl, detailLbl])
        textStack.axis = .vertical
        textStack.spacing = 2
        textStack.translatesAutoresizingMaskIntoConstraints = false

        container.addSubview(iconView)
        container.addSubview(textStack)

        NSLayoutConstraint.activate([
            iconView.topAnchor.constraint(equalTo: container.topAnchor, constant: 2),
            iconView.leadingAnchor.constraint(equalTo: container.leadingAnchor),
            iconView.widthAnchor.constraint(equalToConstant: 36),
            iconView.heightAnchor.constraint(equalToConstant: 36),

            textStack.topAnchor.constraint(equalTo: container.topAnchor),
            textStack.leadingAnchor.constraint(equalTo: iconView.trailingAnchor, constant: 16),
            textStack.trailingAnchor.constraint(equalTo: container.trailingAnchor),
            textStack.bottomAnchor.constraint(equalTo: container.bottomAnchor)
        ])

        return container
    }
    
    private func makePrivacyLinkRow() -> UIView {
        let container = UIView()
        container.translatesAutoresizingMaskIntoConstraints = false
        
        let fileIcon = UIImageView(image: UIImage(systemName: "doc.text.fill"))
        fileIcon.tintColor = .tertiaryLabel
        fileIcon.contentMode = .scaleAspectFit
        fileIcon.translatesAutoresizingMaskIntoConstraints = false

        let titleLbl = UILabel()
        titleLbl.text = "Privacy Policy"
        titleLbl.font = .systemFont(ofSize: 15, weight: .semibold)
        titleLbl.textColor = .label
        titleLbl.translatesAutoresizingMaskIntoConstraints = false
        
        let detailLbl = UILabel()
        detailLbl.text = "View how your data is collected, used, and shared."
        detailLbl.font = .systemFont(ofSize: 15, weight: .regular)
        detailLbl.textColor = .secondaryLabel
        detailLbl.numberOfLines = 0
        detailLbl.translatesAutoresizingMaskIntoConstraints = false

        let textStack = UIStackView(arrangedSubviews: [titleLbl, detailLbl])
        textStack.axis = .vertical
        textStack.spacing = 2
        textStack.translatesAutoresizingMaskIntoConstraints = false

        let arrow = UIImageView(image: UIImage(systemName: "chevron.right"))
        arrow.tintColor = .tertiaryLabel
        arrow.contentMode = .scaleAspectFit
        arrow.translatesAutoresizingMaskIntoConstraints = false

        container.addSubview(fileIcon)
        container.addSubview(textStack)
        container.addSubview(arrow)

        NSLayoutConstraint.activate([
            fileIcon.topAnchor.constraint(equalTo: container.topAnchor, constant: 2),
            fileIcon.leadingAnchor.constraint(equalTo: container.leadingAnchor),
            fileIcon.widthAnchor.constraint(equalToConstant: 36),
            fileIcon.heightAnchor.constraint(equalToConstant: 36),

            textStack.topAnchor.constraint(equalTo: container.topAnchor),
            textStack.leadingAnchor.constraint(equalTo: fileIcon.trailingAnchor, constant: 16),
            textStack.bottomAnchor.constraint(equalTo: container.bottomAnchor),
            
            arrow.centerYAnchor.constraint(equalTo: container.centerYAnchor),
            arrow.trailingAnchor.constraint(equalTo: container.trailingAnchor),
            arrow.widthAnchor.constraint(equalToConstant: 12),
            arrow.heightAnchor.constraint(equalToConstant: 14),
            
            textStack.trailingAnchor.constraint(equalTo: arrow.leadingAnchor, constant: -8)
        ])
        
        let tap = UITapGestureRecognizer(target: self, action: #selector(openPrivacyPolicy))
        container.addGestureRecognizer(tap)
        container.isUserInteractionEnabled = true

        return container
    }

    // MARK: - Actions
    @objc private func allowTapped() {
        dismiss(animated: true) { [weak self] in
            self?.onDecision?(true)
        }
    }

    @objc private func dontAllowTapped() {
        dismiss(animated: true) { [weak self] in
            self?.onDecision?(false)
        }
    }

    @objc private func openPrivacyPolicy() {
        let vc = LegalContentViewController(type: .privacyPolicy)
        let nav = UINavigationController(rootViewController: vc)
        nav.modalPresentationStyle = .formSheet
        present(nav, animated: true)
    }
}
