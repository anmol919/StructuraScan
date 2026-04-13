//
//  OverviewTableViewCell.swift
//  StructuraScan
//
//  Created by Vasu_SKH on 20/11/25.
//

import UIKit

class OverviewTableViewCell: UITableViewCell {
    

    @IBOutlet weak var containerView: UIView!
    @IBOutlet weak var segmentedControl: UISegmentedControl!
    

    var segmentChangedHandler: ((Int) -> Void)?
    
 
    override func awakeFromNib() {
        super.awakeFromNib()
        setupUI()
    }
    
    private func setupUI() {
        // Configure container view
        containerView.layer.cornerRadius = 12
        containerView.layer.masksToBounds = true
        
        
        // Set text attributes
        segmentedControl.setTitleTextAttributes([
            .foregroundColor: UIColor.secondaryLabel,
            .font: UIFont.systemFont(ofSize: 14, weight: .medium)
        ], for: .normal)
        
        segmentedControl.setTitleTextAttributes([
            .foregroundColor: UIColor.black,
            .font: UIFont.systemFont(ofSize: 14, weight: .semibold)
        ], for: .selected)
        
        // MARK: - Programmatic Segment Titles
        if segmentedControl.numberOfSegments > 2 {
            segmentedControl.removeSegment(at: 0, animated: false)
        }
        segmentedControl.setTitle("Cracks", forSegmentAt: 0)
        segmentedControl.setTitle("Timeline", forSegmentAt: 1)
    }
    
 
    @IBAction func segmentedControlValueChanged(_ sender: UISegmentedControl) {
        segmentChangedHandler?(sender.selectedSegmentIndex)
    }
    

    func configure(selectedIndex: Int, segmentChanged: @escaping (Int) -> Void) {
        segmentedControl.selectedSegmentIndex = selectedIndex
        segmentChangedHandler = segmentChanged
    }
    

}
