//
//  ProjectDetailsTableViewController.swift
//  StructuraScan
//
//
// Created by Vasu_SKH on 20/11/25.
//


import UIKit
import Supabase
import AVFoundation

class ProjectDetailTableViewController: UITableViewController,InspectionUpdateDelegate ,UIImagePickerControllerDelegate, UINavigationControllerDelegate {
    
    
    var projectID: UUID?
    private var project: Project?
    private var capturedImageFromCamera: UIImage?
    private var selectedInspectionID: UUID?
    private var isDataLoaded = false
    private var isSkeletonLoading = false
    
    // Segment index
    private var selectedSegment: Int = 0   // 0 = Overview, 1 = Inspections, 2 = Timeline
    
    
    private var inspectionsList: [Inspection] = []
    private var timelineEvents: [TimelineEvent] = []
    private var projectStats: (totalCracks: Int, resolvedIssues: Int, inProgressIssues: Int, criticalInspections: Int)?
    
    
    // MARK: - Lifecycle
    override func viewDidLoad() {
        super.viewDidLoad()
     
        guard let projectID = projectID else { return }

        self.projectID = projectID
        refreshData(forceRefresh: true)

        setupNavigationTitle()
        
        NotificationCenter.default.addObserver(self, selector: #selector(dataDidChange), name: NSNotification.Name("DataDidChange"), object: nil)
        
        tableView.rowHeight = UITableView.automaticDimension
        tableView.estimatedRowHeight = 100
    }
    
    @objc private func dataDidChange() {
        refreshData(forceRefresh: true)
    }
    
 
    override func viewWillAppear(_ animated: Bool) {
        guard let projectID else { return }
        refreshData(forceRefresh: false)
    }
    
    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
    }

    func inspectionDidUpdate() {
        guard let projectID else { return }
        refreshData(forceRefresh: true)
    }

    // MARK: - Segue
    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        if segue.identifier == "goToCrackDetail",
           let dest = segue.destination as? CrackDetailTableViewController {
            dest.inspectionID = selectedInspectionID
            dest.projectID = projectID
        }
    }
    
    private func refreshData(forceRefresh: Bool = false) {
        guard let id = projectID else { return }
        
        // Only show loader if we have NO project data yet
        if !isDataLoaded { 
            self.isSkeletonLoading = true
            self.tableView.reloadData()
        }
        
        Task {
            do {
                // Fetch project first so navigation title updates instantly from cache
                let p = try await DataService.shared.fetchProject(id: id, forceRefresh: forceRefresh)
                
                await MainActor.run {
                    self.project = p
                    self.setupNavigationTitle()
                }
                
                // Fetch the rest of the uncached/slower data
                async let fetchedStats = DataService.shared.getProjectStats(projectID: id)
                async let fetchedInspections = DataService.shared.fetchInspections(for: id, forceRefresh: forceRefresh)
                async let fetchedTimeline = DataService.shared.getProjectTimelineEvents(projectID: id)
                
                let (s, i, t) = try await (fetchedStats, fetchedInspections, fetchedTimeline)
                
                await MainActor.run {
                    self.projectStats = s
                    
                    // Group inspections by location and show only the latest one per location
                    let grouped = Dictionary(grouping: i, by: { $0.location.lowercased().trimmingCharacters(in: .whitespaces) })
                    self.inspectionsList = grouped.values.compactMap { 
                        $0.sorted(by: { $0.date > $1.date }).first 
                    }.sorted(by: { $0.date > $1.date })
                    
                    self.timelineEvents = t
                    self.isSkeletonLoading = false
                    self.tableView.reloadData()
                    self.isDataLoaded = true
                }
            } catch {
                print("Failed to refresh project data: \(error)")
                await MainActor.run {
                    self.isSkeletonLoading = false
                    self.tableView.reloadData()
                    
                    if AuthService.shared.isGuestUser {
                        GuestAccessManager.shared.showGuestAccessAlert(on: self)
                    } else if let nsError = error as NSError?, nsError.code == 401 {
                        GuestAccessManager.shared.showGuestAccessAlert(on: self)
                    }
                }
            }
        }
    }

    // MARK: - Load Data (Replaced by refreshData)
    private func loadProject(with id: UUID) {}
    private func loadStats(with id: UUID) {}
    private func loadInspections(with id: UUID) {}
    private func loadTimeline(with id: UUID) {}

    private func setupNavigationTitle() {
        navigationItem.largeTitleDisplayMode = .never

        let titleLabel = UILabel()
        titleLabel.numberOfLines = 2
        titleLabel.textAlignment = .left
        titleLabel.font = UIFont.boldSystemFont(ofSize: 20)
        
        if let project = project {
            titleLabel.text = project.name
        } else {
            titleLabel.text = "" // Clear any storyboard placeholder
        }
        
        navigationItem.titleView = titleLabel
    }
    
    
    // MARK: - TableView Sections
    override func numberOfSections(in tableView: UITableView) -> Int {
        return 5   // Header, Metrics, Actions, Overview, Segment content
    }
    
    
    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        
        switch section {
            
        case 0: return 1   // Header cell
        case 1: return 1   // Metrics
        case 2: return 1   // Actions
        case 3: return 1   // Overview cell
        case 4:
            if isSkeletonLoading { return 5 }
            switch selectedSegment {
                
            case 0: return inspectionsList.isEmpty ? 1 : inspectionsList.count  // Inspections list
                
            case 1: return timelineEvents.count  // Timeline events
                
            default: return 0
            }
            
        default:
            return 0
        }
    }

    
    
    // MARK: - CELL BUILDER
    override func tableView(_ tableView: UITableView,
                            cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        
        switch indexPath.section {
            

            // HEADER CELL

        case 0:
            let cell = tableView.dequeueReusableCell(
                withIdentifier: "HeaderCell",
                for: indexPath
            ) as! HeaderTableViewCell
            
            if let project = project,
               let stats = projectStats {
                cell.configure(
                    project: project,
                    resolved: stats.resolvedIssues,
                    inProgress: stats.inProgressIssues
                )
            } else {
              
                let placeholder = Project(
                    name: "",
                    location: "",
                    description: nil,
                    status: .pending,
                    imageUrl: nil,
                    startDate: Date(),
                    expectedCompletionDate: Date(),
                    projectManager: "",
                    inspectionIDs: [],
                    reportID: nil
                )
                cell.configure(project: placeholder, resolved: 0, inProgress: 0)
            }
            
            if isSkeletonLoading { cell.showSkeleton() }
            else { cell.hideSkeleton() }
            
            return cell
            
            
       
            // METRICS CELL

        case 1:
            let cell = tableView.dequeueReusableCell(
                withIdentifier: "MetricsCell",
                for: indexPath
            ) as! MetricsTableViewCell
            
            if let stats = projectStats {
                // Map the statistics correctly to the metric boxes
                cell.configure(
                    totalCracks: stats.inProgressIssues,   // Maps to "Active Cracks"
                    criticalIssues: stats.criticalInspections, // Maps to "Critical Cracks"
                    inspections: stats.resolvedIssues      // Maps to "Solved Cracks"
                )
            } else {
                cell.configure(totalCracks: 0, criticalIssues: 0, inspections: 0)
            }
            cell.isUserInteractionEnabled = false
            
            if isSkeletonLoading { cell.showSkeleton() }
            else { cell.hideSkeleton() }
            
            return cell
            
            

            // ACTIONS CELL
       
        case 2:
            let cell = tableView.dequeueReusableCell(withIdentifier: "ActionsCell",for: indexPath) as! ActionsTableViewCell
            
            cell.configure(
                onNewInspection: { [weak self] in
                    guard let self = self else { return }
                    if AuthService.shared.isGuestUser {
                        GuestAccessManager.shared.showGuestAccessAlert(on: self)
                        return
                    }
                    self.openCameraFlow()
                },
                onGenerateReport: { [weak self] in
                    guard let self = self else { return }
                    if AuthService.shared.isGuestUser {
                        GuestAccessManager.shared.showGuestAccessAlert(on: self)
                        return
                    }
                    self.goToReportGenerator()
                }
            )
            return cell
            
        
            // SEGMENTED CONTENT
        
            
        case 3:
            let cell = tableView.dequeueReusableCell(withIdentifier: "OverviewCell",for: indexPath) as! OverviewTableViewCell
            
            cell.configure(selectedIndex: selectedSegment) { [weak self] newIndex in
                self?.selectedSegment = newIndex
                self?.tableView.reloadSections(IndexSet(integer: 4), with: .fade)
            }
            
            return cell
            
        case 4:
            // Timeline / Inspection content rows
            switch selectedSegment {
                
            case 0:
                if inspectionsList.isEmpty && !isSkeletonLoading {
                    let emptyCell = UITableViewCell()
                    emptyCell.backgroundColor = .clear
                    emptyCell.selectionStyle = .none
                    
                    let container = UIView()
                    container.translatesAutoresizingMaskIntoConstraints = false
                    emptyCell.contentView.addSubview(container)
                    
                    let iconView = UIImageView(image: UIImage(systemName: "magnifyingglass.circle.fill"))
                    iconView.tintColor = .systemOrange.withAlphaComponent(0.2)
                    iconView.contentMode = .scaleAspectFit
                    iconView.translatesAutoresizingMaskIntoConstraints = false
                    
                    let titleLabel = UILabel()
                    titleLabel.text = "No Scans Yet"
                    titleLabel.font = .systemFont(ofSize: 18, weight: .bold)
                    titleLabel.textColor = .label
                    titleLabel.textAlignment = .center
                    titleLabel.translatesAutoresizingMaskIntoConstraints = false
                    
                    let subLabel = UILabel()
                    subLabel.text = "Tap 'New Scan' to start documenting structure health."
                    subLabel.font = .systemFont(ofSize: 14)
                    subLabel.textColor = .secondaryLabel
                    subLabel.textAlignment = .center
                    subLabel.numberOfLines = 0
                    subLabel.translatesAutoresizingMaskIntoConstraints = false
                    
                    container.addSubview(iconView)
                    container.addSubview(titleLabel)
                    container.addSubview(subLabel)
                    
                    NSLayoutConstraint.activate([
                        container.centerXAnchor.constraint(equalTo: emptyCell.contentView.centerXAnchor),
                        container.topAnchor.constraint(equalTo: emptyCell.contentView.topAnchor, constant: 40),
                        container.bottomAnchor.constraint(equalTo: emptyCell.contentView.bottomAnchor, constant: -40),
                        container.leadingAnchor.constraint(equalTo: emptyCell.contentView.leadingAnchor, constant: 40),
                        container.trailingAnchor.constraint(equalTo: emptyCell.contentView.trailingAnchor, constant: -40),

                        iconView.topAnchor.constraint(equalTo: container.topAnchor),
                        iconView.centerXAnchor.constraint(equalTo: container.centerXAnchor),
                        iconView.heightAnchor.constraint(equalToConstant: 80),
                        iconView.widthAnchor.constraint(equalToConstant: 80),

                        titleLabel.topAnchor.constraint(equalTo: iconView.bottomAnchor, constant: 16),
                        titleLabel.leadingAnchor.constraint(equalTo: container.leadingAnchor),
                        titleLabel.trailingAnchor.constraint(equalTo: container.trailingAnchor),

                        subLabel.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 8),
                        subLabel.leadingAnchor.constraint(equalTo: container.leadingAnchor),
                        subLabel.trailingAnchor.constraint(equalTo: container.trailingAnchor),
                        subLabel.bottomAnchor.constraint(equalTo: container.bottomAnchor)
                    ])
                    
                    return emptyCell
                }
                
                // Inspection cells/skeleton
                let cell = tableView.dequeueReusableCell(
                    withIdentifier: "InspectionItemCell",
                    for: indexPath
                ) as! InspectionItemTableViewCell
                
                if isSkeletonLoading {
                    cell.showSkeleton()
                    // Clear placeholder text to prevent it showing under skeleton
                    cell.locationLabel?.text = " "
                    cell.crackTypeLabel?.text = " "
                    cell.descriptionLabel?.text = " "
                    cell.dateTimeLabel?.text = " "
                    cell.severityLabel?.text = " "
                    return cell
                }
                
                cell.hideSkeleton()
                cell.configure(with: inspectionsList[indexPath.row])
                return cell
                
            case 1:
                // Timeline cells
                let cell = tableView.dequeueReusableCell(
                    withIdentifier: "TimelineEventCell",
                    for: indexPath
                ) as! TimelineEventTableViewCell
                
                if isSkeletonLoading {
                    cell.showSkeleton()
                    return cell
                }
                
                cell.hideSkeleton()
                
                let isLast = indexPath.row == timelineEvents.count - 1
                cell.configure(with: timelineEvents[indexPath.row], isFirst: indexPath.row == 0, isLast: isLast)
                cell.isUserInteractionEnabled = false
                
                return cell
                
            default:
                return UITableViewCell()
            }
            
        default:
            return UITableViewCell()
        }
    }
    
    override func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat {
        
        // Inspection Cells
        if indexPath.section == 4 && selectedSegment == 0 {
            if inspectionsList.isEmpty && !isSkeletonLoading {
                return 280 // Larger space for premium empty state illustration
            }
            return 160 // Normal row height
        }

        return UITableView.automaticDimension
    }
    
    private func confirmDeleteProject() {
        let alert = UIAlertController(
            title: "Delete Project",
            message: "Are you sure you want to delete this project and all its inspections? This action cannot be undone.",
            preferredStyle: .actionSheet
        )
        
        alert.addAction(UIAlertAction(title: "Delete", style: .destructive) { [weak self] _ in
            self?.performDelete()
        })
        
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        
        // iPad support
        if let popoverController = alert.popoverPresentationController {
            popoverController.sourceView = self.view
            popoverController.sourceRect = CGRect(x: self.view.bounds.midX, y: self.view.bounds.midY, width: 0, height: 0)
            popoverController.permittedArrowDirections = []
        }
        
        present(alert, animated: true)
    }
    
    // MARK: - Tap & Swipe Actions
    override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {

        tableView.deselectRow(at: indexPath, animated: true)
        
        guard !isSkeletonLoading else { return }

        if indexPath.section == 4 && selectedSegment == 0 {
            if inspectionsList.isEmpty { return }

            let inspection = inspectionsList[indexPath.row]
            selectedInspectionID = inspection.id

            performSegue(withIdentifier: "goToCrackDetail", sender: nil)

        }
    }
    
    override func tableView(_ tableView: UITableView, canEditRowAt indexPath: IndexPath) -> Bool {
        // Only allow deleting inspections
        return indexPath.section == 4 && selectedSegment == 0 && !inspectionsList.isEmpty
    }

    override func tableView(_ tableView: UITableView, trailingSwipeActionsConfigurationForRowAt indexPath: IndexPath) -> UISwipeActionsConfiguration? {
        guard !isSkeletonLoading else { return nil }
        
        if indexPath.section == 4 && selectedSegment == 0 && !inspectionsList.isEmpty {
            let deleteAction = UIContextualAction(style: .destructive, title: "Delete") { [weak self] (action, view, completionHandler) in
                guard let self = self else { return }
                
                let inspectionToDelete = self.inspectionsList[indexPath.row]
                self.confirmDeleteInspection(inspectionToDelete, at: indexPath, completionHandler: completionHandler)
            }
            deleteAction.image = UIImage(systemName: "trash")
            deleteAction.backgroundColor = .systemRed

            return UISwipeActionsConfiguration(actions: [deleteAction])
        }
        return nil
    }

    private func confirmDeleteInspection(_ inspection: Inspection, at indexPath: IndexPath, completionHandler: @escaping (Bool) -> Void) {
        let alert = UIAlertController(
            title: "Delete Crack",
            message: "Are you sure you want to delete this crack? This action cannot be undone.",
            preferredStyle: .alert
        )
        
        let cancelAction = UIAlertAction(title: "Cancel", style: .default) { _ in
            completionHandler(false)
        }
        
        let deleteAction = UIAlertAction(title: "Delete", style: .destructive) { [weak self] _ in
            self?.performDeleteInspection(inspection, at: indexPath, completionHandler: completionHandler)
        }
        
        alert.addAction(cancelAction)
        alert.addAction(deleteAction)
        
        present(alert, animated: true)
    }

    private func performDeleteInspection(_ inspection: Inspection, at indexPath: IndexPath, completionHandler: @escaping (Bool) -> Void) {
        self.showLoader()
        
        Task {
            do {
                try await DataService.shared.deleteInspection(inspectionId: inspection.id)
                
                await MainActor.run {
                    self.hideLoader()
                    NotificationCenter.default.post(name: NSNotification.Name("DataDidChange"), object: nil)
                    completionHandler(true)
                }
            } catch {
                await MainActor.run {
                    self.hideLoader()
                    let alert = UIAlertController(title: "Error", message: "Failed to delete crack: \(error.localizedDescription)", preferredStyle: .alert)
                    alert.addAction(UIAlertAction(title: "OK", style: .default))
                    self.present(alert, animated: true)
                    completionHandler(false)
                }
            }
        }
    }
    
    private func performDelete() {
        guard let id = projectID else { return }
        
        Task {
            do {
                try await DataService.shared.deleteProject(projectId: id)
                await MainActor.run {
                    NotificationCenter.default.post(name: NSNotification.Name("DataDidChange"), object: nil)
                    self.navigationController?.popViewController(animated: true)
                }
            } catch {
                await MainActor.run {
                    let alert = UIAlertController(title: "Error", message: "Failed to delete project: \(error.localizedDescription)", preferredStyle: .alert)
                    alert.addAction(UIAlertAction(title: "OK", style: .default))
                    self.present(alert, animated: true)
                }
            }
        }
    }



    private func openCameraFlow() {
        AIPrivacyConsentManager.shared.presentConsentIfNeeded(for: .crackDetection, from: self) { [weak self] agreed in
            guard let self = self, agreed else { return }

            CameraPermissionHelper.checkCameraPermission(from: self) { [weak self] granted in
                guard let self = self, granted else { return }

                let scannerVC = CrackDetectionViewController()
                scannerVC.onScanCompleted = { [weak self] result in
                    self?.showNewInspectionWithResult(result)
                }
                scannerVC.modalPresentationStyle = .fullScreen
                self.present(scannerVC, animated: true)
            }
        }
    }
    private func showNewInspectionWithResult(_ result: ARScanResult) {
        let storyboard = UIStoryboard(name: "homescreen", bundle: nil)
        guard let nav = storyboard.instantiateViewController(withIdentifier: "NewInspectionNavController") as? UINavigationController,
              let vc = nav.topViewController as? NewInspectionTableViewController else { return }

        vc.selectedProject = project
        vc.capturedImage = UIImage(data: result.imageData)
        vc.autoLength = result.length // Already in mm
        vc.autoWidth = result.width
        vc.anchorID = result.anchorID
        vc.delegate = self

        present(nav, animated: true)
    }

        
        // MARK: - NAVIGATION ACTIONS
    
    private func showNewInspectionScreen() {

        let storyboard = UIStoryboard(name: "homescreen", bundle: nil)

        guard let nav = storyboard.instantiateViewController(
            withIdentifier: "NewInspectionNavController"
        ) as? UINavigationController,
        let vc = nav.topViewController as? NewInspectionTableViewController
        else {
            return
        }

        vc.selectedProject = project
        vc.capturedImage = capturedImageFromCamera
        
        vc.delegate = self

        present(nav, animated: true)
    }
        
    private func goToReportGenerator() {
        if AuthService.shared.isGuestUser {
            GuestAccessManager.shared.showGuestAccessAlert(on: self)
            return
        }
        
        AIPrivacyConsentManager.shared.presentConsentIfNeeded(for: .reportGeneration, from: self) { [weak self] agreed in
            guard let self = self, agreed else { return }
            
            let storyboard = UIStoryboard(name: "Report", bundle: nil)
            guard let nav = storyboard.instantiateViewController(withIdentifier: "GenerateReportNavController") as? UINavigationController,
                  let vc = nav.topViewController as? GenerateReportTableViewController else {
                return
            }

            vc.selectedProject = self.project
            self.present(nav, animated: true)
        }
    }
    }
    

