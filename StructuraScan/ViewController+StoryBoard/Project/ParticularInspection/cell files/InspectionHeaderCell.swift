//
//  InspectionHeaderCell.swift
//  StructuraScan
//
//  Created by Vasu_SKH on 08/12/25.
//

import UIKit

class InspectionHeaderCell: UITableViewCell {

    @IBOutlet weak var crackImageView: UIImageView!
    @IBOutlet weak var titleLabel: UILabel!
    @IBOutlet weak var typeLabel: UILabel!
    @IBOutlet weak var severityBadge: UILabel!
    private var customBadgeLabel: PaddingLabel!
   
    override func awakeFromNib() {
        super.awakeFromNib()
        crackImageView.clipsToBounds = true
        crackImageView.contentMode = .scaleAspectFill
        crackImageView.backgroundColor = .systemGray6
        
        // Debug border to see if view is rendered
        crackImageView.layer.borderWidth = 1
        crackImageView.layer.borderColor = UIColor.systemGray4.cgColor
        
        let heightConstraint = crackImageView.heightAnchor.constraint(equalToConstant: 220)
        heightConstraint.priority = .init(999)
        heightConstraint.isActive = true

        severityBadge.isHidden = true
        
        customBadgeLabel = PaddingLabel()
        customBadgeLabel.font = .systemFont(ofSize: 11, weight: .bold)
        customBadgeLabel.textAlignment = .center
        customBadgeLabel.layer.cornerRadius = 6
        customBadgeLabel.layer.masksToBounds = true
        customBadgeLabel.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(customBadgeLabel)
        
        NSLayoutConstraint.activate([
            customBadgeLabel.trailingAnchor.constraint(equalTo: severityBadge.trailingAnchor),
            customBadgeLabel.centerYAnchor.constraint(equalTo: severityBadge.centerYAnchor),
            customBadgeLabel.heightAnchor.constraint(equalToConstant: 24)
        ])

    }

    override func prepareForReuse() {
        super.prepareForReuse()
        crackImageView.cancelImageLoad()
        crackImageView.image = nil
    }

    func configure(with inspection: Inspection, projectManager: String) {
        titleLabel.text = inspection.location
        typeLabel.text = inspection.crackType.rawValue

        let colors = severityColors(for: inspection.severity)
        customBadgeLabel.backgroundColor = colors.background
        customBadgeLabel.textColor = colors.text
        customBadgeLabel.text = inspection.severity.rawValue.uppercased()


        // Load real image from Supabase if available
        crackImageView.loadImage(from: inspection.imageUrls?.first)
    }

    func configureHistorical(_ item: InspectionHistoryItem) {
        titleLabel.text = "Previous Scan"
        typeLabel.text = "Historical Record"

        if let severity = item.severity {
            let colors = severityColors(for: severity)
            customBadgeLabel.backgroundColor = colors.background
            customBadgeLabel.textColor = colors.text
            customBadgeLabel.text = severity.rawValue.uppercased()
        } else {
            customBadgeLabel.backgroundColor = UIColor.gray.withAlphaComponent(0.2)
            customBadgeLabel.textColor = .gray
        }

        // Historical items have no image
        crackImageView.image = UIImage(systemName: "clock.arrow.circlepath")?.withTintColor(.systemGray3, renderingMode: .alwaysOriginal)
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
