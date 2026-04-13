//
//  ActionButtonTableViewCell.swift
//  StructuraScan
//

import UIKit

class ActionButtonCell: UITableViewCell {

    @IBOutlet weak var actionButton: UIButton!

    // Closure callback to notify the controller
        var onGenerateTapped: (() -> Void)?

        override func awakeFromNib() {
            super.awakeFromNib()
            setupUI()
            setupActions()
        }

        private func setupUI() {
            backgroundColor = .clear
            contentView.backgroundColor = .clear

            actionButton.layer.cornerRadius = 16
            actionButton.clipsToBounds = true

            actionButton.backgroundColor = UIColor.systemOrange
            actionButton.setTitle(" Generate Report", for: .normal)
            actionButton.setTitleColor(.white, for: .normal)
            actionButton.titleLabel?.font = UIFont.systemFont(ofSize: 16, weight: .semibold)

            actionButton.setImage(UIImage(systemName: "doc.text"), for: .normal)
            actionButton.tintColor = .white
        }

        private func setupActions() {
            actionButton.addTarget(self, action: #selector(didTapGenerate), for: .touchUpInside)
        }

        @objc private func didTapGenerate() {
            onGenerateTapped?()
        }
    }
