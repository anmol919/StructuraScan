//
//  FAQViewController.swift
//  StructuraScan
//

import UIKit

class FAQViewController: UIViewController {

    // MARK: - Data

    private struct FAQItem {
        let question: String
        let answer: String
        var isExpanded: Bool = false
    }

    private var faqItems: [FAQItem] = [
        FAQItem(
            question: "What is StructuraScan?",
            answer: "StructuraScan is a mobile application designed for engineers and inspectors to perform building inspections. It helps you capture defects, document findings with photos, and generate professional PDF reports."
        ),
        FAQItem(
            question: "How do I create a new inspection?",
            answer: "From the Dashboard, tap 'Start Scanning' or navigate to a project and add a new inspection. You can capture photos, mark defect types, set severity levels, and add notes."
        ),
        FAQItem(
            question: "Can I generate reports?",
            answer: "Yes! Navigate to the Reports tab to generate PDF reports. You can select a date range and the report will include all inspection data with photos and details."
        ),
        FAQItem(
            question: "How do I change my password?",
            answer: "Go to Profile > Change Password. Enter your current password, then your new password, and confirm it. Your password must be at least 6 characters long."
        ),
        FAQItem(
            question: "Is my data secure?",
            answer: "Yes. All data is encrypted in transit and stored securely using Supabase cloud infrastructure. Your data is only accessible through your authenticated account."
        ),
        FAQItem(
            question: "Can I edit my profile?",
            answer: "Yes. Go to Profile and tap 'Edit Profile'. You can update your name, phone number, and profile picture. Your email address cannot be changed."
        ),
        FAQItem(
            question: "How do I contact support?",
            answer: "Go to Profile > Contact Support. You can email us at structurascan.support@gmail.com with any questions or issues."
        ),
    ]

    // MARK: - UI

    private lazy var tableView: UITableView = {
        let tv = UITableView(frame: .zero, style: .insetGrouped)
        tv.translatesAutoresizingMaskIntoConstraints = false
        tv.dataSource = self
        tv.delegate = self
        tv.backgroundColor = .systemGroupedBackground
        tv.register(UITableViewCell.self, forCellReuseIdentifier: "FAQCell")
        tv.estimatedRowHeight = 60
        tv.rowHeight = UITableView.automaticDimension
        return tv
    }()

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "FAQ"
        view.backgroundColor = .systemGroupedBackground
        view.addSubview(tableView)
        NSLayoutConstraint.activate([
            tableView.topAnchor.constraint(equalTo: view.topAnchor),
            tableView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            tableView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            tableView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
        ])
    }
}

// MARK: - UITableViewDataSource & Delegate

extension FAQViewController: UITableViewDataSource, UITableViewDelegate {

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return faqItems.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "FAQCell", for: indexPath)
        let item = faqItems[indexPath.row]

        var config = UIListContentConfiguration.subtitleCell()
        config.text = item.question
        config.textProperties.font = UIFont.systemFont(ofSize: 16, weight: .medium)
        config.textProperties.numberOfLines = 0

        if item.isExpanded {
            config.secondaryText = item.answer
            config.secondaryTextProperties.font = UIFont.systemFont(ofSize: 14)
            config.secondaryTextProperties.color = .secondaryLabel
            config.secondaryTextProperties.numberOfLines = 0
            config.textToSecondaryTextVerticalPadding = 8
        } else {
            config.secondaryText = nil
        }

        let chevronImage = item.isExpanded ? "chevron.up" : "chevron.down"
        cell.accessoryView = UIImageView(image: UIImage(systemName: chevronImage)?.withTintColor(.secondaryLabel, renderingMode: .alwaysOriginal))

        cell.contentConfiguration = config
        cell.selectionStyle = .none
        return cell
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        faqItems[indexPath.row].isExpanded.toggle()
        tableView.reloadRows(at: [indexPath], with: .automatic)
    }
}
