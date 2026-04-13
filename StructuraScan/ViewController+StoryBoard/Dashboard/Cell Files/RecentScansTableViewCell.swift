import UIKit

class RecentScansTableViewCell: UITableViewCell {
    
    // MARK: - Outlets (Match storyboard)
    @IBOutlet weak var cardView: UIView!
    @IBOutlet weak var iconImageView: UIImageView!
    @IBOutlet weak var locationLabel: UILabel!
    @IBOutlet weak var descriptionLabel: UILabel!
    @IBOutlet weak var dateLabel: UILabel!
    @IBOutlet weak var statusLabel: UILabel!   // Hidden — replaced by badgeLabel

    // Private badge label (programmatic, avoids storyboard constraint conflicts)
    private var badgeLabel: UILabel!
    
    // Explicit Width Constraint Tracker
    private var iconWidthConstraint: NSLayoutConstraint?
    private var iconHeightConstraint: NSLayoutConstraint?
    
    override func awakeFromNib() {
        super.awakeFromNib()
        setupCardShadow()
        setupBadge()
    }
    
    private func setupBadge() {
        // Hide original storyboard statusLabel
        statusLabel.isHidden = true
        
        // Create a fresh badge label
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
    
    private func formatTimeLabel(timeText: String) {
        let attachment = NSTextAttachment()
        let config = UIImage.SymbolConfiguration(pointSize: 13, weight: .regular)
        attachment.image = UIImage(systemName: "clock", withConfiguration: config)?.withTintColor(UIColor(red: 0.42, green: 0.45, blue: 0.51, alpha: 1), renderingMode: .alwaysOriginal)
        attachment.bounds = CGRect(x: 0, y: -2, width: 14, height: 14)
        
        let attrString = NSMutableAttributedString(attachment: attachment)
        
        let textAttrs: [NSAttributedString.Key: Any] = [
            .foregroundColor: UIColor(red: 0.42, green: 0.45, blue: 0.51, alpha: 1),
            .font: UIFont.systemFont(ofSize: 13, weight: .regular)
        ]
        
        attrString.append(NSAttributedString(string: " \(timeText)", attributes: textAttrs))
        dateLabel.attributedText = attrString
    }
    
    func configure(location: String,
                   description: String,
                   dateString: String,
                   severity: String,
                   imageUrl: String?) {
        locationLabel.text = location
        locationLabel.font = .systemFont(ofSize: 17, weight: .bold)
        
        descriptionLabel.text = description
        descriptionLabel.font = .systemFont(ofSize: 14, weight: .regular)
        descriptionLabel.textColor = UIColor(red: 0.29, green: 0.33, blue: 0.40, alpha: 1)
        
        formatTimeLabel(timeText: dateString)
        badgeLabel?.text = "\(severity.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()) SEVERITY"
        iconImageView.loadImage(from: imageUrl, placeholder: UIImage(systemName: "doc.text.magnifyingglass"))
        applySeverityColor(severity)
    }
    
    // MARK: - UI Setup
    private func setupCardShadow() {
        cardView.backgroundColor = .systemBackground
        cardView.layer.cornerRadius = 16
        cardView.layer.borderWidth = 0
        cardView.layer.shadowColor = UIColor.black.cgColor
        cardView.layer.shadowOffset = CGSize(width: 0, height: 4)
        cardView.layer.shadowRadius = 8
        cardView.layer.shadowOpacity = 0.05
        cardView.layer.masksToBounds = false
        
        iconImageView.layer.cornerRadius = 12 // Match Project Image radius
        iconImageView.clipsToBounds = true
        iconImageView.contentMode = .scaleAspectFill
        
        iconImageView.translatesAutoresizingMaskIntoConstraints = false
        
        // Disable existing storyboard constraints for height/width if they exist
        if let superview = iconImageView.superview {
            for constraint in superview.constraints {
                if let firstItem = constraint.firstItem as? UIView, firstItem == iconImageView {
                    if constraint.firstAttribute == .width || constraint.firstAttribute == .height {
                        constraint.isActive = false
                    }
                }
            }
        }
        
        NSLayoutConstraint.activate([
            iconImageView.widthAnchor.constraint(equalToConstant: 60),
            iconImageView.heightAnchor.constraint(equalToConstant: 60),
            iconImageView.leadingAnchor.constraint(equalTo: cardView.leadingAnchor, constant: 16),
            iconImageView.topAnchor.constraint(equalTo: cardView.topAnchor, constant: 16)
        ])
    }
    
    // MARK: - Severity Color Logic
    private func applySeverityColor(_ severity: String) {
        let color: UIColor
        switch severity.lowercased() {
        case "critical", "high":
            color = .systemRed
        case "medium":
            color = .systemOrange
        case "low":
            color = .systemGreen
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

