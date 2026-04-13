//
//  ReportTypeTableViewCell.swift
//  StructuraScan
//
//  Created by Sagar Midha on 18/12/25.
//

import UIKit

class ReportTypeTableViewCell: UITableViewCell {

    @IBOutlet weak var container2: UIView!
    @IBOutlet weak var container: UIView!
    
    var onSelect: ((ReportType) -> Void)?
    private var selectedType: ReportType?

    override func awakeFromNib() {
        super.awakeFromNib()
       
        setupContainer(container)
        setupContainer(container2)
        
        let tap1 = UITapGestureRecognizer(target: self, action: #selector(summaryTapped))
        container.addGestureRecognizer(tap1)
        
        let tap2 = UITapGestureRecognizer(target: self, action: #selector(detailedTapped))
        container2.addGestureRecognizer(tap2)
    }
    
    private func setupContainer(_ view: UIView) {
        view.layer.cornerRadius = 12
        view.layer.borderWidth = 1.0
        view.layer.borderColor = UIColor.systemGray4.cgColor
    }

    func configure(selected: ReportType?) {
        self.selectedType = selected
        updateSelectionUI()
    }
    
    @objc private func summaryTapped() {
        selectedType = .summary
        onSelect?(.summary)
        updateSelectionUI()
    }
    
    @objc private func detailedTapped() {
        selectedType = .detailed
        onSelect?(.detailed)
        updateSelectionUI()
    }
    
    private func updateSelectionUI() {
        container.layer.borderColor = (selectedType == .summary) ? UIColor.systemBlue.cgColor : UIColor.systemGray4.cgColor
        container.layer.borderWidth = (selectedType == .summary) ? 2.0 : 1.0
        
        container2.layer.borderColor = (selectedType == .detailed) ? UIColor.systemBlue.cgColor : UIColor.systemGray4.cgColor
        container2.layer.borderWidth = (selectedType == .detailed) ? 2.0 : 1.0
    }
}
