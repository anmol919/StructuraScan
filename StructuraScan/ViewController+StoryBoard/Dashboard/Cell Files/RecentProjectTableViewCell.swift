//RecentProjectsTableViewCell.swift
//  StructuraScan
//
//  Created by Aaryushi on 02/12/25.
//

import UIKit

class RecentProjectsTableViewCell: UITableViewCell {

    // MARK: - Outlets (Match your storyboard)
    
    @IBOutlet weak var cardView: UIView!
    @IBOutlet weak var projectImageView: UIImageView!
    
    @IBOutlet weak var titleLabel: UILabel!
    @IBOutlet weak var locationIcon: UIImageView!
    @IBOutlet weak var locationLabel: UILabel!
    
    @IBOutlet weak var statusLabel: UILabel!      // "Active"
    
    @IBOutlet weak var inspectionsIcon: UIImageView!   // ECG wave
    @IBOutlet weak var inspectionsLabel: UILabel!      // total inspections
    
    @IBOutlet weak var criticalIcon: UIImageView!      // Warning icon
    @IBOutlet weak var criticalLabel: UILabel!         // critical count
    
    private var customBadgeLabel: PaddingLabel!
    // MARK: - Life Cycle
    
    override func awakeFromNib() {
        super.awakeFromNib()
        
        setupCardShadow()
        setupStatusBadge()
        setupProjectImage()
        setupLocationLabelAlignment()
    }
    
    private func setupLocationLabelAlignment() {
        locationIcon.isHidden = true
        
        // Remove existing leading constraints and align it with titleLabel
        locationLabel.translatesAutoresizingMaskIntoConstraints = false
        if let superview = locationLabel.superview {
            for constraint in superview.constraints {
                if let firstItem = constraint.firstItem as? UIView, firstItem == locationLabel, constraint.firstAttribute == .leading {
                    constraint.isActive = false
                }
            }
        }
        locationLabel.leadingAnchor.constraint(equalTo: titleLabel.leadingAnchor).isActive = true
        
        // Match typography
        locationLabel.textColor = UIColor(red: 0.29, green: 0.33, blue: 0.40, alpha: 1)
        locationLabel.font = .systemFont(ofSize: 14, weight: .regular)
        titleLabel.font = .systemFont(ofSize: 17, weight: .bold)
    }

    
    // MARK: - Configure Cell
    
    func configure(projectName: String,
                   location: String,
                   status: String,
                   inspectionCount: Int,
                   criticalCount: Int,
                   imageUrl: String?) {
        
        titleLabel.text = projectName
        locationLabel.text = location
        customBadgeLabel?.text = status.uppercased()
        inspectionsLabel.text = "\(inspectionCount)"
        criticalLabel.text = "\(criticalCount)"
        
        // Image logic: load from URL with neutral building placeholder
        let placeholder = UIImage(systemName: "building.2.fill")?.withTintColor(.systemGray3, renderingMode: .alwaysOriginal)
        projectImageView.loadImage(from: imageUrl, placeholder: placeholder)
        
        applyStatusColor(status)
    }
    

    // MARK: - UI Setup Methods
    
    private func setupCardShadow() {
        cardView.backgroundColor = .systemBackground
        cardView.layer.cornerRadius = 16
        cardView.layer.shadowColor = UIColor.black.cgColor
        cardView.layer.shadowOffset = CGSize(width: 0, height: 4)
        cardView.layer.shadowRadius = 8
        cardView.layer.shadowOpacity = 0.05
        cardView.layer.masksToBounds = false
    }
    
    
    private func setupProjectImage() {
        projectImageView.layer.cornerRadius = 12
        projectImageView.clipsToBounds = true
        projectImageView.contentMode = .scaleAspectFill
        
        projectImageView.translatesAutoresizingMaskIntoConstraints = false
        
        // Disable existing storyboard constraints for height/width if they exist
        if let superview = projectImageView.superview {
            for constraint in superview.constraints {
                if let firstItem = constraint.firstItem as? UIView, firstItem == projectImageView {
                    if constraint.firstAttribute == .width || constraint.firstAttribute == .height {
                        constraint.isActive = false
                    }
                }
            }
        }
        
        // Enforce specific size to match Recent Scans
        NSLayoutConstraint.activate([
            projectImageView.widthAnchor.constraint(equalToConstant: 60),
            projectImageView.heightAnchor.constraint(equalToConstant: 60),
            projectImageView.leadingAnchor.constraint(equalTo: cardView.leadingAnchor, constant: 16),
            projectImageView.topAnchor.constraint(equalTo: cardView.topAnchor, constant: 16)
        ])
    }
    
    
    private func setupStatusBadge() {
        statusLabel.isHidden = true
        
        customBadgeLabel = PaddingLabel()
        customBadgeLabel.font = .systemFont(ofSize: 11, weight: .bold)
        customBadgeLabel.textAlignment = .center
        customBadgeLabel.layer.cornerRadius = 6
        customBadgeLabel.layer.masksToBounds = true
        customBadgeLabel.translatesAutoresizingMaskIntoConstraints = false
        cardView.addSubview(customBadgeLabel)
        
        NSLayoutConstraint.activate([
            customBadgeLabel.leadingAnchor.constraint(equalTo: statusLabel.leadingAnchor),
            customBadgeLabel.centerYAnchor.constraint(equalTo: statusLabel.centerYAnchor),
            customBadgeLabel.heightAnchor.constraint(equalToConstant: 24)
        ])
    }
    
    override func layoutSubviews() {
        super.layoutSubviews()
    }
    
    
    // MARK: - Badge Colors
    
    private func applyStatusColor(_ status: String) {
        switch status.lowercased() {
        case "active":
            customBadgeLabel?.backgroundColor = UIColor(red: 0.86, green: 0.97, blue: 0.90, alpha: 1)
            customBadgeLabel?.textColor = UIColor(red: 0.05, green: 0.45, blue: 0.20, alpha: 1)
            
        case "pending":
            customBadgeLabel?.backgroundColor = UIColor.systemYellow.withAlphaComponent(0.2)
            customBadgeLabel?.textColor = UIColor.systemOrange
            
        case "completed":
            customBadgeLabel?.backgroundColor = UIColor.systemBlue.withAlphaComponent(0.15)
            customBadgeLabel?.textColor = UIColor.systemBlue
            
        default:
            customBadgeLabel?.backgroundColor = UIColor.systemGray.withAlphaComponent(0.2)
            customBadgeLabel?.textColor = UIColor.darkGray
        }
    }
    
    func showCustomSkeleton() {
        cardView.showSkeleton()
    }

    func hideCustomSkeleton() {
        cardView.hideSkeleton()
    }
}

