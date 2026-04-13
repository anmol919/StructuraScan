//
//  PDFViewController.swift
//  StructuraScan
//
//  Created by Sagar Midha on 19/12/25.
//

import UIKit
import PDFKit

class PDFViewController: UIViewController {

    var pdfURL: URL!

    override func viewDidLoad() {
        super.viewDidLoad()

        // Hide tab bar when this screen is pushed
        hidesBottomBarWhenPushed = true

        view.backgroundColor = .systemBackground

        let pdfView = PDFView(frame: view.bounds)
        pdfView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        pdfView.autoScales = true
        pdfView.document = PDFDocument(url: pdfURL)

        view.addSubview(pdfView)

        // Add a share button in the nav bar
        let shareButton = UIBarButtonItem(
            image: UIImage(systemName: "square.and.arrow.up"),
            style: .plain,
            target: self,
            action: #selector(sharePDF)
        )
        navigationItem.rightBarButtonItem = shareButton
    }

    @objc private func sharePDF() {
        guard let url = pdfURL else { return }
        let activityVC = UIActivityViewController(activityItems: [url], applicationActivities: nil)
        if let popover = activityVC.popoverPresentationController {
            popover.barButtonItem = navigationItem.rightBarButtonItem
        }
        present(activityVC, animated: true)
    }
}


