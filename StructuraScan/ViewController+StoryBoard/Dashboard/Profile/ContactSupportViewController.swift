//
//  ContactSupportViewController.swift
//  StructuraScan
//

import UIKit
import MessageUI

class ContactSupportViewController: UIViewController {

    // MARK: - Data

    private struct ContactOption {
        let icon: String
        let tintColor: UIColor
        let title: String
        let subtitle: String
    }

    private let options: [ContactOption] = [
        ContactOption(icon: "envelope.fill", tintColor: .systemBlue, title: "Email Support", subtitle: "structurascan.support@gmail.com"),
        ContactOption(icon: "questionmark.circle.fill", tintColor: .systemOrange, title: "FAQ", subtitle: "Frequently asked questions"),
        ContactOption(icon: "star.fill", tintColor: .systemYellow, title: "Rate Us", subtitle: "Review on App Store"),
    ]

    // MARK: - UI

    private lazy var tableView: UITableView = {
        let tv = UITableView(frame: .zero, style: .insetGrouped)
        tv.translatesAutoresizingMaskIntoConstraints = false
        tv.dataSource = self
        tv.delegate = self
        tv.backgroundColor = .systemGroupedBackground
        tv.register(UITableViewCell.self, forCellReuseIdentifier: "ContactCell")
        return tv
    }()

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Contact Support"
        view.backgroundColor = .systemGroupedBackground
        view.addSubview(tableView)
        NSLayoutConstraint.activate([
            tableView.topAnchor.constraint(equalTo: view.topAnchor),
            tableView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            tableView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            tableView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
        ])
    }

    // MARK: - Actions

    private func sendEmail() {
        if MFMailComposeViewController.canSendMail() {
            let mail = MFMailComposeViewController()
            mail.mailComposeDelegate = self
            mail.setToRecipients(["structurascan.support@gmail.com"])
            mail.setSubject("StructuraScan Support Request")
            present(mail, animated: true)
        } else {
            let alert = UIAlertController(
                title: "Email Support",
                message: "Send your query to:\nstructurascan.support@gmail.com",
                preferredStyle: .alert
            )
            alert.addAction(UIAlertAction(title: "Copy Email", style: .default) { _ in
                UIPasteboard.general.string = "structurascan.support@gmail.com"
            })
            alert.addAction(UIAlertAction(title: "OK", style: .cancel))
            present(alert, animated: true)
        }
    }

    private func openFAQ() {
        navigationController?.pushViewController(FAQViewController(), animated: true)
    }

    private func openAppStore() {
        let appStoreLink = "https://apps.apple.com/us/app/structurascan/id6760573988"
        guard let url = URL(string: appStoreLink) else { return }
        UIApplication.shared.open(url, options: [:], completionHandler: nil)
    }
}

// MARK: - UITableViewDataSource & Delegate

extension ContactSupportViewController: UITableViewDataSource, UITableViewDelegate {

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return options.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "ContactCell", for: indexPath)
        let option = options[indexPath.row]

        var config = UIListContentConfiguration.subtitleCell()
        config.text = option.title
        config.textProperties.font = UIFont.systemFont(ofSize: 16, weight: .medium)
        config.secondaryText = option.subtitle
        config.secondaryTextProperties.font = UIFont.systemFont(ofSize: 13)
        config.secondaryTextProperties.color = .secondaryLabel
        config.image = UIImage(systemName: option.icon)
        config.imageProperties.tintColor = option.tintColor
        config.imageToTextPadding = 12
        cell.contentConfiguration = config
        cell.accessoryType = .disclosureIndicator
        return cell
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        switch indexPath.row {
        case 0: sendEmail()
        case 1: openFAQ()
        case 2: openAppStore()
        default: break
        }
    }

    func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat {
        return 64
    }

    func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
        return "We're here to help. Choose how you'd like to reach us."
    }
}

// MARK: - MFMailComposeViewControllerDelegate

extension ContactSupportViewController: MFMailComposeViewControllerDelegate {
    func mailComposeController(_ controller: MFMailComposeViewController, didFinishWith result: MFMailComposeResult, error: Error?) {
        controller.dismiss(animated: true)
    }
}
