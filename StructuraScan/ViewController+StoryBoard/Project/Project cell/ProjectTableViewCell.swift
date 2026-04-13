//
//  ProjectTableViewCell.swift
//  StructuraScan
//
//  Created for your custom project cell.
//

import UIKit

class ProjectTableViewCell: UITableViewCell {
    @IBOutlet weak var containerView: UIView!
    @IBOutlet weak var titleLabel: UILabel?
    @IBOutlet weak var locationLabel: UILabel?
    @IBOutlet weak var statusLabel: UILabel?
    @IBOutlet weak var progressTitleLabel: UILabel?
    @IBOutlet weak var progressFractionLabel: UILabel?
    @IBOutlet weak var progressBar: UIProgressView?
    @IBOutlet weak var criticalLabel: UILabel?
    @IBOutlet weak var lastLabel: UILabel?
    // If you use an image, uncomment and connect:
     @IBOutlet weak var projectImageView: UIImageView?
    
    private var badgeWidthConstraint: NSLayoutConstraint?

    override func prepareForReuse() {
        super.prepareForReuse()
        projectImageView?.cancelImageLoad()
        projectImageView?.image = nil
    }

    override func awakeFromNib() {
            super.awakeFromNib()

            setupCardUI()
            selectionStyle = .none
        }

    override func setHighlighted(_ highlighted: Bool, animated: Bool) {
        super.setHighlighted(highlighted, animated: animated)
        
        let scale: CGFloat = highlighted ? 0.97 : 1.0
        let duration: TimeInterval = highlighted ? 0.1 : 0.25
        
        UIView.animate(
            withDuration: duration,
            delay: 0,
            options: [.allowUserInteraction, .beginFromCurrentState],
            animations: {
                self.containerView.transform = CGAffineTransform(scaleX: scale, y: scale)
            },
            completion: nil
        )
    }

    private func setupCardUI() {

            // Card styling
            containerView.layer.cornerRadius = 16
            containerView.layer.masksToBounds = false
            

            // Shadow
            containerView.layer.shadowColor = UIColor.black.cgColor
            containerView.layer.shadowOpacity = 0.3
            containerView.layer.shadowOffset = CGSize(width: 0, height: 3)
            containerView.layer.shadowRadius = 4

            // Image rounding
            projectImageView?.layer.cornerRadius = 10
            projectImageView?.clipsToBounds = true

            // Status capsule
        statusLabel?.layer.cornerRadius = 6
        statusLabel?.layer.masksToBounds = true
        statusLabel?.textAlignment = .center
        statusLabel?.font = .systemFont(ofSize: 12, weight: .semibold)
        
        if let statusLabel = statusLabel {
            statusLabel.translatesAutoresizingMaskIntoConstraints = false
            NSLayoutConstraint.activate([
                statusLabel.heightAnchor.constraint(equalToConstant: 24),
                statusLabel.widthAnchor.constraint(greaterThanOrEqualToConstant: 80)
               
            ])
        }
        }
    
    override func layoutSubviews() {
        super.layoutSubviews()
        // Adding leading/trailing space to the text naturally
        if let text = statusLabel?.text, !text.hasPrefix("  ") {
            statusLabel?.text = "   \(text)   "
        }
    }
    
    func configure(
        name: String,
        location: String,
        status: ProjectStatus,
        resolved: Int,
        total: Int,
        critical: Int,
        lastDate: String,
        imageUrl: String? = nil
    ) {
        // TITLE + LOCATION
        titleLabel?.text = name
        
        let attachment = NSTextAttachment()
        attachment.image = UIImage(systemName: "mappin.and.ellipse")?.withTintColor(.systemRed, renderingMode: .alwaysOriginal)
        
        // Adjust vertically to align with text
        let imageSize = CGSize(width: 14, height: 14)
        attachment.bounds = CGRect(x: 0, y: -2, width: imageSize.width, height: imageSize.height)
        
        let attachmentString = NSAttributedString(attachment: attachment)
        let completeText = NSMutableAttributedString(string: "")
        completeText.append(attachmentString)
        completeText.append(NSAttributedString(string: " \(location)"))
        
        locationLabel?.attributedText = completeText

        // STATUS BADGE
        statusLabel?.text = status.rawValue

        switch status {
        case .active:
            statusLabel?.backgroundColor = UIColor(red: 0.86, green: 0.97, blue: 0.90, alpha: 1)
            statusLabel?.textColor = UIColor(red: 0.05, green: 0.45, blue: 0.20, alpha: 1)

        case .pending:
            statusLabel?.backgroundColor = UIColor.systemYellow.withAlphaComponent(0.2)
            statusLabel?.textColor = UIColor.systemOrange

        case .completed:
            statusLabel?.backgroundColor = UIColor.systemBlue.withAlphaComponent(0.15)
            statusLabel?.textColor = UIColor.systemBlue
        }

        // PROGRESS
        progressTitleLabel?.text = "Issue Resolved"
        progressFractionLabel?.text = "\(resolved)/\(total)"

        let progress = total == 0 ? 0 : Float(resolved) / Float(total)
        progressBar?.progress = progress
        progressBar?.progressTintColor = UIColor.systemBlue
        progressBar?.trackTintColor = UIColor.systemGray5

        // CRITICAL CRACK COUNT
        if critical > 0 {
            criticalLabel?.text = "\(critical) critical crack"
            criticalLabel?.textColor = UIColor.systemRed
        } else {
            criticalLabel?.text = "0 critical crack"
            criticalLabel?.textColor = UIColor.systemGray
        }

        // LAST INSPECTION DATE
        lastLabel?.text = "Last: \(lastDate)"
        lastLabel?.textColor = UIColor.systemGray

        // PROJECT IMAGE
        projectImageView?.loadImage(from: imageUrl)
    }

    func showCustomSkeleton() {
        containerView.showSkeleton()
    }
    
    func hideCustomSkeleton() {
        containerView.hideSkeleton()
    }
}
