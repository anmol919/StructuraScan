//
//  MediaImageCell.swift
//  StructuraScan
//
//  Created by Vasu_SKH on 08/12/25.
//

import UIKit

class MediaImageCell: UICollectionViewCell {

    @IBOutlet weak var imageView: UIImageView!

    override func awakeFromNib() {
        super.awakeFromNib()

        imageView.layer.cornerRadius = 12
        
    }
}
