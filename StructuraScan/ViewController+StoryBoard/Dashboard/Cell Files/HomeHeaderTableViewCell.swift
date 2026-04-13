//
//  HeaderTableViewCell.swift
//  StructuraScan
//
//  Created by AARYUSHI on 25/11/25.
//

import UIKit

class HomeHeaderTableViewCell: UITableViewCell {
    @IBOutlet weak var cardView: UIView!
    @IBOutlet weak var titleLabel: UILabel!
    @IBOutlet weak var subtitleLabel: UILabel!
    @IBOutlet weak var startButton: UIButton!

    // Gradient layer reference so we can reuse/avoid duplicates on reuse
    private var gradientLayer: CAGradientLayer?

    override func awakeFromNib() {
        super.awakeFromNib()
        selectionStyle = .none
        configureAppearance()
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        // Ensure gradient covers the current bounds
        gradientLayer?.frame = cardView.bounds
    }

    override func prepareForReuse() {
        super.prepareForReuse()
        // Optional: Reset if needed, but since we update in layoutSubviews, 
        // we can just keep it.
    }

    private func configureAppearance() {
        cardView.backgroundColor = .clear // Ensure background is clear so gradient shows
        cardView.layer.masksToBounds = false
        cardView.layer.shadowColor = UIColor.black.withAlphaComponent(0.12).cgColor
        cardView.layer.shadowOffset = CGSize(width: 0, height: 6)
        cardView.layer.shadowOpacity = 0.12
        cardView.layer.shadowRadius = 10

        titleLabel.adjustsFontForContentSizeCategory = true
        subtitleLabel.adjustsFontForContentSizeCategory = true

        startButton.clipsToBounds = true
        startButton.titleLabel?.font = UIFont.systemFont(ofSize: 15, weight: .semibold)
        startButton.contentEdgeInsets = UIEdgeInsets(top: 8, left: 12, bottom: 8, right: 12)

        configureGradient()
    }

    private func configureGradient() {
        if gradientLayer == nil {
            let g = CAGradientLayer()
            // Example orange gradient
            g.colors = [
                UIColor(red: 0.96, green: 0.42, blue: 0.12, alpha: 1.0).cgColor,
                UIColor(red: 0.94, green: 0.28, blue: 0.08, alpha: 1.0).cgColor
            ]
            g.startPoint = CGPoint(x: 0, y: 0)
            g.endPoint = CGPoint(x: 1, y: 1)
            g.cornerRadius = 12 // Match Storyboard corner radius
            cardView.layer.insertSublayer(g, at: 0)
            gradientLayer = g
        }
        gradientLayer?.frame = cardView.bounds
    }

    // Call this to set texts and optionally images
    func configure(title: String, subtitle: String, buttonTitle: String) {
        titleLabel.text = title
        subtitleLabel.text = subtitle
        startButton.setTitle(buttonTitle, for: .normal)
    }
}
