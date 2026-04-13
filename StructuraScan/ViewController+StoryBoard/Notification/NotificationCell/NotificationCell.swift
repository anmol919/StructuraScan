//
//  NotificationCell.swift
//  StructuraScan
//
//  Created by Vasu_SKH on 07/10/25.
//

import UIKit

class NotificationCell: UITableViewCell {
    
    // MARK: - Outlets (connect in storyboard)
    @IBOutlet weak var cardView: UIView!
    @IBOutlet weak var iconImageView: UIImageView!
    @IBOutlet weak var titleLabel: UILabel!
    @IBOutlet weak var timeLabel: UILabel!
    @IBOutlet weak var descriptionLabel: UILabel!
    @IBOutlet weak var typeLabel: UILabel!
    
    /// Constraint reference for dynamic capsule width
    private var typeWidthConstraint: NSLayoutConstraint?
    
    override func awakeFromNib() {
        super.awakeFromNib()
        setupCardView()
        setupIcon()
        setupLabels()
        setupTypeCapsule()
        setupPriorities()
    }
    
    // MARK: - Card Styling
    private func setupCardView() {
        cardView.layer.cornerRadius = 14
        cardView.layer.masksToBounds = false
        
        cardView.layer.shadowColor = UIColor.black.cgColor
        cardView.layer.shadowOffset = CGSize(width: 0, height: 2)
        cardView.layer.shadowOpacity = 0.12
        cardView.layer.shadowRadius = 8
        
        cardView.backgroundColor = .systemBackground
    }
    
    private func setupIcon() {
        iconImageView.layer.cornerRadius = 10
        iconImageView.clipsToBounds = true
        iconImageView.contentMode = .center
        iconImageView.backgroundColor = .systemGray6
    }
    
    // MARK: - Label Setup
    private func setupLabels() {
        titleLabel.font = UIFont.systemFont(ofSize: 16, weight: .semibold)
        titleLabel.textColor = .label
        
        timeLabel.font = UIFont.systemFont(ofSize: 13)
        timeLabel.textColor = .secondaryLabel
        
        descriptionLabel.font = UIFont.systemFont(ofSize: 14)
        descriptionLabel.textColor = .secondaryLabel
        descriptionLabel.numberOfLines = 0
    }
    
    // MARK: - Type Capsule
    private func setupTypeCapsule() {
        typeLabel.font = UIFont.systemFont(ofSize: 12, weight: .semibold)
        typeLabel.textAlignment = .center
        typeLabel.textColor = .white
        typeLabel.layer.masksToBounds = true
        
        // Height fixed
        typeLabel.heightAnchor.constraint(equalToConstant: 22).isActive = true
        
        // Width constraint stored for dynamic update
        typeLabel.translatesAutoresizingMaskIntoConstraints = false
        typeWidthConstraint = typeLabel.widthAnchor.constraint(greaterThanOrEqualToConstant: 40)
        typeWidthConstraint?.priority = .required
        typeWidthConstraint?.isActive = true
    }
    
    override func layoutSubviews() {
        super.layoutSubviews()
        typeLabel.layer.cornerRadius = typeLabel.frame.height / 2
    }
    
    // MARK: - Compression Priorities
    private func setupPriorities() {
        // Time label should not shrink
        timeLabel.setContentCompressionResistancePriority(.required, for: .horizontal)
        timeLabel.setContentHuggingPriority(.required, for: .horizontal)
        
        // Title can wrap
        titleLabel.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        
        // Capsule should not be compressed horizontally
        typeLabel.setContentCompressionResistancePriority(.required, for: .horizontal)
    }
    
    // MARK: - Configure Cell
    func configure(with item: NotificationItem) {
        titleLabel.text = item.title
        descriptionLabel.text = item.description
        timeLabel.text = item.time
        
        // Capsule
        let text = item.type.rawValue
        typeLabel.text = text
        typeLabel.backgroundColor = item.type.color
        
        // Dynamic width calculation
        let width = (text as NSString).size(withAttributes: [.font: typeLabel.font!]).width + 20
        typeWidthConstraint?.constant = max(40, width)
        
        // Icon
        iconImageView.image = UIImage(systemName: item.type.iconName)
        iconImageView.tintColor = item.type.color
        
        // Fade animation for unread
        if !item.isRead {
            self.cardView.alpha = 1
        } else {
            self.cardView.alpha = 0.6
        }

        layoutIfNeeded()
    }
}
