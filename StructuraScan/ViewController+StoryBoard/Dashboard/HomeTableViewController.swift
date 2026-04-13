//
//  HomeTableViewController.swift
//  StructuraScan
//

import UIKit
import Supabase
import AVFoundation

class HomeTableViewController: UITableViewController, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
    
    // Cached Data
    private var activeIssues: [Inspection] = []
    private var recentProjects: [Project] = []
    private var recentScans: [Inspection] = []
    private var allProjects: [Project] = []
    private var inspectionsByProject: [UUID: [Inspection]] = [:]
    
    private var capturedImageFromCamera: UIImage?

    private var activeProjectsCount = 0
    private var totalDefectsCount = 0
    private var criticalIssuesCount = 0
    
    private var isSkeletonLoading = false

    override func viewDidLoad() {
        super.viewDidLoad()
        
        NotificationCenter.default.addObserver(self, selector: #selector(dataDidChange), name: NSNotification.Name("DataDidChange"), object: nil)
        
        // Configure large titles immediately so it doesn't wait for viewWillAppear
        navigationItem.largeTitleDisplayMode = .always
        navigationController?.navigationBar.prefersLargeTitles = true
        
        // Eliminate the unwanted gap between navigation title and first card on large devices
        if #available(iOS 15.0, *) {
            tableView.sectionHeaderTopPadding = 0
        }
        tableView.tableHeaderView = UIView(frame: CGRect(x: 0, y: 0, width: 0, height: CGFloat.leastNormalMagnitude))
        tableView.contentInsetAdjustmentBehavior = .automatic
        
        //  Instant Local Load
        if let cached = DataService.shared.getCachedDashboardData() {
            populateData(with: cached)
        }
        
        fetchDashboardData()
        setupRefreshControl()
        tableView.keyboardDismissMode = .onDrag
    }
    
    private func setupRefreshControl() {
        refreshControl = UIRefreshControl()
        refreshControl?.addTarget(self, action: #selector(handleRefresh), for: .valueChanged)
    }
    
    @objc private func handleRefresh() {
        fetchDashboardData(forceRefresh: true)
    }
    
    @objc private func dataDidChange() {
        fetchDashboardData(forceRefresh: true)
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        fetchDashboardData(forceRefresh: false)
        
        // Configure navigation bar appearance
        let largeAppearance = UINavigationBarAppearance()
        largeAppearance.configureWithTransparentBackground()
        largeAppearance.shadowColor = .clear
        largeAppearance.largeTitleTextAttributes = [
            .foregroundColor: UIColor.label,
            .font: UIFont.systemFont(ofSize: 38, weight: .bold)
        ]
        
        let standardAppearance = UINavigationBarAppearance()
        standardAppearance.configureWithDefaultBackground()
        standardAppearance.titleTextAttributes = [
            .foregroundColor: UIColor.label,
            .font: UIFont.systemFont(ofSize: 18, weight: .bold)
        ]
        
        navigationItem.largeTitleDisplayMode = .always
        navigationController?.navigationBar.prefersLargeTitles = true
        
        navigationController?.navigationBar.scrollEdgeAppearance = largeAppearance
        navigationController?.navigationBar.standardAppearance = standardAppearance
        navigationController?.navigationBar.compactAppearance = standardAppearance
    }
    
    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        
        // Restore default navigation bar appearance for other screens
        let appearance = UINavigationBarAppearance()
        appearance.configureWithDefaultBackground()
        
        navigationController?.navigationBar.standardAppearance = appearance
        navigationController?.navigationBar.scrollEdgeAppearance = appearance
        navigationController?.navigationBar.compactAppearance = appearance
    }
    
    private func populateData(with data: DashboardData) {
        var grouped: [UUID: [Inspection]] = [:]
        for inspection in data.allInspections {
            grouped[inspection.projectID, default: []].append(inspection)
        }
        
        self.activeProjectsCount = data.activeProjectsCount
        self.totalDefectsCount = data.totalDefectsCount
        self.criticalIssuesCount = data.criticalIssuesCount
        self.activeIssues = data.activeIssues
        self.recentProjects = data.recentProjects
        self.recentScans = data.recentScans
        self.allProjects = data.allProjects
        self.inspectionsByProject = grouped
        self.inspectionsByProject = grouped
        self.isSkeletonLoading = false
        self.tableView.reloadData()
    }
    
    private func fetchDashboardData(forceRefresh: Bool = false) {
        let isInitialLoad = activeProjectsCount == 0 && totalDefectsCount == 0
        
        // Only show loader if we have NO data to show yet
        if isInitialLoad {
            self.isSkeletonLoading = true
            self.tableView.reloadData()
        } else if !forceRefresh {
            self.showLinearLoader()
        }
        
        Task {
            do {
                let data = try await DataService.shared.fetchDashboardData(forceRefresh: forceRefresh)
                
                await MainActor.run {
                    self.populateData(with: data)
                    self.refreshControl?.endRefreshing()
                    self.hideLoader() // Hide loader always if it was showing
                    self.hideLinearLoader()
                }
            } catch {
                print("Failed to fetch dashboard data: \(error)")
                await MainActor.run {
                    self.refreshControl?.endRefreshing()
                    self.hideLoader()
                    self.hideLinearLoader()
                }
            }
        }
    }
    
    
    // MARK: - Number of Sections
    override func numberOfSections(in tableView: UITableView) -> Int {
        return 5   // Header, Stats, Issues, Projects, Scans
    }
    
    
    // MARK: - Rows per Section
    override func tableView(
        _ tableView: UITableView,
        numberOfRowsInSection section: Int
    ) -> Int {
        
        switch section {
        case 0: return 1                       // Header
        case 1: return 1                       // Stats
        case 2:
            if isSkeletonLoading { return 3 }
            if recentProjects.isEmpty {
                return 1 // Show the global empty card
            }
            return max(activeIssues.count, 1) // Show at least one row for empty state
        case 3:
            if isSkeletonLoading { return 3 }
            return recentProjects.isEmpty ? 0 : max(recentScans.count, 1) // Recent Scans
        case 4:
            if isSkeletonLoading { return 3 }
            return recentProjects.isEmpty ? 0 : recentProjects.count      // Recent Projects
        default: return 0
        }
    }
    
    
    // MARK: - Cell For Row
    override func tableView(
        _ tableView: UITableView,
        cellForRowAt indexPath: IndexPath
    ) -> UITableViewCell {
        
        switch indexPath.section {
            
            

        // HEADER

        case 0:
            return tableView.dequeueReusableCell(
                withIdentifier: "HeaderCell",
                for: indexPath
            )
            
            
  
        //STATS CARD
      
        case 1:
            guard let cell = tableView.dequeueReusableCell(
                withIdentifier: "HomeStatsCell",
                for: indexPath
            ) as? HomeStatsTableViewCell else { return UITableViewCell() }
            
            if isSkeletonLoading {
                cell.showCustomSkeleton()
                return cell
            }
            
            cell.hideCustomSkeleton()
            
            cell.configure(
                activeProjects: activeProjectsCount,
                totalDefects: totalDefectsCount,
                criticalIssues: criticalIssuesCount
            )
            
            return cell
            
            

        //  ACTIVE ISSUES
   
        case 2:
            if isSkeletonLoading {
                let cell = tableView.dequeueReusableCell(
                    withIdentifier: "IssueCardCell",
                    for: indexPath
                ) as! IssuesTableViewCell
                cell.showCustomSkeleton()
                return cell
            }
            
            if recentProjects.isEmpty {
                return createEmptyStateCardCell()
            }
            
            if activeIssues.isEmpty {
                return createEmptyPlaceholderCell(message: "No Active issue found")
            }
            
            let issue = activeIssues[indexPath.row]
            let cell = tableView.dequeueReusableCell(
                withIdentifier: "IssueCardCell",
                for: indexPath
            ) as! IssuesTableViewCell
            
            cell.hideCustomSkeleton()
            
            let projectName = allProjects.first(where: { $0.id == issue.projectID })?.name ?? "Unknown Project"
            
            cell.configure(
                title: issue.location,
                projectName: projectName,
                description: issue.description,
                timeAgo: Datafunctions.shared.getTimeAgoString(from: issue.date),
                status: issue.status.rawValue
            )
            
            return cell
            
            

        // RECENT SCANS

        case 3:
            // This case only hit if recentProjects is not empty
            
            if isSkeletonLoading {
                let cell = tableView.dequeueReusableCell(
                    withIdentifier: "RecentScansCell",
                    for: indexPath
                ) as! RecentScansTableViewCell
                cell.showCustomSkeleton()
                return cell
            }

            if recentScans.isEmpty {
                return createEmptyPlaceholderCell(message: "No recent scans found")
            }

            let scan = recentScans[indexPath.row]
            let cell = tableView.dequeueReusableCell(
                withIdentifier: "RecentScansCell",
                for: indexPath
            ) as! RecentScansTableViewCell
            
            cell.hideCustomSkeleton()

            let timeAgo = Datafunctions.shared.getTimeAgoString(from: scan.date)

            cell.configure(
                location: scan.location,
                description: scan.description,
                dateString: timeAgo,
                severity: scan.severity.rawValue,
                imageUrl: scan.imageUrls?.first
            )

            return cell


        // RECENT PROJECTS

        case 4:
            // This case only hit if recentProjects is not empty
            
            if isSkeletonLoading {
                let cell = tableView.dequeueReusableCell(
                    withIdentifier: "RecentProjectCell",
                    for: indexPath
                ) as! RecentProjectsTableViewCell
                cell.showCustomSkeleton()
                return cell
            }
            
            let project = recentProjects[indexPath.row]
            let cell = tableView.dequeueReusableCell(
                withIdentifier: "RecentProjectCell",
                for: indexPath
            ) as! RecentProjectsTableViewCell
            
            cell.hideCustomSkeleton()

            // Fetch real stats from grouped inspections
            let inspections = inspectionsByProject[project.id] ?? []
            let grouped = Dictionary(grouping: inspections, by: { $0.location.lowercased().trimmingCharacters(in: .whitespaces) })
            let latestInspections = grouped.values.compactMap { $0.sorted(by: { $0.date > $1.date }).first }
            
            let inspectionCount = latestInspections.count
            let criticalCount = latestInspections.filter { $0.severity == .critical && $0.status != .resolved }.count

            cell.configure(
                projectName: project.name,
                location: project.location,
                status: project.status.rawValue,
                inspectionCount: inspectionCount,
                criticalCount: criticalCount,
                imageUrl: project.imageUrl
            )

            return cell

            
            
        default:
            return UITableViewCell()
        }
    }
    
    private func createEmptyPlaceholderCell(message: String) -> UITableViewCell {
        let cell = UITableViewCell(style: .default, reuseIdentifier: nil)
        cell.textLabel?.text = message
        cell.textLabel?.textAlignment = .center
        cell.textLabel?.textColor = .secondaryLabel
        cell.textLabel?.font = .systemFont(ofSize: 14, weight: .medium)
        cell.backgroundColor = .clear
        cell.selectionStyle = .none
        return cell
    }
    
    private func createEmptyStateCardCell() -> UITableViewCell {
        let emptyCell = UITableViewCell(style: .default, reuseIdentifier: nil)
        emptyCell.backgroundColor = .clear
        emptyCell.selectionStyle = .none

        // CARD VIEW (MAIN FIX)
        let cardView = UIView()
        cardView.backgroundColor = .systemBackground
        cardView.layer.cornerRadius = 12
        cardView.layer.shadowColor = UIColor.black.cgColor
        cardView.layer.shadowOpacity = 0.1
        cardView.layer.shadowOffset = CGSize(width: 0, height: 1)
        cardView.layer.shadowRadius = 3
        cardView.translatesAutoresizingMaskIntoConstraints = false

        emptyCell.contentView.addSubview(cardView)

        // STACK
        let mainStack = UIStackView()
        mainStack.axis = .vertical
        mainStack.alignment = .center
        mainStack.spacing = 18
        mainStack.translatesAutoresizingMaskIntoConstraints = false

        // ICON CIRCLE
        let iconCircle = UIView()
        iconCircle.backgroundColor = UIColor.systemOrange.withAlphaComponent(0.12)
        iconCircle.layer.cornerRadius = 40
        iconCircle.translatesAutoresizingMaskIntoConstraints = false

        let iconView = UIImageView(image: UIImage(systemName: "folder.badge.plus"))
        iconView.tintColor = .systemOrange
        iconView.contentMode = .scaleAspectFit
        iconView.translatesAutoresizingMaskIntoConstraints = false

        iconCircle.addSubview(iconView)

        // TITLE
        let titleLabel = UILabel()
        titleLabel.text = "No data available"
        titleLabel.font = UIFont.systemFont(ofSize: 22, weight: .bold)
        titleLabel.textAlignment = .center

        // SUBTITLE
        let subtitleLabel = UILabel()
        subtitleLabel.text = "Create your first project to get started"
        subtitleLabel.font = UIFont.systemFont(ofSize: 14)
        subtitleLabel.textColor = .secondaryLabel
        subtitleLabel.textAlignment = .center
        subtitleLabel.numberOfLines = 0

        // UNDERLINED BUTTON (IMPORTANT)
        let createButton = UIButton(type: .system)

        let attributedTitle = NSAttributedString(
            string: "Create new project",
            attributes: [
                .underlineStyle: NSUnderlineStyle.single.rawValue,
                .foregroundColor: UIColor.systemOrange,
                .font: UIFont.systemFont(ofSize: 16, weight: .medium)
            ]
        )

        createButton.setAttributedTitle(attributedTitle, for: .normal)
        createButton.addTarget(self, action: #selector(emptyStateButtonTapped), for: .touchUpInside)

        // TEXT STACK
        let textStack = UIStackView(arrangedSubviews: [titleLabel, subtitleLabel])
        textStack.axis = .vertical
        textStack.alignment = .center
        textStack.spacing = 8

        mainStack.addArrangedSubview(iconCircle)
        mainStack.addArrangedSubview(textStack)
        mainStack.addArrangedSubview(createButton)

        cardView.addSubview(mainStack)

        // CONSTRAINTS
        NSLayoutConstraint.activate([
            // Card padding (gives that floating look)
            cardView.topAnchor.constraint(equalTo: emptyCell.contentView.topAnchor, constant: 20),
            cardView.bottomAnchor.constraint(equalTo: emptyCell.contentView.bottomAnchor, constant: -20),
            cardView.leadingAnchor.constraint(equalTo: emptyCell.contentView.leadingAnchor, constant: 16),
            cardView.trailingAnchor.constraint(equalTo: emptyCell.contentView.trailingAnchor, constant: -16),

            mainStack.centerXAnchor.constraint(equalTo: cardView.centerXAnchor),
            mainStack.centerYAnchor.constraint(equalTo: cardView.centerYAnchor),
            mainStack.leadingAnchor.constraint(greaterThanOrEqualTo: cardView.leadingAnchor, constant: 20),
            mainStack.trailingAnchor.constraint(lessThanOrEqualTo: cardView.trailingAnchor, constant: -20),

            iconCircle.widthAnchor.constraint(equalToConstant: 80),
            iconCircle.heightAnchor.constraint(equalToConstant: 80),

            iconView.centerXAnchor.constraint(equalTo: iconCircle.centerXAnchor),
            iconView.centerYAnchor.constraint(equalTo: iconCircle.centerYAnchor),
            iconView.widthAnchor.constraint(equalToConstant: 36),
            iconView.heightAnchor.constraint(equalToConstant: 36)
        ])

        return emptyCell
    }
    
    @IBAction func startButtonTapped(_ sender: UIButton) {
        // Guest Mode Restriction
        if AuthService.shared.isGuestUser {
            GuestAccessManager.shared.showGuestAccessAlert(on: self)
            return
        }
        openARScanner()
      }
    private func openARScanner() {
        AIPrivacyConsentManager.shared.presentConsentIfNeeded(for: .crackDetection, from: self) { [weak self] agreed in
            guard let self = self, agreed else { return }

            CameraPermissionHelper.checkCameraPermission(from: self) { [weak self] granted in
                guard let self = self, granted else { return }

                let vc = CrackDetectionViewController()
                vc.modalPresentationStyle = .fullScreen
                vc.onScanCompleted = { [weak self] result in
                    self?.performSegue(withIdentifier: "ShowNewInspection", sender: result)
                }
                self.present(vc, animated: true)
            }
        }
    }

    
    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {

        if segue.identifier == "ShowNewInspection",
           let nav = segue.destination as? UINavigationController,
           let dest = nav.topViewController as? NewInspectionTableViewController,
           let result = sender as? ARScanResult {

            if let image = UIImage(data: result.imageData) {
                dest.capturedImage = image
            }
            dest.autoLength = result.length
            dest.autoWidth  = result.width
        }
    }


       func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey : Any]) {
           picker.dismiss(animated: true) { [weak self] in
               guard let self = self else { return }
               if let image = info[.originalImage] as? UIImage {
                   self.capturedImageFromCamera = image
                   self.performSegue(withIdentifier: "ShowNewInspection", sender: image)
               }
           }
       }
//
//    func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
//        picker.dismiss(animated: true) { [weak self] in
//            guard let self = self else { return }
//            self.capturedImageFromCamera = nil
//            self.performSegue(withIdentifier: "ShowNewInspection", sender: nil)
//        }
//    }

    
    // MARK: - Section Headers
    override func tableView(_ tableView: UITableView, viewForHeaderInSection section: Int) -> UIView? {
        let title: String?
        switch section {
        case 2: title = "Active Scans"
        case 3: title = "Recent Scans"
        case 4: title = "Recent Projects"
        default: title = nil
        }
        
        guard let titleText = title else { return nil }
        
        if recentProjects.isEmpty {
            return nil
        }
        
        let container = UIView()
        container.backgroundColor = .clear
        
        let label = UILabel()
        label.text = titleText
        label.font = .systemFont(ofSize: 20, weight: .bold) // Increased size and weight
        label.textColor = .label
        label.translatesAutoresizingMaskIntoConstraints = false
        container.addSubview(label)
        
        // Add ⓘ info button only for Active Scans
        if section == 2 {
            let infoButton = UIButton(type: .system)
            let config = UIImage.SymbolConfiguration(pointSize: 16, weight: .medium)
            infoButton.setImage(UIImage(systemName: "info.circle", withConfiguration: config), for: .normal)
            infoButton.tintColor = .systemOrange
            infoButton.translatesAutoresizingMaskIntoConstraints = false
            infoButton.addTarget(self, action: #selector(activeScansInfoTapped), for: .touchUpInside)
            container.addSubview(infoButton)
            
            NSLayoutConstraint.activate([
                label.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: 16),
                label.topAnchor.constraint(equalTo: container.topAnchor, constant: 10),
                label.bottomAnchor.constraint(equalTo: container.bottomAnchor, constant: -5),
                
                infoButton.leadingAnchor.constraint(equalTo: label.trailingAnchor, constant: 6),
                infoButton.centerYAnchor.constraint(equalTo: label.centerYAnchor),
                infoButton.widthAnchor.constraint(equalToConstant: 24),
                infoButton.heightAnchor.constraint(equalToConstant: 24)
            ])
        } else {
            NSLayoutConstraint.activate([
                label.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: 16),
                label.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -16),
                label.topAnchor.constraint(equalTo: container.topAnchor, constant: 10),
                label.bottomAnchor.constraint(equalTo: container.bottomAnchor, constant: -5)
            ])
        }
        
        return container
    }
    
    override func tableView(_ tableView: UITableView, heightForHeaderInSection section: Int) -> CGFloat {
        if recentProjects.isEmpty && (section == 2 || section == 3 || section == 4) {
            return 0.01
        }
        
        switch section {
        case 2, 3, 4: return 45
        default: return 0.01 // Minimal height for other sections to avoid gaps
        }
    }
    
    override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {

        tableView.deselectRow(at: indexPath, animated: true)
        
        guard !isSkeletonLoading else { return }

        if indexPath.section == 2 {
            if recentProjects.isEmpty {
                // Card itself is not tappable, button handles it
                return
            }
            guard !activeIssues.isEmpty else { return }
            let issue = activeIssues[indexPath.row]
            openInspectionDetail(inspectionID: issue.id, projectID: issue.projectID)
        }

        if indexPath.section == 3 {
            guard !recentProjects.isEmpty else { return }
            if recentScans.isEmpty { return }
            let scan = recentScans[indexPath.row]
            openInspectionDetail(inspectionID: scan.id, projectID: scan.projectID)
        }

        if indexPath.section == 4 {
            guard !recentProjects.isEmpty else { return }
            let project = recentProjects[indexPath.row]
            openProjectDetail(project.id)
        }

    }

    @objc private func emptyStateButtonTapped() {
        openNewProject()
    }

    private func openNewProject() {
        // Guest Mode Restriction
        if AuthService.shared.isGuestUser {
            GuestAccessManager.shared.showGuestAccessAlert(on: self)
            return
        }
        
        let storyboard = UIStoryboard(name: "Project", bundle: nil)
        guard let nav = storyboard.instantiateViewController(withIdentifier: "NewProjectNavigationController") as? UINavigationController else {
            return
        }
        nav.modalPresentationStyle = .pageSheet
        present(nav, animated: true)
    }

    func openProjectDetail(_ projectID: UUID) {

        let storyboard = UIStoryboard(name: "Project", bundle: nil)

        guard let vc = storyboard.instantiateViewController(
            withIdentifier: "ProjectDetailTableViewController"
        ) as? ProjectDetailTableViewController else {
            return
        }

        vc.projectID = projectID
        navigationController?.pushViewController(vc, animated: true)
    }
    func openInspectionDetail(inspectionID: UUID, projectID: UUID) {

        let storyboard = UIStoryboard(name: "Project", bundle: nil)

        guard let vc = storyboard.instantiateViewController(
            withIdentifier: "CrackDetailTableViewController"
        ) as? CrackDetailTableViewController else {
            return
        }

        vc.inspectionID = inspectionID
        vc.projectID = projectID

        navigationController?.pushViewController(vc, animated: true)
    }



    @objc private func activeScansInfoTapped() {
        let alert = UIAlertController(
            title: "Active Scans",
            message: "Active scans are ongoing crack detections that need attention and are not yet resolved.",
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(title: "Got it", style: .default))
        present(alert, animated: true)
    }
    
    // MARK: - Heights
    override func tableView(
        _ tableView: UITableView,
        heightForRowAt indexPath: IndexPath
    ) -> CGFloat {
        
        if isSkeletonLoading {
            switch indexPath.section {
            case 0: return 200
            case 1: return 150
            case 2, 3, 4: return 135
            default: return UITableView.automaticDimension
            }
        }
        
        switch indexPath.section {
        case 0: return 200
        case 1: return 150
        case 2: return recentProjects.isEmpty ? 320 : (activeIssues.isEmpty ? 60 : 135)
        case 3: return recentProjects.isEmpty ? 0 : (recentScans.isEmpty ? 60 : 135)  // Recent Scans
        case 4: return recentProjects.isEmpty ? 0 : 120                                // Recent Projects
        default: return UITableView.automaticDimension
        }
    }
    
    override func tableView(_ tableView: UITableView, willDisplay cell: UITableViewCell, forRowAt indexPath: IndexPath) {
        cell.selectionStyle = .none
    }
}
