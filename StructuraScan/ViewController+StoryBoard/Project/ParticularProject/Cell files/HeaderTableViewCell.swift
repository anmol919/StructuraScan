//
//  HeaderTableViewCell.swift
//  StructuraScan
//
//  Created by Vasu_SKH on 20/11/25.
//

import UIKit

class HeaderTableViewCell: UITableViewCell {
    
    // MARK: - Outlets
    @IBOutlet weak var projectImageView: UIImageView!
    @IBOutlet weak var locationLabel: UILabel!
    @IBOutlet weak var descriptionLabel: UILabel!
    @IBOutlet weak var statusLabel: UILabel!

    

    private var badgeWidthConstraint: NSLayoutConstraint?
    
 
    override func prepareForReuse() {
        super.prepareForReuse()
        projectImageView.cancelImageLoad()
        projectImageView.image = nil
    }
    
    override func awakeFromNib() {
        super.awakeFromNib()
        setupUI()
    }
    

    private func setupUI() {
        backgroundColor = .systemBackground
        contentView.backgroundColor = .systemBackground
        
        setupImage()
        setupStatusBadge()
    }
    
    private func setupImage() {
        projectImageView.layer.cornerRadius = 12
        projectImageView.clipsToBounds = true
        projectImageView.contentMode = .scaleAspectFill
        projectImageView.backgroundColor = .systemGray6
        
        // Debug border
        projectImageView.layer.borderWidth = 1
        projectImageView.layer.borderColor = UIColor.systemGray4.cgColor
        
        // Use a high priority constraint to prevent collapse without breaking storyboard layout
        let heightConstraint = projectImageView.heightAnchor.constraint(equalToConstant: 220)
        heightConstraint.priority = .init(999)
        heightConstraint.isActive = true
    }
    
    private func setupStatusBadge() {
        statusLabel.layer.cornerRadius = 6
        statusLabel.layer.masksToBounds = true
        statusLabel.textAlignment = .center
        
        // Add padding to prevent "collapsing"
        statusLabel.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            statusLabel.heightAnchor.constraint(equalToConstant: 24),
            statusLabel.widthAnchor.constraint(greaterThanOrEqualToConstant: 80)
        ])
    }
    
    
    // MARK: - CONFIGURE
    func configure(project: Project,
                   resolved: Int,
                   inProgress: Int) {
        
        let attachment = NSTextAttachment()
        attachment.image = UIImage(systemName: "mappin.and.ellipse")?.withTintColor(.systemRed, renderingMode: .alwaysOriginal)
        let imageSize = CGSize(width: 14, height: 14)
        attachment.bounds = CGRect(x: 0, y: -2, width: imageSize.width, height: imageSize.height)
        
        let attachmentString = NSAttributedString(attachment: attachment)
        let completeText = NSMutableAttributedString(string: "")
        completeText.append(attachmentString)
        completeText.append(NSAttributedString(string: " \(project.location)"))
        
        locationLabel.attributedText = completeText
        
        if let description = project.description, !description.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            descriptionLabel.text = description
            descriptionLabel.isHidden = false
        } else {
            descriptionLabel.isHidden = true
            descriptionLabel.text = nil
        }
        
        statusLabel.text = project.status.rawValue
        
        switch project.status {
        case .active:
            statusLabel.backgroundColor = UIColor.systemGreen.withAlphaComponent(0.18)
            statusLabel.textColor = UIColor.systemGreen
            
        case .pending:
            statusLabel.backgroundColor = UIColor.systemYellow.withAlphaComponent(0.25)
            statusLabel.textColor = UIColor.systemOrange
            
        case .completed:
            statusLabel.backgroundColor = UIColor.systemBlue.withAlphaComponent(0.15)
            statusLabel.textColor = UIColor.systemBlue
        }
        

        
        // Load image from URL if available, otherwise show neutral building icon for consistency
        let placeholder = UIImage(systemName: "building.2.fill")?.withTintColor(.systemGray3, renderingMode: .alwaysOriginal)
        projectImageView.loadImage(from: project.imageUrl, placeholder: placeholder)
    }
}
