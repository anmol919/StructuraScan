import UIKit

class ImageCaptureCell: UITableViewCell {

    @IBOutlet weak var capturedImageView: UIImageView!

    override func awakeFromNib() {
        super.awakeFromNib()
        capturedImageView.contentMode = .scaleAspectFill
        capturedImageView.layer.cornerRadius = 12
        capturedImageView.layer.borderWidth = 1
        capturedImageView.layer.borderColor = UIColor.systemGray5.cgColor
        capturedImageView.clipsToBounds = true
    }

    override func prepareForReuse() {
        super.prepareForReuse()
        capturedImageView.image = nil
    }

    func configure(with image: UIImage?) {
        if let img = image {
            capturedImageView.image = img
        } else {
            capturedImageView.image = UIImage(systemName: "camera")
            capturedImageView.tintColor = .secondaryLabel
        }
    }
}
