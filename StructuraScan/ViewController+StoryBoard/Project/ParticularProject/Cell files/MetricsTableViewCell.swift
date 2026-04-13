//
//  MetricsTableViewCell.swift
//  StructuraScan
//
//  Created by Vasu_SKH on 20/11/25.
//

import UIKit

class MetricsTableViewCell: UITableViewCell {
    
    // MARK: - Outlets
    @IBOutlet weak var totalCracksCountLabel: UILabel!
    @IBOutlet weak var totalCracksTitleLabel: UILabel!
    @IBOutlet weak var crackView: UIView!
    
    @IBOutlet weak var criticalIssuesCountLabel: UILabel!
    @IBOutlet weak var criticalIssuesTitleLabel: UILabel!
    @IBOutlet weak var criticalView: UIView!
    
    @IBOutlet weak var inspectionCountLabel: UILabel!
    @IBOutlet weak var inspectionView: UIView!
    @IBOutlet weak var inspectionsTitleLabel: UILabel!
    
    override func awakeFromNib() {
        super.awakeFromNib()
        setupUI()
    }
    
    
    // MARK: - UI Setup
    private func setupUI() {
        setupCard(view: crackView)
        setupCard(view: criticalView)
        setupCard(view: inspectionView)
        
        totalCracksTitleLabel.text = "Active Cracks"
        criticalIssuesTitleLabel.text = "Critical Cracks"
        inspectionsTitleLabel.text = "Solved Cracks"
    }
    
    
    // MARK: - Card Styling
    private func setupCard(view: UIView) {
        view.layer.cornerRadius = 12
        view.layer.masksToBounds = false
        
        view.backgroundColor = .systemBackground
        
        view.layer.shadowColor = UIColor.black.cgColor
        view.layer.shadowOffset = CGSize(width: 0, height: 1)
        view.layer.shadowOpacity = 0.1
        view.layer.shadowRadius = 6
    }
    
    
    // MARK: - Configure Function
    func configure(totalCracks: Int, criticalIssues: Int, inspections: Int) {
        totalCracksCountLabel.text = "\(totalCracks)"
        criticalIssuesCountLabel.text = "\(criticalIssues)"
        inspectionCountLabel.text = "\(inspections)"
    }
}
