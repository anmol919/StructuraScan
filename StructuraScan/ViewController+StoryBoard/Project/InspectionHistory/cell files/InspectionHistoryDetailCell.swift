//
//  InspectionHistoryDetailCell.swift
//  StructuraScan
//
//  Created by Vasu_SKH on 10/12/25.
//

import UIKit

class InspectionHistoryDetailCell: UITableViewCell {

    @IBOutlet weak var cardView: UIView!
    @IBOutlet weak var latestBadge: UILabel!
    @IBOutlet weak var dateLabel: UILabel!

    @IBOutlet weak var lengthLabel: UILabel!
    @IBOutlet weak var widthLabel: UILabel!

    @IBOutlet weak var descriptionLabel: UILabel!
    @IBOutlet weak var severityBadge: UILabel!

    @IBOutlet weak var chevronImageView: UIImageView!

    override func awakeFromNib() {
        super.awakeFromNib()
        setupUI()
    }

    private func setupUI() {
        guard cardView != nil, latestBadge != nil, severityBadge != nil else { return }

        // Match Home Screen card styling: shadow, rounded corners, no border
        cardView.backgroundColor = .systemBackground
        cardView.layer.cornerRadius = 16
        cardView.layer.borderWidth = 0
        cardView.layer.shadowColor = UIColor.black.cgColor
        cardView.layer.shadowOffset = CGSize(width: 0, height: 4)
        cardView.layer.shadowRadius = 8
        cardView.layer.shadowOpacity = 0.05
        cardView.layer.masksToBounds = false

        // Latest Badge — pill style
        latestBadge.backgroundColor = UIColor.systemBlue.withAlphaComponent(0.18)
        latestBadge.textColor = .systemBlue
        latestBadge.layer.cornerRadius = 6
        latestBadge.font = .systemFont(ofSize: 11, weight: .bold)
        latestBadge.clipsToBounds = true
        latestBadge.textAlignment = .center

        // Severity Badge — pill style
        severityBadge.font = .systemFont(ofSize: 11, weight: .bold)
        severityBadge.layer.cornerRadius = 6
        severityBadge.layer.masksToBounds = true
        severityBadge.textAlignment = .center

        // Badge size constraints
        let h1 = latestBadge.heightAnchor.constraint(equalToConstant: 24)
        h1.priority = .init(999)
        h1.isActive = true

        let w1 = latestBadge.widthAnchor.constraint(greaterThanOrEqualToConstant: 60)
        w1.priority = .init(999)
        w1.isActive = true

        let h2 = severityBadge.heightAnchor.constraint(equalToConstant: 24)
        h2.priority = .init(999)
        h2.isActive = true

        let w2 = severityBadge.widthAnchor.constraint(greaterThanOrEqualToConstant: 60)
        w2.priority = .init(999)
        w2.isActive = true

        // Chevron styling
        chevronImageView?.tintColor = UIColor.tertiaryLabel
    }


    func configure(with inspection: Inspection, isLatest: Bool) {
        guard latestBadge != nil, dateLabel != nil, severityBadge != nil else { return }

        latestBadge.isHidden = !isLatest
        latestBadge.text = "  LATEST  "

        dateLabel.text = Datafunctions.shared.formatDateTime(inspection.date)
        dateLabel.font = .systemFont(ofSize: 15, weight: .semibold)
        dateLabel.textColor = .label
        dateLabel.adjustsFontSizeToFitWidth = true
        dateLabel.minimumScaleFactor = 0.8

        lengthLabel?.text = String(format: "%.3f mm", inspection.length)
        lengthLabel?.font = .systemFont(ofSize: 15, weight: .medium)
        lengthLabel?.textColor = .label

        widthLabel?.text = String(format: "%.3f mm", inspection.width)
        widthLabel?.font = .systemFont(ofSize: 15, weight: .medium)
        widthLabel?.textColor = .label

        descriptionLabel?.text = inspection.description.replacingOccurrences(of: "Re-inspection", with: "Re-scanned")
        descriptionLabel?.textColor = .secondaryLabel
        descriptionLabel?.font = .systemFont(ofSize: 14, weight: .regular)

        let colors = severityColors(for: inspection.severity)
        severityBadge.backgroundColor = colors.background
        severityBadge.textColor = colors.text
        severityBadge.text = "  \(inspection.severity.rawValue.uppercased())  "
    }

    private func severityColors(for severity: SeverityLevel) -> (background: UIColor, text: UIColor) {
        switch severity {
        case .critical, .high:
            return (
                background: UIColor.systemRed.withAlphaComponent(0.18),
                text: UIColor.systemRed
            )
        case .medium:
            return (
                background: UIColor.systemOrange.withAlphaComponent(0.18),
                text: UIColor.systemOrange
            )
        case .low:
            return (
                background: UIColor.systemGreen.withAlphaComponent(0.18),
                text: UIColor.systemGreen
            )
        }
    }
}
