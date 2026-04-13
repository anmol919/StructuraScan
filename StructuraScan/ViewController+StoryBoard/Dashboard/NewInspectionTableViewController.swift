import UIKit
import Supabase

enum InspectionMode {
    case new
    case reinspection
}

protocol InspectionUpdateDelegate: AnyObject {
    func inspectionDidUpdate()
}

class NewInspectionTableViewController: UITableViewController {
    
    // MARK: - Passed Data
    var capturedImage: UIImage?
    var selectedProject: Project?
    var mode: InspectionMode = .new
    var existingInspectionID: UUID?
    var existingInspection: Inspection?
    
    var autoLength: Double?
    var autoWidth: Double?
    var anchorID: UUID?
    var anchorData: [SIMD3<Float>]?
    
    // Store measurements persistently so table reloads don't lose them
    private var storedAutoLength: Double?
    private var storedAutoWidth: Double?

    private var projects: [Project] = []
    private var isDataLoaded = false
    private var isSkeletonLoading = false
    
    weak var delegate: InspectionUpdateDelegate?

    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        
        if AuthService.shared.isGuestUser {
            DispatchQueue.main.async { [weak self] in
                self?.dismiss(animated: false)
                if let pvc = self?.presentingViewController {
                    GuestAccessManager.shared.showGuestAccessAlert(on: pvc)
                }
            }
            return
        }
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        
        tableView.separatorStyle = .none
        tableView.showsVerticalScrollIndicator = false
        tableView.estimatedRowHeight = 200
        tableView.rowHeight = UITableView.automaticDimension
        self.navigationItem.title = "New Crack"
        
        // Cache the AR measurements now so reloads don't lose them
        storedAutoLength = (autoLength ?? 0) > 0 ? autoLength : nil
        storedAutoWidth = (autoWidth ?? 0) > 0 ? autoWidth : nil
        
        loadProjects()
        
        NotificationCenter.default.addObserver(self, selector: #selector(handleDataDidChange), name: NSNotification.Name("DataDidChange"), object: nil)
    }
    
    deinit {
        NotificationCenter.default.removeObserver(self)
    }
    
    @objc private func handleDataDidChange() {
        if !projects.isEmpty {
            // Already initialized, silently fetch update or wait
             loadProjects()
        } else {
             loadProjects()
        }
    }
    
    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
    }
    
    private func loadProjects() {
        if !isDataLoaded { 
            self.isSkeletonLoading = true
            self.tableView.reloadData()
        }
        
        Task {
            do {
                self.projects = try await DataService.shared.fetchProjects()
                await MainActor.run {
                    self.tableView.reloadData()
                    self.isSkeletonLoading = false
                    self.isDataLoaded = true
                }
            } catch {
                print("Failed to load projects for selection: \(error)")
                await MainActor.run {
                    self.isSkeletonLoading = false
                    self.tableView.reloadData()
                }
            }
        }
    }
    
    private func presentNewProject() {
        let storyboard = UIStoryboard(name: "Project", bundle: nil)
        if let nav = storyboard.instantiateViewController(withIdentifier: "NewProjectNavigationController") as? UINavigationController {
            nav.modalPresentationStyle = .pageSheet
            present(nav, animated: true)
        }
    }
    
    // MARK: - Table Structure
    override func numberOfSections(in tableView: UITableView) -> Int {
        return 1
    }
    
    override func tableView(_ tableView: UITableView,
                            numberOfRowsInSection section: Int) -> Int {
        return 3
    }
    
    // MARK: - Cells
    override func tableView(_ tableView: UITableView,
                            cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        
        switch indexPath.row {
            
            
        case 0:
            let cell = tableView.dequeueReusableCell(
                withIdentifier: "SelectProjectCell",
                for: indexPath
            ) as! SelectProjectTableViewCell
            
            if isSkeletonLoading {
                cell.showSkeleton()
                return cell
            }
            cell.hideSkeleton()
            
            cell.configure(with: projects, selected: selectedProject)
            
            cell.onSelect = { [weak self] project in
                self?.selectedProject = project
            }
            
            cell.onCreateNewProject = { [weak self] in
                self?.presentNewProject()
            }
            
            return cell
            
            
        case 1:
            let cell = tableView.dequeueReusableCell(
                withIdentifier: "CrackImageCell",
                for: indexPath
            ) as! ImageCaptureCell
            
            cell.configure(with: capturedImage)
            return cell
            
            
        default:
            let cell = tableView.dequeueReusableCell(
                withIdentifier: "InspectionDetailsCell",
                for: indexPath
            ) as! InspectionDetailsCell
            
            if mode == .reinspection {
                cell.configure(with: existingInspection)
                // Overwrite the old existing inspection measurements with the new freshly scanned values!
                cell.configure(autoLength: storedAutoLength, autoWidth: storedAutoWidth)
            } else {
                cell.configure(autoLength: storedAutoLength, autoWidth: storedAutoWidth)
            }
            
            
            if isSkeletonLoading { cell.showSkeleton() }
            else { cell.hideSkeleton() }
            
            return cell
        }
    }
    
    // MARK: - Heights
    override func tableView(_ tableView: UITableView,
                            heightForRowAt indexPath: IndexPath) -> CGFloat {
        
        switch indexPath.row {
        case 0: return 130
        case 1: return 300
        case 2: return 800
        default:
            return UITableView.automaticDimension
        }
    }
    
    @IBAction func dismissPressed(_ sender: UIBarButtonItem) {
        dismiss(animated: true)
    }
    // MARK: - Save Inspection
    @IBAction func saveInspectionTapped(_ sender: UIBarItem) {
        // Guest Mode Restriction
        if AuthService.shared.isGuestUser {
            GuestAccessManager.shared.showGuestAccessAlert(on: self)
            return
        }
        
        let indexPath = IndexPath(row: 2, section: 0)
        
        guard let detailsCell = tableView.cellForRow(at: indexPath) as? InspectionDetailsCell else {
            return
        }
        
        var missingFields: [String] = []
        
        if selectedProject == nil { missingFields.append("Project") }
        if detailsCell.locationTextField.text?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ?? true { missingFields.append("Location") }
        if detailsCell.selectedCrackType == nil { missingFields.append("Crack Type") }
        if detailsCell.lengthTextField.text?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ?? true { missingFields.append("Length") }
        if detailsCell.widthTextField.text?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ?? true { missingFields.append("Width") }
        
        if !missingFields.isEmpty {
            let message = "Please provide values for the following required fields:\n" + missingFields.joined(separator: ", ")
            let alert = UIAlertController(title: "Missing Information", message: message, preferredStyle: .alert)
            alert.addAction(UIAlertAction(title: "OK", style: .default))
            present(alert, animated: true)
            return
        }
        
        guard let project = selectedProject,
              let location = detailsCell.locationTextField.text?.trimmingCharacters(in: .whitespacesAndNewlines),
              let crackType = detailsCell.selectedCrackType,
              let lengthText = detailsCell.lengthTextField.text, let length = Double(lengthText),
              let widthText = detailsCell.widthTextField.text, let width = Double(widthText) else {
            let alert = UIAlertController(title: "Invalid Data", message: "Please enter valid numeric values for Length and Width.", preferredStyle: .alert)
            alert.addAction(UIAlertAction(title: "OK", style: .default))
            present(alert, animated: true)
            return
        }
        
        let severity = detailsCell.selectedSeverityLevel
        let customDescText = detailsCell.notesTextView.text?.trimmingCharacters(in: .whitespacesAndNewlines)
        let finalDescription = mode == .new ? "\(crackType.rawValue) crack detected at \(location)" : "Re-Scanned: Crack at \(location)"
        let finalNotes = (customDescText != nil && !customDescText!.isEmpty) ? customDescText! : nil
        
        // Disable interaction
        self.navigationItem.rightBarButtonItem?.isEnabled = false
        self.navigationItem.leftBarButtonItem?.isEnabled = false
        self.isModalInPresentation = true
        self.showLinearLoader()
        
        Task {
            do {
                // 1. Upload image if exists
                var imageUrls: [String] = []
                if let image = capturedImage, let imageData = image.jpegData(compressionQuality: 0.8) {
                    let url = try await StorageService.shared.uploadImage(imageData, bucket: "images")
                    imageUrls.append(url)
                }
                
                switch mode {
                case .new:
                    let newInspection = Inspection(
                        projectID: project.id,
                        date: Date(),
                        location: location,
                        crackType: crackType,
                        severity: severity,
                        length: length,
                        width: width,
                        depth: 0.0, // Default depth
                        description: finalDescription,
                        notes: finalNotes,
                        imageUrls: imageUrls.isEmpty ? nil : imageUrls,
                        status: .pendingReview,
                        anchorID: anchorID
                    )
                    _ = try await DataService.shared.createInspection(inspection: newInspection)
                    if let anchorID = anchorID {
                        AnchorStore.shared.commitPendingWorldMap(for: anchorID)
                    }
                    
                case .reinspection:
                    // If no new image captured, reuse existing one
                    var finalImageUrls = imageUrls
                    if finalImageUrls.isEmpty, let existing = existingInspection {
                        finalImageUrls = existing.imageUrls ?? []
                    }
                    
                    // Create a NEW inspection record even for re-inspection to preserve history
                    let newInspection = Inspection(
                        projectID: project.id,
                        date: Date(),
                        location: location,
                        crackType: crackType,
                        severity: severity,
                        length: length,
                        width: width,
                        depth: 0.0,
                        description: finalDescription,
                        notes: finalNotes,
                        imageUrls: finalImageUrls.isEmpty ? nil : finalImageUrls,
                        status: .pendingReview,
                        anchorID: anchorID
                    )
                    _ = try await DataService.shared.createInspection(inspection: newInspection)
                    if let anchorID = anchorID {
                        AnchorStore.shared.commitPendingWorldMap(for: anchorID)
                    }
                }
                
                await MainActor.run {
                    self.hideLinearLoader()
                    self.isModalInPresentation = false
                    NotificationCenter.default.post(name: NSNotification.Name("DataDidChange"), object: nil)
                    
                    let message = self.mode == .new ? "Crack added successfully!" : "Crack re-scanned successfully!"
                    let alert = UIAlertController(title: "Success", message: message, preferredStyle: .alert)
                    alert.addAction(UIAlertAction(title: "OK", style: .default) { [weak self] _ in
                        guard let self = self else { return }
                        self.dismiss(animated: true) {
                            // Reload parent AFTER modal is fully dismissed so it's visible
                            self.delegate?.inspectionDidUpdate()
                        }
                    })
                    self.present(alert, animated: true)
                }
                
            } catch {
                print("Failed to save inspection: \(error)")
                await MainActor.run {
                    self.hideLinearLoader()
                    self.isModalInPresentation = false
                    self.navigationItem.rightBarButtonItem?.isEnabled = true
                    self.navigationItem.leftBarButtonItem?.isEnabled = true
                }
            }
        }
    }

    
}
