//
//  StatusOptionCell.swift
//  StructuraScan
//
//  Created by Vasu_SKH on 15/12/25.
//

import UIKit

class StatusOptionCell: UITableViewCell {
    
    @IBOutlet weak var containerView: UIView!
    @IBOutlet weak var iconImageView: UIView!
    @IBOutlet weak var iconView: UIImageView!
    @IBOutlet weak var titleLabel: UILabel!
    @IBOutlet weak var subtitleLabel: UILabel!

    private let selectedBlue = UIColor.systemBlue.withAlphaComponent(0.25)
    override func awakeFromNib() {
            super.awakeFromNib()

            // Rounded background for the icon container
            iconImageView.layer.cornerRadius = 10
        
        containerView.backgroundColor = .systemBackground
        containerView.layer.cornerRadius = 14
        containerView.layer.shadowColor = UIColor.black.cgColor
        containerView.layer.shadowOffset = CGSize(width: 0, height: 1)
        containerView.layer.shadowOpacity = 0.15
        containerView.layer.shadowRadius = 6
        containerView.layer.masksToBounds = false
            

        }

        override func prepareForReuse() {
            super.prepareForReuse()

            // RESET to default appearance — no selection
            titleLabel.textColor = .label
            subtitleLabel.textColor = .secondaryLabel
            iconView.tintColor = .label
            iconImageView.backgroundColor = .clear
            containerView.layer.borderWidth = 0
        }

        func configure(status: InspectionStatus, isSelected: Bool) {

            // Set values
            iconView.image = UIImage(systemName: status.iconName)
            iconView.tintColor = status.iconColor

            titleLabel.text = status.rawValue
            subtitleLabel.text = status.subtitle

            // Icon container background
            iconImageView.backgroundColor = status.iconColor.withAlphaComponent(0.15)

            // SELECTED APPEARANCE
            if isSelected {
                containerView.layer.borderWidth = 3
                containerView.layer.borderColor = selectedBlue.cgColor
                containerView.backgroundColor = selectedBlue.withAlphaComponent(0.1)
            }
            // DEFAULT APPEARANCE
            else {
                containerView.backgroundColor = .systemBackground
                
                titleLabel.textColor = .label
            }
        }
    }
