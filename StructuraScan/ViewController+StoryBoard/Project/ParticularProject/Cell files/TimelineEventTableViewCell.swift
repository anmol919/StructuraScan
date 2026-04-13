//
//  TimelineEventTableViewCell.swift
//  StructuraScan
//
//  Created by Vasu_SKH on 20/11/25.
//



import UIKit

class TimelineEventTableViewCell: UITableViewCell {
    
    private let topDottedLineLayer = CAShapeLayer()
    private let bottomDottedLineLayer = CAShapeLayer()
    
    @IBOutlet weak var containerView: UIView!
    @IBOutlet weak var timelineContainer: UIView!
    @IBOutlet weak var dotView: UIView!
    @IBOutlet weak var verticalLine: UIView!
    @IBOutlet weak var iconImageView: UIImageView!
    @IBOutlet weak var dateLabel: UILabel!
    @IBOutlet weak var timeLabel: UILabel!
    @IBOutlet weak var titleLabel: UILabel!
    
    override func awakeFromNib() {
        super.awakeFromNib()
        setupUI()
        setupLines()
    }
    
    private func setupUI() {
        containerView.layer.cornerRadius = 12
        dotView.layer.cornerRadius = 6
        dotView.layer.masksToBounds = true
        
        // Ensure container views are transparent so they don't cover the dotted lines behind them
        containerView.backgroundColor = .clear
        timelineContainer.backgroundColor = .clear
        
        // Hide original verticalLine so we have full control over custom lines
        verticalLine.isHidden = true
    }
    
    private func setupLines() {
        topDottedLineLayer.strokeColor = UIColor.systemGray4.cgColor
        topDottedLineLayer.lineWidth = 2
        topDottedLineLayer.lineDashPattern = [4, 4] // 4 dots, 4 spaces
        contentView.layer.insertSublayer(topDottedLineLayer, at: 0)

        bottomDottedLineLayer.strokeColor = UIColor.systemGray4.cgColor
        bottomDottedLineLayer.lineWidth = 2
        bottomDottedLineLayer.lineDashPattern = [4, 4]
        contentView.layer.insertSublayer(bottomDottedLineLayer, at: 0)
    }
    
    override func layoutSubviews() {
        super.layoutSubviews()
        
        // Ensure timelineContainer's layout is up to date to convert coordinates accurately
        timelineContainer.layoutIfNeeded()
        
        // Convert the center of dotView to the coordinate system of contentView
        let dotCenterInContentView = timelineContainer.convert(dotView.center, to: contentView)
        
        let topPath = UIBezierPath()
        topPath.move(to: CGPoint(x: dotCenterInContentView.x, y: 0))
        topPath.addLine(to: dotCenterInContentView)
        topDottedLineLayer.path = topPath.cgPath
        
        let bottomPath = UIBezierPath()
        bottomPath.move(to: dotCenterInContentView)
        bottomPath.addLine(to: CGPoint(x: dotCenterInContentView.x, y: contentView.bounds.height))
        bottomDottedLineLayer.path = bottomPath.cgPath
    }
    
    func configure(with event: TimelineEvent, isFirst: Bool, isLast: Bool) {
        titleLabel.text = event.title
        dateLabel.text = event.date
        timeLabel.text = event.time
        
        topDottedLineLayer.isHidden = isFirst
        bottomDottedLineLayer.isHidden = isLast
        
        configureAppearance(for: event.type, isCompleted: event.isCompleted)
    }
    
    private func configureAppearance(for type: TimelineEventType, isCompleted: Bool) {
        
        var icon: String = ""
        var dotColor: UIColor = .systemGray
        
        switch type {
        case .inspection:
            icon = "doc.text.magnifyingglass"
            dotColor = isCompleted ? .systemGreen : .systemOrange
        
        case .inspectionStatus:
        icon = "arrow.triangle.2.circlepath"
        dotColor = isCompleted ? .systemGreen : .systemBlue
            
        case .statusUpdate:
            icon = "arrow.triangle.2.circlepath"
            dotColor = .systemBlue
            
        case .issueIdentified:
            icon = "exclamationmark.triangle.fill"
            dotColor = isCompleted ? .systemGreen : .systemRed
            
        case .completion:
            icon = "checkmark.circle.fill"
            dotColor = .systemGreen
        }
        
        iconImageView.image = UIImage(systemName: icon)
        dotView.backgroundColor = dotColor
        
    }
}
