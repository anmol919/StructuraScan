//
//  SearchBarTableViewCell.swift
//  StructuraScan
//
//  Created by Vasu_SKH on 24/11/25.
//

import UIKit

class SearchBarTableViewCell: UITableViewCell {

    @IBOutlet weak var searchBar: UISearchBar!

    override func awakeFromNib() {
        super.awakeFromNib()
        searchBar.placeholder = "Search projects..."
        selectionStyle = .none
    }
}
