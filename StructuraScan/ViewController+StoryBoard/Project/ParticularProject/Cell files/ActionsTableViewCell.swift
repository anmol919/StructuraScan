//
//  ActionsTableViewCell.swift
//  StructuraScan
//
//  Created by Vasu_SKH on 20/11/25.
//

import UIKit

class ActionsTableViewCell: UITableViewCell {
    
    // MARK: - Outlets
    @IBOutlet weak var containerView: UIView!
    @IBOutlet weak var newInspectionButton: UIButton!
    @IBOutlet weak var generateReportButton: UIButton!
    

    var onNewInspectionTapped: (() -> Void)?
    var onGenerateReportTapped: (() -> Void)?
    

    override func awakeFromNib() {
        super.awakeFromNib()
        setupUI()
    }
    
    private func setupUI() {
        
        // Container View Styling
        containerView.backgroundColor = .systemBackground
        containerView.layer.cornerRadius = 12
        containerView.layer.masksToBounds = false
        
        // Soft shadow for modern card UI
        containerView.layer.shadowColor = UIColor.black.cgColor
        containerView.layer.shadowOffset = CGSize(width: 0, height: 1)
        containerView.layer.shadowOpacity = 0.15
        containerView.layer.shadowRadius = 6
        
        setupButtons()
    }
    
    private func setupButtons() {
        // MARK: - New Inspection Button
        newInspectionButton.setTitle("New Scan", for: .normal)
        newInspectionButton.setImage(UIImage(systemName: "camera.fill"), for: .normal)
        newInspectionButton.titleLabel?.font = .systemFont(ofSize: 15, weight: .semibold)
        newInspectionButton.backgroundColor = .systemOrange
        newInspectionButton.setTitleColor(.white, for: .normal)
        newInspectionButton.tintColor = .white
        
        // MARK: - Generate Report Button
        generateReportButton.layer.cornerRadius = 8
        generateReportButton.layer.masksToBounds = true
        
        generateReportButton.setTitle("Generate Report", for: .normal)
        generateReportButton.setImage(UIImage(systemName: "doc.text.fill"), for: .normal)
        generateReportButton.titleLabel?.font = .systemFont(ofSize: 15, weight: .semibold)
        generateReportButton.backgroundColor = .systemOrange
        generateReportButton.setTitleColor(.white, for: .normal)
        generateReportButton.tintColor = .white
        
        generateReportButton.layer.borderWidth = 0

    }
    

    @IBAction func newInspectionButtonTapped(_ sender: UIButton) {
        onNewInspectionTapped?()
      
    }
    
    @IBAction func generateReportButtonTapped(_ sender: UIButton) {
        onGenerateReportTapped?()
    }
    

    func configure(onNewInspection: @escaping () -> Void,
                   onGenerateReport: @escaping () -> Void) {
        
        self.onNewInspectionTapped = onNewInspection
        self.onGenerateReportTapped = onGenerateReport
    }
    
}
