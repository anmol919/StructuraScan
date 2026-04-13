//
//  InspectionDescriptionCell.swift
//  StructuraScan
//
//  Created by Vasu_SKH on 08/12/25.
//

import UIKit

class InspectionDescriptionCell: UITableViewCell {

    @IBOutlet weak var containerView: UIView!
    @IBOutlet weak var iconImageView: UIView!
    @IBOutlet weak var titleLabel: UILabel!
    @IBOutlet weak var descriptionLabel: UILabel!
    override func awakeFromNib() {
        super.awakeFromNib()
        setupUI()
    }
    
    private func setupUI() {

            // Card styling on full cell
        containerView.layer.cornerRadius = 16
        containerView.layer.masksToBounds = true
        containerView.backgroundColor = .systemBackground

            // Outer cell shadow
        containerView.layer.shadowColor = UIColor.black.cgColor
        containerView.layer.shadowOpacity = 0.08
        containerView.layer.shadowOffset = CGSize(width: 0, height: 2)
        containerView.layer.shadowRadius = 4
        containerView.layer.masksToBounds = false
        
        iconImageView.layer.cornerRadius = 15
        }
    
    func configure(title: String, content: String) {
        titleLabel.text = title
        descriptionLabel.text = content
    }

    
}
