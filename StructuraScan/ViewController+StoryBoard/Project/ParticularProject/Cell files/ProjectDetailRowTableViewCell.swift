//
//  ProjectDetailRowTableViewCell.swift
//  StructuraScan
//
//  Created by Vasu_SKH on 20/11/25.
//

import UIKit

class ProjectDetailRowTableViewCell: UITableViewCell {
    
    // MARK: - Outlets
    @IBOutlet weak var containerView: UIView!
    
    @IBOutlet weak var startDateTitleLabel: UILabel!
    @IBOutlet weak var startDateValueLabel: UILabel!
    
    @IBOutlet weak var completionTitleLabel: UILabel!
    @IBOutlet weak var completionValueLabel: UILabel!
    
    @IBOutlet weak var managerTitleLabel: UILabel!
    @IBOutlet weak var managerValueLabel: UILabel!
    
    
    // MARK: - Lifecycle
        override func awakeFromNib() {
            super.awakeFromNib()
            setupUI()
        }
        
        
    // MARK: - UI Setup
    private func setupUI() {

        containerView.layer.cornerRadius = 14
        containerView.layer.shadowColor = UIColor.black.cgColor
        containerView.layer.shadowOffset = CGSize(width: 0, height: 1)
        containerView.layer.shadowOpacity = 0.15
        containerView.layer.shadowRadius = 6
        containerView.layer.masksToBounds = false
        
        
        
        
        
        // Static titles
        startDateTitleLabel.text = "Start Date:"
        completionTitleLabel.text = "Expected Completion:"
        managerTitleLabel.text = "Project Manager:"
    }
    
    
 
    func configure(with project: Project) {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        
        startDateValueLabel.text = formatter.string(from: project.startDate)
        completionValueLabel.text = formatter.string(from: project.expectedCompletionDate)
        managerValueLabel.text = project.projectManager
    }
}
