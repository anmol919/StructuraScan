//
//  NotificationsHeaderCell.swift
//  StructuraScan
//
//  Created by Vasu_SKH on 26/11/25.
//

import UIKit

class NotificationsHeaderCell: UITableViewCell {

    @IBOutlet weak var segmentedControl: UISegmentedControl!
    

    override func awakeFromNib() {
        super.awakeFromNib()
        setupUI()
    }

    private func setupUI() {
        
        segmentedControl.setTitleTextAttributes(
            [ .font : UIFont.systemFont(ofSize: 14, weight: .medium) ],
            for: .normal
        )

        segmentedControl.selectedSegmentIndex = 0
        segmentedControl.layer.cornerRadius = 10
        segmentedControl.clipsToBounds = true
    }

    func updateUnreadCount(_ unread: Int) {
        
        segmentedControl.setTitle("All", forSegmentAt: 0)
        segmentedControl.setTitle("Unread (\(unread))", forSegmentAt: 1)
    }
}
