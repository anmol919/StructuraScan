//
//  FullScreenImageViewController.swift
//  StructuraScan
//
//  Created by Vasu_SKH on 08/12/25.
//

import UIKit

class FullScreenImageViewController: UIViewController {

    var image: UIImage?

    private let imageView = UIImageView()

    override func viewDidLoad() {
        super.viewDidLoad()

        view.backgroundColor = .black
        setupImageView()

        let tap = UITapGestureRecognizer(target: self,
                                         action: #selector(close))
        view.addGestureRecognizer(tap)
    }


    private func setupImageView() {
        imageView.frame = view.bounds
        imageView.contentMode = .scaleAspectFit
        imageView.image = image
        view.addSubview(imageView)
    }

    @objc private func close() {
        dismiss(animated: true)
    }
}

extension UIView {
    
    var parentViewController: UIViewController? {
        var responder: UIResponder? = self
        
        while responder != nil {
            if let vc = responder as? UIViewController {
                return vc
            }
            responder = responder?.next
        }
        return nil
    }
}
