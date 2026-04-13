//
//  SegmentedControlTableViewCell.swift
//  StructuraScan
//
//  Created by Vasu_SKH on 24/11/25.
//

import UIKit

class SegmentedControlTableViewCell: UITableViewCell {

    @IBOutlet weak var segmentedControl: UISegmentedControl!

    var onSegmentChanged: ((Int) -> Void)?

    override func awakeFromNib() {
        super.awakeFromNib()

        segmentedControl.removeAllSegments()
        ["All", "Active", "Pending", "Completed"].enumerated().forEach {
            segmentedControl.insertSegment(withTitle: $1, at: $0, animated: false)
        }

        segmentedControl.selectedSegmentIndex = 0
        segmentedControl.addTarget(self, action: #selector(valueChanged), for: .valueChanged)
        selectionStyle = .none
    }

    @objc func valueChanged() {
        onSegmentChanged?(segmentedControl.selectedSegmentIndex)
    }
}
