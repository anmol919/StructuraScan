//
//  ReportsTableViewCell.swift
//  StructuraScan
//
//  Created by Sagar Midha on 24/11/25.
//


import UIKit


protocol ReportsTableViewCellDelegate: AnyObject {
    func reportsCellDidTapView(reportId: UUID)
    func reportsCellDidTapDownload(reportId: UUID)
}

class ReportsTableViewCell: UITableViewCell {

    // MARK: - IBOutlets (connect these in storyboard)
    @IBOutlet weak var cardView: UIView!
    @IBOutlet weak var iconContainerView: UIView!    // small rounded square behind icon (optional)
    @IBOutlet weak var iconImageView: UIImageView!
    @IBOutlet weak var titleLabel: UILabel!
    @IBOutlet weak var projectLabel: UILabel!
    @IBOutlet weak var separatorView: UIView!
    @IBOutlet weak var dateLabel: UILabel!
    @IBOutlet weak var viewButton: UIButton!
    @IBOutlet weak var downloadButton: UIButton!

    // MARK: - Properties
        weak var delegate: ReportsTableViewCellDelegate?
        private var reportId: UUID?

        // MARK: - Lifecycle
        override func awakeFromNib() {
            super.awakeFromNib()
            applySimpleStyle()
            addButtonTargets()
            setupAppearance()
            //applyShadowToCard()
        }

        override func prepareForReuse() {
            super.prepareForReuse()
            titleLabel.text = nil
            projectLabel.text = nil
            dateLabel.text = nil
            iconImageView.image = nil
            reportId = nil
            delegate = nil
        }

        // MARK: - Simple styling
        private func applySimpleStyle() {
            // Make the table row background transparent so card looks like a card
            backgroundColor = .systemBackground
            contentView.backgroundColor = .systemBackground

            
            // Icon container: light gray rounded square
            iconContainerView.layer.cornerRadius = 8
            iconContainerView.layer.masksToBounds = true
            iconContainerView.backgroundColor = UIColor.systemBackground

            // Icon: template so tint applies
            iconImageView.contentMode = .center
            iconImageView.tintColor = UIColor.label

            // Separator: subtle
            separatorView.backgroundColor = UIColor.systemGray6

            // Labels: simple fonts
            titleLabel.font = UIFont.systemFont(ofSize: 15, weight: .semibold)
            titleLabel.numberOfLines = 2
            titleLabel.lineBreakMode = .byWordWrapping
            projectLabel.font = UIFont.systemFont(ofSize: 14, weight: .regular)
            projectLabel.textColor = UIColor.systemGray

            dateLabel.font = UIFont.systemFont(ofSize: 14, weight: .regular)
            dateLabel.textColor = UIColor.systemGray

            // Buttons: clear text + icon (no color)
            // Make sure the buttons in storyboard are System type so tint & image work
            viewButton.setImage(UIImage(systemName: "eye"), for: .normal)
            viewButton.setTitle(" View", for: .normal)
            viewButton.titleLabel?.font = UIFont.systemFont(ofSize: 14)
            viewButton.tintColor = UIColor.label

            downloadButton.setImage(UIImage(systemName: "arrow.down.to.line.alt"), for: .normal)
            downloadButton.setTitle(" Download", for: .normal)
            downloadButton.titleLabel?.font = UIFont.systemFont(ofSize: 14)
            downloadButton.tintColor = UIColor.label
        }

        private func addButtonTargets() {
            viewButton.addTarget(self, action: #selector(handleViewTapped), for: .touchUpInside)
            downloadButton.addTarget(self, action: #selector(handleDownTapped), for: .touchUpInside)
        }

        // MARK: - Configure
        /// Use the tuple your Datafunctions returns:
        /// (title: String, projectName: String, date: String, fileFormat: FileFormat, id: UUID, shareableLink: String?)
    func configure(with report: Report, project: Project?) {
        let df = Datafunctions.shared

        let projectName = project?.name ?? "Unknown Project"
        titleLabel.text = "\(projectName) – \(report.reportType.rawValue)"
        projectLabel.text = projectName
        dateLabel.text = df.formatDate(report.generatedDate)   // You already have this function for inspections/projects

        switch report.fileFormat {
        case .pdf: iconImageView.image = UIImage(systemName: "doc.text")
        case .excel: iconImageView.image = UIImage(systemName: "tablecells")
        }

        self.reportId = report.id
    }


        private func setupAppearance() {
            cardView.backgroundColor = .systemBackground
            cardView.layer.cornerRadius = 12
            cardView.layer.shadowColor = UIColor.black.cgColor
            cardView.layer.shadowOffset = CGSize(width: 0, height: 1)
            cardView.layer.shadowRadius = 3
            cardView.layer.shadowOpacity = 0.2
            cardView.layer.masksToBounds = false
        }

        
    @IBAction func handleViewTapped(_ sender: UIButton) {
        
        guard let id = reportId else { return }
        delegate?.reportsCellDidTapView(reportId: id)
    }
   
    @IBAction func handleDownTapped(_ sender: UIButton) {
        guard let id = reportId else { return }
        delegate?.reportsCellDidTapDownload(reportId: id)
    }

    func showCustomSkeleton() {
        cardView.showSkeleton()
    }
    
    func hideCustomSkeleton() {
        cardView.hideSkeleton()
    }
}
