//
//  AboutAppViewController.swift
//  StructuraScan
//

import UIKit

class AboutAppViewController: UIViewController {

    // MARK: - UI

    private let scrollView = UIScrollView()
    private let contentView = UIView()

    private let logoImageView: UIImageView = {
        let iv = UIImageView()
        iv.contentMode = .scaleAspectFit
        iv.layer.cornerRadius = 20
        iv.clipsToBounds = true
        iv.translatesAutoresizingMaskIntoConstraints = false
        // Use app icon if available, else system fallback
        iv.image = UIImage(named: "Container")
        iv.tintColor = UIColor(red: 0.87, green: 0.30, blue: 0.08, alpha: 1.0)
        return iv
    }()

    private let appNameLabel: UILabel = {
        let lbl = UILabel()
        lbl.text = "StructuraScan"
        lbl.font = UIFont.boldSystemFont(ofSize: 28)
        lbl.textAlignment = .center
        lbl.translatesAutoresizingMaskIntoConstraints = false
        return lbl
    }()

    private let taglineLabel: UILabel = {
        let lbl = UILabel()
        lbl.text = "Smart Building Inspection Tool"
        lbl.font = UIFont.systemFont(ofSize: 15)
        lbl.textColor = .secondaryLabel
        lbl.textAlignment = .center
        lbl.translatesAutoresizingMaskIntoConstraints = false
        return lbl
    }()

    private let descriptionLabel: UILabel = {
        let lbl = UILabel()
        lbl.text = "StructuraScan helps engineers and inspectors perform building inspections quickly and accurately using mobile technology. Capture inspection data, generate reports, and track infrastructure health—all in one place."
        lbl.font = UIFont.systemFont(ofSize: 15)
        lbl.textColor = .secondaryLabel
        lbl.numberOfLines = 0
        lbl.textAlignment = .center
        lbl.translatesAutoresizingMaskIntoConstraints = false
        return lbl
    }()

    private let divider1: UIView = makeDivider()

    private let featuresTitleLabel: UILabel = makeSectionHeader(title: "Key Features")

    private let featuresLabel: UILabel = {
        let lbl = UILabel()
        lbl.text = """
        •  Digital inspection reports
        •  Photo documentation
        •  Structural defect tracking
        •  Cloud data storage
        •  Fast PDF report generation
        """
        lbl.font = UIFont.systemFont(ofSize: 15)
        lbl.textColor = .label
        lbl.numberOfLines = 0
        lbl.translatesAutoresizingMaskIntoConstraints = false
        return lbl
    }()

    private let divider2: UIView = makeDivider()

    private let versionLabel: UILabel = {
        let lbl = UILabel()
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
        let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
        lbl.text = "Version \(version)  •  Build \(build)  •  Developed by AlphaBuilds"
        lbl.font = UIFont.systemFont(ofSize: 13)
        lbl.textColor = .tertiaryLabel
        lbl.textAlignment = .center
        lbl.numberOfLines = 0
        lbl.translatesAutoresizingMaskIntoConstraints = false
        return lbl
    }()

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "About StructuraScan"
        view.backgroundColor = .systemGroupedBackground
        setupScrollView()
        setupContent()
    }

    // MARK: - Setup

    private func setupScrollView() {
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        contentView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(scrollView)
        scrollView.addSubview(contentView)

        NSLayoutConstraint.activate([
            scrollView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            scrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            scrollView.bottomAnchor.constraint(equalTo: view.bottomAnchor),

            contentView.topAnchor.constraint(equalTo: scrollView.topAnchor),
            contentView.leadingAnchor.constraint(equalTo: scrollView.leadingAnchor),
            contentView.trailingAnchor.constraint(equalTo: scrollView.trailingAnchor),
            contentView.bottomAnchor.constraint(equalTo: scrollView.bottomAnchor),
            contentView.widthAnchor.constraint(equalTo: scrollView.widthAnchor),
        ])
    }

    private func setupContent() {
        let card = makeCard()
        let card2 = makeCard()

        contentView.addSubview(logoImageView)
        contentView.addSubview(appNameLabel)
        contentView.addSubview(taglineLabel)
        contentView.addSubview(descriptionLabel)
        contentView.addSubview(card)
        card.addSubview(featuresTitleLabel)
        card.addSubview(featuresLabel)
        contentView.addSubview(card2)
        card2.addSubview(versionLabel)

        NSLayoutConstraint.activate([
            logoImageView.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 40),
            logoImageView.centerXAnchor.constraint(equalTo: contentView.centerXAnchor),
            logoImageView.widthAnchor.constraint(equalToConstant: 90),
            logoImageView.heightAnchor.constraint(equalToConstant: 90),

            appNameLabel.topAnchor.constraint(equalTo: logoImageView.bottomAnchor, constant: 16),
            appNameLabel.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 20),
            appNameLabel.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -20),

            taglineLabel.topAnchor.constraint(equalTo: appNameLabel.bottomAnchor, constant: 6),
            taglineLabel.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 20),
            taglineLabel.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -20),

            descriptionLabel.topAnchor.constraint(equalTo: taglineLabel.bottomAnchor, constant: 20),
            descriptionLabel.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 20),
            descriptionLabel.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -20),

            card.topAnchor.constraint(equalTo: descriptionLabel.bottomAnchor, constant: 28),
            card.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 16),
            card.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -16),

            featuresTitleLabel.topAnchor.constraint(equalTo: card.topAnchor, constant: 16),
            featuresTitleLabel.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 16),
            featuresTitleLabel.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -16),

            featuresLabel.topAnchor.constraint(equalTo: featuresTitleLabel.bottomAnchor, constant: 12),
            featuresLabel.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 16),
            featuresLabel.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -16),
            featuresLabel.bottomAnchor.constraint(equalTo: card.bottomAnchor, constant: -16),

            card2.topAnchor.constraint(equalTo: card.bottomAnchor, constant: 16),
            card2.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 16),
            card2.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -16),

            versionLabel.topAnchor.constraint(equalTo: card2.topAnchor, constant: 16),
            versionLabel.leadingAnchor.constraint(equalTo: card2.leadingAnchor, constant: 16),
            versionLabel.trailingAnchor.constraint(equalTo: card2.trailingAnchor, constant: -16),
            versionLabel.bottomAnchor.constraint(equalTo: card2.bottomAnchor, constant: -16),

            card2.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -40),
        ])
    }

    // MARK: - Helpers

    private func makeCard() -> UIView {
        let v = UIView()
        v.backgroundColor = .secondarySystemGroupedBackground
        v.layer.cornerRadius = 12
        v.translatesAutoresizingMaskIntoConstraints = false
        return v
    }

    private static func makeSectionHeader(title: String) -> UILabel {
        let lbl = UILabel()
        lbl.text = title
        lbl.font = UIFont.boldSystemFont(ofSize: 17)
        lbl.translatesAutoresizingMaskIntoConstraints = false
        return lbl
    }

    private static func makeDivider() -> UIView {
        let v = UIView()
        v.backgroundColor = .separator
        v.translatesAutoresizingMaskIntoConstraints = false
        return v
    }
}
