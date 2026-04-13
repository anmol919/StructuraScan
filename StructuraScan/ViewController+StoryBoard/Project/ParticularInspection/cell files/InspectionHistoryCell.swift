//
//  InspectionHistoryCell.swift
//  StructuraScan
//
//  Created by Vasu_SKH on 08/12/25.
//

import UIKit

class InspectionHistoryCell: UITableViewCell {

    @IBOutlet weak var containerView: UIView!
    @IBOutlet weak var iconImageView: UIImageView!
    @IBOutlet weak var titleLabel: UILabel!
    @IBOutlet weak var countLabel: UILabel!


    override func awakeFromNib() {
        super.awakeFromNib()
        
        containerView.backgroundColor = .systemBackground
        containerView.layer.cornerRadius = 14
        containerView.layer.shadowColor = UIColor.black.cgColor
        containerView.layer.shadowOffset = CGSize(width: 0, height: 1)
        containerView.layer.shadowOpacity = 0.15
        containerView.layer.shadowRadius = 6
        containerView.layer.masksToBounds = false
        
        iconImageView.tintColor = .systemBlue
    }

    func configure(historyCount: Int) {
        titleLabel.text = "Crack History"

        if historyCount <= 1 {
            countLabel.text = "No previous scans"
        } else {
            countLabel.text = "\(historyCount - 1) previous scans"
        }
    }

}
