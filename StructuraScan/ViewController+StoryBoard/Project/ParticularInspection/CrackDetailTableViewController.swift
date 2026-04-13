//
//  CrackDetailTableViewController.swift
//
//
//  Created by Vasu_SKH on 08/12/25.
//


import UIKit
import Supabase
import AVFoundation

class CrackDetailTableViewController: UITableViewController, UIImagePickerControllerDelegate, UINavigationControllerDelegate, InspectionUpdateDelegate {
    
    // NORMAL INSPECTION
    var inspectionID: UUID?
    var projectID: UUID?
    private var capturedImage: UIImage?
    private var project: Project?
    
    // HISTORICAL SNAPSHOT
    var isHistorical: Bool = false
    var historicalInspection: Inspection?
    
    var latestInspection: Inspection?
    private var historyCount: Int = 0
    private var isDataLoaded = false
    private var isSkeletonLoading = false
    
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        let titleLabel = UILabel()
        titleLabel.text = isHistorical ? "Previous Crack" : "Crack Details"
        titleLabel.font = UIFont.boldSystemFont(ofSize: 20)
        navigationItem.titleView = titleLabel
        
        
        loadInspection()
        setupNotificationObservers()
        setupRefreshControl()
        
        tableView.keyboardDismissMode = .onDrag
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
    }
    
    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
    }
    
    private func setupRefreshControl() {
        refreshControl = UIRefreshControl()
        refreshControl?.addTarget(self, action: #selector(handleRefresh), for: .valueChanged)
    }
    
    @objc private func handleRefresh() {
        loadInspection(forceRefresh: true)
    }

    func inspectionDidUpdate() {
        loadInspection(forceRefresh: true)
    }
    
    private func setupNotificationObservers() {
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleStatusUpdate),
            name: NSNotification.Name("InspectionStatusDidUpdate"),
            object: nil
        )
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleRefresh),
            name: NSNotification.Name("DataDidChange"),
            object: nil
        )
    }
    
    @objc private func handleStatusUpdate() {
        loadInspection(forceRefresh: true)
    }
    
    deinit {
        NotificationCenter.default.removeObserver(self)
    }
    
    
    private func loadInspection(forceRefresh: Bool = false) {
        // HISTORICAL MODE
        if isHistorical {
            tableView.reloadData()
            refreshControl?.endRefreshing()
            return
        }
        
        // NORMAL MODE
        guard let id = inspectionID,
              let projID = projectID else { return }
        
        if !isDataLoaded { 
            self.isSkeletonLoading = true
            self.tableView.reloadData()
        }
        
        Task {
            do {
                async let fetchedInsp = DataService.shared.fetchInspection(id: id, forceRefresh: forceRefresh)
                async let fetchedProj = DataService.shared.fetchProject(id: projID, forceRefresh: forceRefresh)
                
                let (insp, proj) = try await (fetchedInsp, fetchedProj)
                
                let allInspections = try await DataService.shared.fetchInspections(for: projID, forceRefresh: forceRefresh)
                let normalizedTarget = insp.location.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
                let count = allInspections.filter { 
                    $0.location.lowercased().trimmingCharacters(in: .whitespacesAndNewlines) == normalizedTarget 
                }.count
                
                await MainActor.run {
                    self.latestInspection = insp
                    self.project = proj
                    self.historyCount = count
                    self.isSkeletonLoading = false
                    self.tableView.reloadData()
                    self.refreshControl?.endRefreshing()
                    self.isDataLoaded = true
                }
            } catch {
                print("DEBUG: Failed to load inspection: \(error)")
                await MainActor.run {
                    self.refreshControl?.endRefreshing()
                    self.isSkeletonLoading = false
                    self.tableView.reloadData()
                }
            }
        }
    }
    
    // NAVIGATE TO INSPECTION HISTORY LIST
    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        if segue.identifier == "goToInspectionHistory" {
            guard !isHistorical else { return }
            guard let insp = latestInspection,
                  let pid = projectID else { 
                print("DEBUG: [Segue] Missing data for History segue (Insp: \(String(describing: latestInspection)), PID: \(String(describing: projectID)))")
                return 
            }
            
            print("DEBUG: [Segue] Navigating to history for location: '\(insp.location)'")
            let vc = segue.destination as! InspectionHistoryTableViewController
            vc.location = insp.location
            vc.projectID = pid
        }
        
        if segue.identifier == "goToUpdateStatus" {
            guard let insp = latestInspection else { return }
            
            // root VC is inside nav controller
            let nav = segue.destination as! UINavigationController
            let vc = nav.topViewController as! UpdateStatusTableViewController
            
            vc.inspectionID = insp.id
            vc.currentStatus = insp.status
        }
        
        if segue.identifier == "ShowNewInspection",
           let nav = segue.destination as? UINavigationController,
           let destination = nav.topViewController as? NewInspectionTableViewController,
           let project = self.project,
           let result = sender as? ARScanResult,
           let insp = latestInspection {
            destination.capturedImage = UIImage(data: result.imageData)
            destination.autoLength = result.length
            destination.autoWidth = result.width
            destination.anchorID = result.anchorID
            destination.selectedProject = project
            destination.mode = .reinspection
            destination.existingInspectionID = insp.id
            destination.existingInspection = insp
            destination.delegate = self
        }
        
        
    }
    
    
    @IBAction func ReInspectionTapped(_ sender: UIButton) {
        openCameraFlow()
    }
    
    // MARK: - Sections
    override func numberOfSections(in tableView: UITableView) -> Int {
        if isHistorical {
            return 2   // Header + Details
        }
        return 3   // header + history, details, actions
    }
    
    
    // MARK: - Rows
    override func tableView(_ tableView: UITableView,
                            numberOfRowsInSection section: Int) -> Int {
        
        if isHistorical {
            switch section {
            case 0: return 1 // Header
            case 1: 
                let hasNotes = historicalInspection?.notes != nil && !(historicalInspection?.notes?.isEmpty ?? true)
                return hasNotes ? 5 : 4 // Date, Description, Notes (optional), Measurements, Media
            default: return 0
            }
        }
        
        // NORMAL
        switch section {
        case 0: return 2
        case 1:
            let hasNotes = latestInspection?.notes != nil && !(latestInspection?.notes?.isEmpty ?? true)
            return hasNotes ? 5 : 4
        case 2: return 1
        default: return 0
        }
    }
    
    
    // MARK: - Cell Builder
    override func tableView(_ tableView: UITableView,
                            cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        
        //   HISTORICAL MODE
        if isHistorical, let insp = historicalInspection {
            
            // HEADER
            if indexPath.section == 0 {
                let cell = tableView.dequeueReusableCell(
                    withIdentifier: "InspectionHeaderCell"
                ) as! InspectionHeaderCell
                
                cell.configure(with: insp, projectManager: "Inspector")
                cell.isUserInteractionEnabled = false
                cell.selectionStyle = .none
                return cell
            }
            
            // DETAILS
            let hasNotes = insp.notes != nil && !(insp.notes?.isEmpty ?? true)
            var rowType: Int = indexPath.row
            if !hasNotes && indexPath.row >= 2 {
                rowType += 1
            }
            
            switch rowType {
                
            case 0: // DATE
                let cell = tableView.dequeueReusableCell(
                    withIdentifier: "LatestDateCell"
                ) as! InspectionDateCell
                cell.configure(with: insp)
                cell.isUserInteractionEnabled = false
                return cell
                
            case 1: // DESCRIPTION
                let cell = tableView.dequeueReusableCell(
                    withIdentifier: "DescriptionCell"
                ) as! InspectionDescriptionCell
                cell.configure(title: "Description", content: insp.description)
                cell.isUserInteractionEnabled = false
                return cell
                
            case 2: // NOTES
                let cell = tableView.dequeueReusableCell(
                    withIdentifier: "DescriptionCell"
                ) as! InspectionDescriptionCell
                cell.configure(title: "Notes", content: insp.notes ?? "")
                cell.isUserInteractionEnabled = false
                return cell
                
            case 3: // MEASUREMENTS
                let cell = tableView.dequeueReusableCell(
                    withIdentifier: "MeasurementsCell"
                ) as! InspectionMeasurementCell
                cell.configure(with: insp)
                cell.isUserInteractionEnabled = false
                return cell
                
            case 4: // MEDIA
                let cell = tableView.dequeueReusableCell(
                    withIdentifier: "InspectionMediaCell"
                ) as! InspectionMediaCell
                cell.configure(with: insp)
                return cell
                
            default:
                let cell = UITableViewCell()
                cell.selectionStyle = .none
                return cell
            }
        }
        
        
        
        //   NORMAL MODE
        
        switch indexPath.section {
            
            
            // HEADER + HISTORY
        case 0:
            
            if indexPath.row == 0 {
                let cell = tableView.dequeueReusableCell(
                    withIdentifier: "InspectionHeaderCell"
                ) as! InspectionHeaderCell
                
                if let insp = latestInspection {
                    cell.configure(with: insp, projectManager: self.project?.projectManager ?? "Inspector")
                } else {
                    // Fallback to avoid "Label" flicker
                    cell.titleLabel.text = "Loading..."
                    cell.typeLabel.text = "Inspection"
                    cell.severityBadge.text = "---"
                    cell.severityBadge.backgroundColor = .systemGray5
                    cell.crackImageView.image = nil
                    cell.crackImageView.backgroundColor = .systemGray6
                }
                cell.isUserInteractionEnabled = false
                
                if isSkeletonLoading { cell.showSkeleton() }
                else { cell.hideSkeleton() }
                
                return cell
            }
            
            let count = self.historyCount
            
            let cell = tableView.dequeueReusableCell(
                withIdentifier: "InspectionHistoryCell"
            ) as! InspectionHistoryCell
            
            cell.configure(historyCount: count)
            
            if isSkeletonLoading { cell.showSkeleton() }
            else { cell.hideSkeleton() }
            
            return cell
            
            
            // DETAILS
        case 1:
            // Dynamic row logic
            let hasNotes = latestInspection?.notes != nil && !(latestInspection?.notes?.isEmpty ?? true)
            
            var rowType: Int = indexPath.row
            if !hasNotes && indexPath.row >= 2 {
                rowType += 1 // Skip Notes row
            }
            
            switch rowType {
            case 0: // DATE
                let cell = tableView.dequeueReusableCell(
                    withIdentifier: "LatestDateCell"
                ) as! InspectionDateCell
                if let insp = latestInspection { cell.configure(with: insp) }
                cell.isUserInteractionEnabled = false
                
                if isSkeletonLoading { cell.showSkeleton() }
                else { cell.hideSkeleton() }
                
                return cell
                
            case 1: // DESCRIPTION
                let cell = tableView.dequeueReusableCell(
                    withIdentifier: "DescriptionCell"
                ) as! InspectionDescriptionCell
                if let insp = latestInspection {
                    cell.configure(title: "Description", content: insp.description)
                } else {
                    cell.configure(title: "Description", content: "Loading...")
                }
                cell.isUserInteractionEnabled = false
                
                if isSkeletonLoading { cell.showSkeleton() }
                else { cell.hideSkeleton() }
                
                return cell
                
            case 2: // NOTES
                let cell = tableView.dequeueReusableCell(
                    withIdentifier: "DescriptionCell"
                ) as! InspectionDescriptionCell
                if let insp = latestInspection {
                    cell.configure(title: "Notes", content: insp.notes ?? "")
                } else {
                    cell.configure(title: "Notes", content: "...")
                }
                cell.isUserInteractionEnabled = false
                
                if isSkeletonLoading { cell.showSkeleton() }
                else { cell.hideSkeleton() }
                
                return cell
                
            case 3: // MEASUREMENTS
                let cell = tableView.dequeueReusableCell(
                    withIdentifier: "MeasurementsCell"
                ) as! InspectionMeasurementCell
                if let insp = latestInspection { cell.configure(with: insp) }
                cell.isUserInteractionEnabled = false
                
                if isSkeletonLoading { cell.showSkeleton() }
                else { cell.hideSkeleton() }
                
                return cell
                
            case 4: // MEDIA
                let cell = tableView.dequeueReusableCell(
                    withIdentifier: "InspectionMediaCell"
                ) as! InspectionMediaCell
                if let insp = latestInspection { cell.configure(with: insp) }
                
                if isSkeletonLoading { cell.showSkeleton() }
                else { cell.hideSkeleton() }
                
                return cell
                
            default:
                return UITableViewCell()
            }
            
            
            // ACTIONS
        case 2:
            let cell = tableView.dequeueReusableCell(
                withIdentifier: "InspectionActionsCell"
            ) as! InspectionActionsCell
            return cell
            
        default:
            return UITableViewCell()
        }
    }
    private func openCameraFlow() {
        AIPrivacyConsentManager.shared.presentConsentIfNeeded(for: .crackDetection, from: self) { [weak self] agreed in
            guard let self = self, agreed else { return }

            CameraPermissionHelper.checkCameraPermission(from: self) { [weak self] granted in
                guard let self = self, granted else { return }

                let scannerVC = CrackDetectionViewController()
                
                if let anchorID = self.latestInspection?.anchorID,
                   let anchor = AnchorStore.shared.load(for: anchorID) {
                    scannerVC.targetAnchor = anchor
                }
                
                scannerVC.onScanCompleted = { [weak self] result in
                    self?.performSegue(withIdentifier: "ShowNewInspection", sender: result)
                }
                scannerVC.modalPresentationStyle = .fullScreen
                self.present(scannerVC, animated: true)
            }
        }
    }
    
    

    
    
    
    override func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat {
        
        if indexPath.section == 0 && indexPath.row == 0 { return 290 }
        
        if !isHistorical && indexPath.section == 0 && indexPath.row == 1 { return 88 }
        
        if indexPath.section == 1 {
            let hasNotes = latestInspection?.notes != nil && !(latestInspection?.notes?.isEmpty ?? true)
            var rowType: Int = indexPath.row
            if !hasNotes && indexPath.row >= 2 {
                rowType += 1
            }
            
            switch rowType {
            case 0: return 88
            case 1, 2:
                // Return automatic dimension, but with a reasonable estimated minimum
                return UITableView.automaticDimension
            case 3: return 104
            case 4: return 270
            default: return UITableView.automaticDimension
            }
        }
        
        if !isHistorical && indexPath.section == 2 && indexPath.row == 0 { return 86 }
        
        if isHistorical && indexPath.section == 1 {
            let hasNotes = historicalInspection?.notes != nil && !(historicalInspection?.notes?.isEmpty ?? true)
            var rowType: Int = indexPath.row
            if !hasNotes && indexPath.row >= 2 {
                rowType += 1
            }
            
            switch rowType {
            case 0: return 88
            case 1, 2: return UITableView.automaticDimension
            case 3: return 104
            case 4: return 270
            default: return UITableView.automaticDimension
            }
        }
        
        if isHistorical {
            if indexPath.section == 0 { return 300 }
            return UITableView.automaticDimension
        }
        
        return UITableView.automaticDimension
    }
    
    // TAP → INSPECTION HISTORY
    override func tableView(_ tableView: UITableView,
                            didSelectRowAt indexPath: IndexPath) {
        
        guard !isSkeletonLoading else { return }
        
        if !isHistorical &&
            indexPath.section == 0 &&
            indexPath.row == 1 {
            performSegue(withIdentifier: "goToInspectionHistory", sender: self)
        }
    }
    
    override func tableView(_ tableView: UITableView, willDisplay cell: UITableViewCell, forRowAt indexPath: IndexPath) {
        cell.selectionStyle = .none
    }
}
