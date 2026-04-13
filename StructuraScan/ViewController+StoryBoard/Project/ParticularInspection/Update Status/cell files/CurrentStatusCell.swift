//
//  CurrentStatusCell.swift
//  StructuraScan
//
//  Created by Vasu_SKH on 15/12/25.
//

import UIKit

class CurrentStatusCell: UITableViewCell {

    @IBOutlet weak var statusLabel: UILabel!
    override func awakeFromNib() {
        super.awakeFromNib()
        // Initialization code
    }

    
    func configure(with status: InspectionStatus) {
            statusLabel.text = status.rawValue
        }

}
