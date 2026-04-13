//
//  InspectionMeasurementCell.swift
//  StructuraScan
//
//  Created by Vasu_SKH on 08/12/25.
//

import UIKit

class InspectionMeasurementCell: UITableViewCell {

    @IBOutlet weak var lengthLabel: UILabel!
    @IBOutlet weak var widthLabel: UILabel!
    @IBOutlet weak var containerView: UIView!
    @IBOutlet weak var iconImageView: UIView!
    
    override func awakeFromNib() {
        super.awakeFromNib()
        setupUI()
    }
    
    func setupUI() {

            
        containerView.layer.cornerRadius = 16
        containerView.layer.masksToBounds = true
        containerView.backgroundColor = .systemBackground
        containerView.layer.shadowColor = UIColor.black.cgColor
        containerView.layer.shadowOpacity = 0.08
        containerView.layer.shadowOffset = CGSize(width: 0, height: 2)
        containerView.layer.shadowRadius = 4
        containerView.layer.masksToBounds = false
        
        iconImageView.layer.cornerRadius = 15
        applyMMStyle(in: self)
        }

    private func applyMMStyle(in view: UIView) {
        for subview in view.subviews {
            if let lbl = subview as? UILabel, let text = lbl.text,
               (text == "Length (mm)" || text == "Width (mm)") {
                let mainPart = text.replacingOccurrences(of: " (mm)", with: "")
                let attr = NSMutableAttributedString(
                    string: mainPart,
                    attributes: [
                        .font: UIFont.boldSystemFont(ofSize: 16),
                        .foregroundColor: UIColor.label
                    ]
                )
                attr.append(NSAttributedString(
                    string: " (mm)",
                    attributes: [
                        .font: UIFont.systemFont(ofSize: 11),
                        .foregroundColor: UIColor.secondaryLabel
                    ]
                ))
                lbl.attributedText = attr
            }
            applyMMStyle(in: subview)
        }
    }

    func configure(with inspection: Inspection) {
            lengthLabel.text = " \(inspection.length) mm"
            widthLabel.text = " \(inspection.width) mm"
        }

}
