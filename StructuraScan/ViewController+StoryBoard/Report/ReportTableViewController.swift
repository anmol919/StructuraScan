//
//  ReportTableViewController.swift
//  StructuraScan
//
//  Created by Sagar Midha on 20/11/25.
//

import UIKit
import Supabase

class ReportTableViewController: UITableViewController {

    private var allReports: [Report] = []
    private var filteredReports: [Report] = []
    private var projectsMap: [UUID: Project] = [:] // Map to hold fetched projects from Supabase
   

    private var currentSearchText: String = ""
    private var isDeleting = false
    private var isDataLoaded = false
    private var isSkeletonLoading = false

    // Helper: search mode
    private var isSearching: Bool {
        !currentSearchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    override func viewDidLoad() {
        super.viewDidLoad()

        tableView.keyboardDismissMode = .onDrag
        setupRefreshControl()
        loadReports(showLoading: false)
        setupNotificationObservers()
    }

    private func setupRefreshControl() {
        refreshControl = UIRefreshControl()
        refreshControl?.addTarget(self, action: #selector(handleRefresh), for: .valueChanged)
    }

    @objc private func handleRefresh() {
        loadReports(showLoading: false, forceRefresh: true)
    }

    private func setupNotificationObservers() {
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleReportsUpdated),
            name: NSNotification.Name("ReportsUpdated"),
            object: nil
        )
    }

    @objc private func handleReportsUpdated() {
        guard !isDeleting else { return }
        loadReports(forceRefresh: true)
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        loadReports(forceRefresh: false)
        tableView.reloadData()
        
        let appearance = UINavigationBarAppearance()
        appearance.configureWithDefaultBackground()
        
        appearance.titleTextAttributes = [
            .foregroundColor: UIColor.label,
            .font: UIFont.systemFont(ofSize: 17, weight: .bold)
        ]
        appearance.largeTitleTextAttributes = [
            .foregroundColor: UIColor.label,
            .font: UIFont.systemFont(ofSize: 38, weight: .bold)
        ]
        
        navigationController?.navigationBar.standardAppearance = appearance
        navigationController?.navigationBar.scrollEdgeAppearance = appearance
        navigationController?.navigationBar.compactAppearance = appearance
        navigationController?.navigationBar.prefersLargeTitles = true
    }
    
    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        
        let appearance = UINavigationBarAppearance()
        appearance.configureWithDefaultBackground()
        
        navigationController?.navigationBar.standardAppearance = appearance
        navigationController?.navigationBar.scrollEdgeAppearance = appearance
        navigationController?.navigationBar.compactAppearance = appearance
    }

    // MARK: - Load Data
    private func loadReports(showLoading: Bool = false, forceRefresh: Bool = false) {
        if !isDataLoaded {
            self.isSkeletonLoading = true
            self.tableView.reloadData()
        } else {
            // Show linear loader for all refreshes (including pull-to-refresh and auto-updates)
            self.showLinearLoader()
        }
        
        Task {
            do {
                let result = try await DataService.shared.fetchReportsWithProjects(forceRefresh: forceRefresh)
                
                DispatchQueue.main.async { [weak self] in
                    guard let self = self else { return }
                    self.allReports = result.reports
                    self.projectsMap = result.projectsMap
                    if !self.isDataLoaded {
                        self.isDataLoaded = true
                        self.isSkeletonLoading = false
                    }
                    self.applyFilters()
                    self.refreshControl?.endRefreshing()
                    self.hideLinearLoader()
                }
            } catch {
                print("Error loading reports: \(error)")
                DispatchQueue.main.async { [weak self] in
                    guard let self = self else { return }
                    self.hideLoader()
                    self.refreshControl?.endRefreshing()
                    self.hideLinearLoader()
                }
            }
        }
    }
    
    // MARK: - Filtering
    // MARK: - Filtering
    private func updateFilteredDataSource() {
        let text = currentSearchText.lowercased().trimmingCharacters(in: .whitespaces)

        if text.isEmpty {
            filteredReports = allReports
        } else {
            filteredReports = allReports.filter { report in
                let project = self.projectsMap[report.projectID]
                let projectName = project?.name.lowercased() ?? "unknown project"
                let title = "\(projectName) - \(report.reportType.rawValue) report".lowercased()

                return title.contains(text) || projectName.contains(text)
            }
        }
        
        if filteredReports.isEmpty {
            // No backgroundView needed anymore
        }
    }

    private func applyFilters() {
        updateFilteredDataSource()
        
        updateHeaderStats()
        
        UIView.performWithoutAnimation {
            tableView.beginUpdates()
            // Only reload the relevant sections to avoid killing the keyboard focus in section 0
            let sectionsToReload = IndexSet(integersIn: 1...2)
            tableView.reloadSections(sectionsToReload, with: .none)
            tableView.endUpdates()
        }
    }

    private func updateHeaderStats() {
        let reports = allReports // Use the already fetched reports
        let total = reports.count
        
        // Calculate this month
        let calendar = Calendar.current
        let now = Date()
        let monthReports = reports.filter { calendar.isDate($0.generatedDate, equalTo: now, toGranularity: .month) }
        let monthCount = monthReports.count
        
        let downloads = reports.reduce(0) { $0 + ($1.downloadCount ?? 0) }
        
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            if let headerCell = self.tableView.cellForRow(at: IndexPath(row: 0, section: 0)) as? HeaderCell {
                headerCell.setStatsHidden(self.isSearching)
                headerCell.configure(total: total, month: monthCount, downloads: downloads)
            }
        }
    }

    private func report(for id: UUID) -> Report? {
        return allReports.first { $0.id == id }
    }
    private func showAlert(title: String, message: String) {
        let alert = UIAlertController(title: title,
                                      message: message,
                                      preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        present(alert, animated: true)
    }

    // MARK: - Sections
    override func numberOfSections(in tableView: UITableView) -> Int {
        return 3 // Always return 3
    }

    override func tableView(_ tableView: UITableView,
                            numberOfRowsInSection section: Int) -> Int {

        switch section {
        case 0: return 1   // Header
        case 1: return isSearching ? 0 : 1   // Action button
        case 2:
            if isSkeletonLoading { return 5 }
            // Return 1 row if empty to show the "No report found" message
            return filteredReports.isEmpty ? 1 : filteredReports.count
        default: return 0
        }
    }

    // MARK: - Cells
    override func tableView(_ tableView: UITableView,
                            cellForRowAt indexPath: IndexPath)
    -> UITableViewCell {

        switch indexPath.section {
        case 0:
            let cell = tableView.dequeueReusableCell(withIdentifier: "HeaderCell", for: indexPath) as! HeaderCell
            cell.configure(total: allReports.count, month: 0, downloads: 0)
            updateHeaderStats()
            cell.searchBar.delegate = self
            cell.searchBar.text = currentSearchText
            cell.setStatsHidden(isSearching)
            return cell

        case 1:
            let cell = tableView.dequeueReusableCell(withIdentifier: "ActionCell", for: indexPath) as! ActionButtonCell
            cell.onGenerateTapped = { [weak self] in
                guard let self = self else { return }
                
                if AuthService.shared.isGuestUser {
                    GuestAccessManager.shared.showGuestAccessAlert(on: self)
                    return
                }
                
                // Trigger AI consent before opening the form
                AIPrivacyConsentManager.shared.presentConsentIfNeeded(for: .reportGeneration, from: self) { [weak self] agreed in
                    guard agreed else { return }
                    self?.performSegue(withIdentifier: "goToGenerateReport", sender: nil)
                }
            }
            return cell

        case 2:
            if isSkeletonLoading {
                let cell = tableView.dequeueReusableCell(withIdentifier: "ReportData", for: indexPath) as! ReportsTableViewCell
                cell.showCustomSkeleton()
                return cell
            }
            
            if filteredReports.isEmpty {
                let emptyCell = UITableViewCell(style: .default, reuseIdentifier: "EmptyReportCell")
                emptyCell.selectionStyle = .none
                emptyCell.backgroundColor = .clear

                // Build rich empty state view
                let iconCircle = UIView()
                iconCircle.backgroundColor = UIColor(red: 1.0, green: 0.55, blue: 0.15, alpha: 0.12)
                iconCircle.layer.cornerRadius = 45
                iconCircle.translatesAutoresizingMaskIntoConstraints = false

                let iconView = UIImageView(image: UIImage(systemName: "doc.text.magnifyingglass"))
                iconView.tintColor = UIColor(red: 1.0, green: 0.55, blue: 0.15, alpha: 1.0)
                iconView.contentMode = .scaleAspectFit
                iconView.translatesAutoresizingMaskIntoConstraints = false

                let titleLabel = UILabel()
                titleLabel.text = "No Reports Yet"
                titleLabel.font = UIFont.systemFont(ofSize: 20, weight: .bold)
                titleLabel.textColor = .label
                titleLabel.textAlignment = .center
                titleLabel.translatesAutoresizingMaskIntoConstraints = false

                let subtitleLabel = UILabel()
                subtitleLabel.text = "Tap 'Generate Report' to create\nyour first inspection report."
                subtitleLabel.font = UIFont.systemFont(ofSize: 14, weight: .regular)
                subtitleLabel.textColor = .secondaryLabel
                subtitleLabel.textAlignment = .center
                subtitleLabel.numberOfLines = 2
                subtitleLabel.translatesAutoresizingMaskIntoConstraints = false

                iconCircle.addSubview(iconView)
                emptyCell.contentView.addSubview(iconCircle)
                emptyCell.contentView.addSubview(titleLabel)
                emptyCell.contentView.addSubview(subtitleLabel)

                NSLayoutConstraint.activate([
                    iconCircle.centerXAnchor.constraint(equalTo: emptyCell.contentView.centerXAnchor),
                    iconCircle.topAnchor.constraint(equalTo: emptyCell.contentView.topAnchor, constant: 30),
                    iconCircle.widthAnchor.constraint(equalToConstant: 90),
                    iconCircle.heightAnchor.constraint(equalToConstant: 90),

                    iconView.centerXAnchor.constraint(equalTo: iconCircle.centerXAnchor),
                    iconView.centerYAnchor.constraint(equalTo: iconCircle.centerYAnchor),
                    iconView.widthAnchor.constraint(equalToConstant: 42),
                    iconView.heightAnchor.constraint(equalToConstant: 42),

                    titleLabel.topAnchor.constraint(equalTo: iconCircle.bottomAnchor, constant: 16),
                    titleLabel.leadingAnchor.constraint(equalTo: emptyCell.contentView.leadingAnchor, constant: 32),
                    titleLabel.trailingAnchor.constraint(equalTo: emptyCell.contentView.trailingAnchor, constant: -32),

                    subtitleLabel.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 8),
                    subtitleLabel.leadingAnchor.constraint(equalTo: emptyCell.contentView.leadingAnchor, constant: 32),
                    subtitleLabel.trailingAnchor.constraint(equalTo: emptyCell.contentView.trailingAnchor, constant: -32),
                ])

                return emptyCell
            }
            
            let cell = tableView.dequeueReusableCell(withIdentifier: "ReportData", for: indexPath) as! ReportsTableViewCell
            cell.hideCustomSkeleton()

            let report = filteredReports[indexPath.row]
            let project = projectsMap[report.projectID]

            cell.configure(with: report, project: project)
            cell.delegate = self
            
            return cell

        default:
            return UITableViewCell()
        }
    }

    // MARK: - Editing / Deleting
    override func tableView(_ tableView: UITableView, canEditRowAt indexPath: IndexPath) -> Bool {
        // Allow deletion only in the reports list section (Section 2) if it's not empty
        return indexPath.section == 2 && !filteredReports.isEmpty
    }

    override func tableView(_ tableView: UITableView, trailingSwipeActionsConfigurationForRowAt indexPath: IndexPath) -> UISwipeActionsConfiguration? {
        guard !isSkeletonLoading else { return nil }
        
        if indexPath.section == 2 {
            let deleteAction = UIContextualAction(style: .destructive, title: "Delete") { [weak self] (action, view, completionHandler) in
                guard let self = self else { return }
                
                let reportToDelete = self.filteredReports[indexPath.row]
                self.confirmDeleteReport(reportToDelete, at: indexPath, completionHandler: completionHandler)
            }
            deleteAction.image = UIImage(systemName: "trash")
            deleteAction.backgroundColor = .systemRed

            return UISwipeActionsConfiguration(actions: [deleteAction])
        }
        return nil
    }

    private func confirmDeleteReport(_ report: Report, at indexPath: IndexPath, completionHandler: @escaping (Bool) -> Void) {
        let alert = UIAlertController(
            title: "Delete Report",
            message: "Are you sure you want to delete this report? This action cannot be undone.",
            preferredStyle: .alert
        )
        
        let cancelAction = UIAlertAction(title: "Cancel", style: .default) { _ in
            completionHandler(false)
        }
        
        let deleteAction = UIAlertAction(title: "Delete", style: .destructive) { [weak self] _ in
            self?.performDeleteReport(report, at: indexPath, completionHandler: completionHandler)
        }
        
        alert.addAction(cancelAction)
        alert.addAction(deleteAction)
        
        present(alert, animated: true)
    }

    private func performDeleteReport(_ report: Report, at indexPath: IndexPath, completionHandler: @escaping (Bool) -> Void) {
        self.isDeleting = true
        self.showLoader()
        
        Task {
            do {
                try await DataService.shared.deleteReport(reportId: report.id)
                
                if let index = self.allReports.firstIndex(where: { $0.id == report.id }) {
                    self.allReports.remove(at: index)
                }
                
                await MainActor.run {
                    self.hideLoader()
                    let wasEmpty = self.allReports.isEmpty
                    self.updateFilteredDataSource()
                    
                    if self.filteredReports.isEmpty {
                        // If reaching empty state, reload the section to show the empty row safely
                        self.tableView.reloadSections(IndexSet(integer: 2), with: .fade)
                    } else {
                        self.tableView.deleteRows(at: [indexPath], with: .fade)
                    }
                    
                    self.updateHeaderStats()
                    self.isDeleting = false
                    completionHandler(true)
                }
            } catch {
                await MainActor.run {
                    self.hideLoader()
                    self.showAlert(title: "Error", message: "Could not delete report: \(error.localizedDescription)")
                    self.isDeleting = false
                    completionHandler(false)
                }
            }
        }
    }

    // MARK: - Heights
    override func tableView(_ tableView: UITableView,
                            heightForRowAt indexPath: IndexPath) -> CGFloat {

        switch indexPath.section {
        case 0: return isSearching ? 60 : 240
        case 1: return 80
        case 2: 
            if isSkeletonLoading {
                return 150
            }
            return filteredReports.isEmpty ? 260 : 162
        default:
            return UITableView.automaticDimension
        }
    }
    private func generatePDFIfNeeded(for report: Report) async -> URL? {
        guard let project = projectsMap[report.projectID] else { return nil }
            
        // Construct the safe file name
        let safeName = project.name.replacingOccurrences(of: "/", with: "-").replacingOccurrences(of: "\\", with: "-")
        let fileName = "\(safeName) - \(report.reportType.rawValue).pdf"

        let documentsURL = FileManager.default.urls(
            for: .documentDirectory,
            in: .userDomainMask
        ).first!

        let fileURL = documentsURL.appendingPathComponent(fileName)

        if FileManager.default.fileExists(atPath: fileURL.path) {
            return fileURL
        }

        // Fetch required data for regeneration
        let inspections = try? await DataService.shared.fetchInspections(for: report.projectID)
        
        var inspectorName = "Unknown Inspector"
        
        if let currentUser = try? await AuthService.shared.getCurrentUser(),
           let profile = try? await DataService.shared.fetchUserProfile(userId: currentUser.id) {
            inspectorName = "\(profile.firstName) \(profile.lastName)"
        }

        return await PDFGenerator.generateReportPDF(
            report: report,
            project: project,
            inspectorName: inspectorName,
            inspections: inspections ?? []
        )
    }


}

// MARK: - Cell Delegate
extension ReportTableViewController: ReportsTableViewCellDelegate {

    func reportsCellDidTapView(reportId: UUID) {
        guard let report = report(for: reportId) else { return }
        
        self.showLoader()
        Task {
            if let pdfURL = await generatePDFIfNeeded(for: report) {
                await MainActor.run {
                    self.hideLoader()
                    let pdfVC = PDFViewController()
                    pdfVC.pdfURL = pdfURL
                    let projectName = projectsMap[report.projectID]?.name ?? "Unknown Project"
                    pdfVC.title = "\(projectName) – \(report.reportType.rawValue)"
                    pdfVC.hidesBottomBarWhenPushed = true
                    navigationController?.pushViewController(pdfVC, animated: true)
                }
            } else {
                await MainActor.run {
                    self.hideLoader()
                    showAlert(title: "Error", message: "Unable to generate PDF.")
                }
            }
        }
    }


    func reportsCellDidTapDownload(reportId: UUID) {
        guard let report = report(for: reportId) else { return }
        
        self.showLoader()
        Task {
            if let pdfURL = await generatePDFIfNeeded(for: report) {
                await MainActor.run {
                    self.hideLoader()
                    // Present Share Sheet / Activity View Controller
                    let activityVC = UIActivityViewController(activityItems: [pdfURL], applicationActivities: nil)
                    
                    activityVC.completionWithItemsHandler = { [weak self] (activityType, completed, returnedItems, error) in
                        if completed {
                            // Show success alert
                            let successAlert = UIAlertController(title: "Success", message: "Report saved successfully!", preferredStyle: .alert)
                            successAlert.addAction(UIAlertAction(title: "OK", style: .default, handler: { _ in
                                // Increment download count after user acknowledges success
                                Task {
                                    try? await DataService.shared.incrementDownloadCount(reportId: reportId)
                                    // Update locally to reflect in the header stats immediately
                                    if let index = self?.allReports.firstIndex(where: { $0.id == reportId }) {
                                        self?.allReports[index].downloadCount = (self?.allReports[index].downloadCount ?? 0) + 1
                                        DispatchQueue.main.async {
                                            self?.updateHeaderStats()
                                        }
                                    }
                                }
                            }))
                            self?.present(successAlert, animated: true)
                        }
                    }
                    
                    // iPad support for popover
                    if let popoverController = activityVC.popoverPresentationController {
                        if let index = filteredReports.firstIndex(where: { $0.id == reportId }) {
                            let section = 2
                            let indexPath = IndexPath(row: index, section: section)
                            if let cell = tableView.cellForRow(at: indexPath) {
                                popoverController.sourceView = cell
                                popoverController.sourceRect = cell.bounds
                            }
                        }
                    }
                    present(activityVC, animated: true)
                }
            } else {
                await MainActor.run {
                    self.hideLoader()
                    showAlert(title: "Error", message: "Unable to save PDF.")
                }
            }
        }
    }

}


// MARK: - SearchBar
extension ReportTableViewController: UISearchBarDelegate {

    func searchBar(_ searchBar: UISearchBar, textDidChange text: String) {
        currentSearchText = text
        applyFilters()
    }

    func searchBarSearchButtonClicked(_ searchBar: UISearchBar) {
        searchBar.resignFirstResponder()
    }
}


