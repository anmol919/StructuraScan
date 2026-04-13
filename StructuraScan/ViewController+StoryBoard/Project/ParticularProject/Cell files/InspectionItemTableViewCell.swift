//
//  InspectionItemTableViewCell.swift
//  StructuraScan
//
//  Created by Vasu_SKH on 20/11/25.
//

import UIKit

class InspectionItemTableViewCell: UITableViewCell {
    
    // MARK: - Outlets
    @IBOutlet weak var cardView: UIView!
    
    @IBOutlet weak var iconImageView: UIImageView!
    
    @IBOutlet weak var locationLabel: UILabel!
    @IBOutlet weak var severityLabel: UILabel!
    
    @IBOutlet weak var crackTypeLabel: UILabel!
    @IBOutlet weak var dateTimeLabel: UILabel!
    @IBOutlet weak var descriptionLabel: UILabel!
    
    // Custom label for status since it's not in the storyboard
    private let statusLabel: UILabel = {
        let label = UILabel()
        label.translatesAutoresizingMaskIntoConstraints = false
        label.font = .systemFont(ofSize: 12, weight: .bold)
        label.textAlignment = .center
        label.layer.cornerRadius = 10
        label.layer.masksToBounds = true
        return label
    }()
    
    // MARK: - Lifecycle
    override func awakeFromNib() {
        super.awakeFromNib()
        setupUI()
    }
    
    override func prepareForReuse() {
        super.prepareForReuse()
        iconImageView.cancelImageLoad()
        iconImageView.image = nil
    }
    
    
    // MARK: - UI Setup
    private func setupUI() {
        
        // Premium card styling
        cardView.backgroundColor = .systemBackground
        cardView.layer.cornerRadius = 16 // Consistent premium rounded corners
        
        // Softer, deeper shadow for a high-end feel
        cardView.layer.shadowColor = UIColor.black.cgColor
        cardView.layer.shadowOffset = CGSize(width: 0, height: 4)
        cardView.layer.shadowRadius = 8
        cardView.layer.shadowOpacity = 0.08
        cardView.layer.masksToBounds = false
        
        iconImageView.layer.cornerRadius = 12
        iconImageView.contentMode = .scaleAspectFill
        
        // Typography refinement for visual hierarchy
        locationLabel.font = .systemFont(ofSize: 16, weight: .bold)
        locationLabel.textColor = .label
        
        crackTypeLabel.font = .systemFont(ofSize: 14, weight: .medium)
        crackTypeLabel.textColor = .secondaryLabel
        
        descriptionLabel.font = .systemFont(ofSize: 12, weight: .regular)
        descriptionLabel.textColor = .secondaryLabel
        
        dateTimeLabel.font = .systemFont(ofSize: 13, weight: .semibold)
        dateTimeLabel.textColor = .secondaryLabel
        dateTimeLabel.adjustsFontSizeToFitWidth = true
        dateTimeLabel.minimumScaleFactor = 0.85



        // Configure badges logic
        setupBadges()
    }
    
    private func setupBadges() {
        // Configure severity label
        severityLabel.font = .systemFont(ofSize: 11, weight: .semibold)
        severityLabel.textAlignment = .center
        severityLabel.layer.cornerRadius = 10
        severityLabel.layer.masksToBounds = true
        severityLabel.translatesAutoresizingMaskIntoConstraints = false

        
        // Configure status label
        statusLabel.font = .systemFont(ofSize: 11, weight: .semibold)
        statusLabel.layer.cornerRadius = 10
        statusLabel.textAlignment = .center

        
        // Create Vertical StackView for badges
        let badgeStack = UIStackView(arrangedSubviews: [statusLabel, severityLabel])
        badgeStack.axis = .vertical
        badgeStack.spacing = 6
        badgeStack.alignment = .trailing
        badgeStack.translatesAutoresizingMaskIntoConstraints = false
        
        cardView.addSubview(badgeStack)
        
        // Use taller height and horizontal padding logic via constraints
        NSLayoutConstraint.activate([
            // StackView Positioning
            badgeStack.trailingAnchor.constraint(equalTo: cardView.trailingAnchor, constant: -16),
            badgeStack.bottomAnchor.constraint(equalTo: cardView.bottomAnchor, constant: -12),
            
            // Individual Badge Heights
            severityLabel.heightAnchor.constraint(equalToConstant: 26),
            statusLabel.heightAnchor.constraint(equalToConstant: 26),
            
            // Width constraints (with enough intrinsic padding)
            severityLabel.widthAnchor.constraint(greaterThanOrEqualToConstant: 80),
            statusLabel.widthAnchor.constraint(greaterThanOrEqualToConstant: 100)
        ])
    }
    
    // MARK: - Configure
    func configure(with inspection: Inspection) {
        iconImageView.loadImage(from: inspection.imageUrls?.first, placeholder: UIImage(systemName: "photo"))
        
        locationLabel.text = inspection.location
        crackTypeLabel.text = "Type: \(inspection.crackType.rawValue)"
        descriptionLabel.text = inspection.description
        dateTimeLabel.text = Datafunctions.shared.formatDate(inspection.date, format: "d MMMM yyyy • h:mm a")

        // Severity styling
        let severityCols = severityColors(for: inspection.severity)
        severityLabel.backgroundColor = severityCols.background
        severityLabel.textColor = severityCols.text
        severityLabel.text = " \(inspection.severity.rawValue.uppercased()) "
        
        // Status styling
        let statColors = statusColors(for: inspection.status)
        statusLabel.backgroundColor = statColors.background
        statusLabel.textColor = statColors.text
        statusLabel.text = " \(inspection.status.rawValue.uppercased()) "
    }
    
    
  
    private func severityColors(for severity: SeverityLevel)
    -> (background: UIColor, text: UIColor) {

        switch severity {

        case .critical:
            return (
                background: UIColor.systemRed.withAlphaComponent(0.18),
                text: UIColor.systemRed
            )

        case .high:
            return (
                background: UIColor.systemOrange.withAlphaComponent(0.20),
                text: UIColor.systemOrange
            )

        case .medium:
            return (
                background: UIColor.systemYellow.withAlphaComponent(0.18),
                text: UIColor.systemBrown
            )


        case .low:
            return (
                background: UIColor.systemGreen.withAlphaComponent(0.18),
                text: UIColor.systemGreen
            )
        }
    }
    
    private func statusColors(for status: InspectionStatus)
    -> (background: UIColor, text: UIColor) {

        switch status {
        case .pendingReview:
            return (
                background: UIColor.systemYellow.withAlphaComponent(0.18),
                text: UIColor.systemOrange
            )

        case .inProgress:
            return (
                background: UIColor.systemBlue.withAlphaComponent(0.18),
                text: UIColor.systemBlue
            )
        case .monitoring:
            return (
                background: UIColor.systemPurple.withAlphaComponent(0.18),
                text: UIColor.systemPurple
            )
        case .resolved:
            return (
                background: UIColor.systemGreen.withAlphaComponent(0.18),
                text: UIColor.systemGreen
            )
        }
    }

}
