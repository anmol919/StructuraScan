//
//  IssuesTableViewCell.swift
//  StructuraScan
//
//  Created by AARYUSHI on 02/12/25.
//

import UIKit

class IssuesTableViewCell: UITableViewCell {
    
    @IBOutlet weak var titleLabel: UILabel!
    @IBOutlet weak var descriptionLabel: UILabel!
    @IBOutlet weak var timeLabel: UILabel!
    @IBOutlet weak var statusLabel: UILabel!
    @IBOutlet weak var cardView: UIView!
    
    // Private badge label (created programmatically to avoid storyboard constraint conflicts)
    private var badgeLabel: UILabel!
    
    override func awakeFromNib() {
        super.awakeFromNib()
        setupCardShadow()
        setupBadge()
    }
    
    private func setupBadge() {
        // Hide original storyboard statusLabel
        statusLabel.isHidden = true
        
        // Create a clean badge label
        badgeLabel = PaddingLabel()
        badgeLabel.font = .systemFont(ofSize: 11, weight: .bold)
        badgeLabel.textAlignment = .center
        badgeLabel.layer.cornerRadius = 6
        badgeLabel.layer.masksToBounds = true
        badgeLabel.translatesAutoresizingMaskIntoConstraints = false
        cardView.addSubview(badgeLabel)
        
        NSLayoutConstraint.activate([
            badgeLabel.trailingAnchor.constraint(equalTo: cardView.trailingAnchor, constant: -16),
            badgeLabel.bottomAnchor.constraint(equalTo: cardView.bottomAnchor, constant: -16),
            badgeLabel.heightAnchor.constraint(equalToConstant: 24)
        ])
    }
    
    func configure(title: String,
                   projectName: String,
                   description: String,
                   timeAgo: String,
                   status: String) {
        titleLabel.text = title
        descriptionLabel.text = "\(projectName) • \(description)"
        timeLabel.text = timeAgo
        badgeLabel?.text = status.uppercased()
        applyStatusColor(status)
    }
    
    private func setupCardShadow() {
        cardView.backgroundColor = .systemBackground
        cardView.layer.cornerRadius = 16
        cardView.layer.shadowColor = UIColor.black.cgColor
        cardView.layer.shadowOffset = CGSize(width: 0, height: 4)
        cardView.layer.shadowRadius = 8
        cardView.layer.shadowOpacity = 0.05
        cardView.layer.masksToBounds = false
    }

    private func applyStatusColor(_ status: String) {
        let color: UIColor
        switch status.lowercased() {
        case "pending review":
            color = .systemYellow
        case "in progress":
            color = .systemBlue
        case "resolved", "completed":
            color = .systemGreen
        case "monitoring":
            color = .systemOrange
        case "critical":
            color = .systemRed
        default:
            color = .systemGray
        }
        badgeLabel?.backgroundColor = color.withAlphaComponent(0.18)
        badgeLabel?.textColor = color
    }
    
    func showCustomSkeleton() {
        cardView.showSkeleton()
    }

    func hideCustomSkeleton() {
        cardView.hideSkeleton()
    }
}
