import UIKit
import Supabase

class GenerateReportTableViewController: UITableViewController {

    // MARK: - Data
    private var reports: [Report] = []
    private var projects: [Project] = []

    @IBOutlet weak var genrateReportButton: UIBarButtonItem!
    var selectedProject: Project?
    private var selectedReportType: ReportType?
    private var selectedDateRange: DateRange?
    private var selectedFileFormat: FileFormat?
    private var isDataLoaded = false

    private var availableDateRanges: [DateRange] = []
    private var hasActiveCracks: Bool = true // Default to true so it doesn't show prematurely
    private var isCheckingCracks: Bool = false
    
    // MARK: - AI State
    private var aiInsight: AIInsight?
    private var isAnalyzing: Bool = false
    private var isGenerating: Bool = false


    // MARK: - Lifecycle
    override func viewDidLoad() {
        super.viewDidLoad()
        genrateReportButton.isEnabled = false
        genrateReportButton.target = self
        genrateReportButton.action = #selector(generateReportPressed)

        title = "Generate Report"
        
        navigationItem.rightBarButtonItem = genrateReportButton

        tableView.separatorStyle = .none
        tableView.allowsSelection = false
        tableView.rowHeight = UITableView.automaticDimension
        tableView.estimatedRowHeight = 140

        loadInitialData()
    }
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
    
    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
    }
    
    private func loadInitialData() {

        Task {
            do {
                let fetchedReports = try await DataService.shared.fetchReports()
                let fetchedProjects = try await DataService.shared.fetchProjects()
                
                await MainActor.run {
                    self.reports = fetchedReports
                    self.projects = fetchedProjects
                    self.tableView.reloadData()
                    
                    // Handle pre-selected project
                    if let project = self.selectedProject {
                        self.setupProjectData(for: project)
                    }
                    
                    self.isDataLoaded = true
                }
            } catch {
                print("Error loading data: \(error)")
                await MainActor.run {
                }
            }
        }
    }

    @objc private func generateReportPressed() {
        // Guest Mode Restriction
        if AuthService.shared.isGuestUser {
            GuestAccessManager.shared.showGuestAccessAlert(on: self)
            return
        }
        
        guard !isGenerating else { return }
        guard let project = selectedProject,
              let range = selectedDateRange,
              let type = selectedReportType,
              let format = selectedFileFormat else { return }
        
        isGenerating = true
        self.navigationItem.leftBarButtonItem?.isEnabled = false
        self.isModalInPresentation = true
        self.showLinearLoader()
        updateGenerateButtonState()
        
        Task {
            if self.aiInsight == nil {
                do {
                    let inspections = try await DataService.shared.fetchInspections(for: project.id)
                    let insight = try await AIEngine.shared.analyze(inspections: inspections)
                    await MainActor.run {
                        self.aiInsight = insight
                    }
                } catch {
                    print("AI Analysis Failed during generation: \(error)")
                }
            }
            
            do {
                var shareableLink: String? = nil
                
                if format == .pdf {
                    // 1. Fetch data concurrently
                    async let inspectionsTask = DataService.shared.fetchInspections(for: project.id)
                    async let currentUserTask = AuthService.shared.getCurrentUser()
                    
                    let (inspections, currentUser) = try await (inspectionsTask, currentUserTask)
                    let userProfile = try await DataService.shared.fetchUserProfile(userId: currentUser.id)
                    
                    // 2. Generate PDF locally
                    let tempReport = Report(
                        projectID: project.id,
                        reportType: type,
                        dateRange: range,
                        generatedDate: Date(),
                        fileFormat: format,
                        shareableLink: nil,
                        aiInsights: self.aiInsight,
                        downloadCount: 0
                    )
                    
                    if let pdfLocalURL = await PDFGenerator.generateReportPDF(
                        report: tempReport,
                        project: project,
                        inspectorName: "\(userProfile.firstName) \(userProfile.lastName)",
                        inspections: inspections
                    ) {
                        // 3. Upload to Supabase Storage
                        let pdfData = try Data(contentsOf: pdfLocalURL)
                        shareableLink = try await StorageService.shared.uploadPDF(
                            pdfData,
                            fileName: "Report-\(tempReport.id.uuidString).pdf"
                        )
                    }
                }
                
                // 4. Save metadata to Supabase DB
                let finalReport = Report(
                    projectID: project.id,
                    reportType: type,
                    dateRange: range,
                    generatedDate: Date(),
                    fileFormat: format,
                    shareableLink: shareableLink,
                    aiInsights: self.aiInsight,
                    downloadCount: 0
                )
                
                _ = try await DataService.shared.createReport(report: finalReport)
                await Datafunctions.shared.updateUserStatistics()
                
                await MainActor.run {
                    self.isGenerating = false
                    self.hideLinearLoader()
                    self.isModalInPresentation = false
                    self.navigationItem.leftBarButtonItem?.isEnabled = true
                    self.updateGenerateButtonState()
                    
                    let alert = UIAlertController(title: "Success", message: "Report generated successfully!", preferredStyle: .alert)
                    alert.addAction(UIAlertAction(title: "OK", style: .default) { _ in
                        NotificationCenter.default.post(name: NSNotification.Name("ReportsUpdated"), object: nil)
                        self.dismiss(animated: true)
                    })
                    self.present(alert, animated: true)
                }
            } catch {
                await MainActor.run {
                    self.isGenerating = false
                    self.hideLinearLoader()
                    self.isModalInPresentation = false
                    self.navigationItem.leftBarButtonItem?.isEnabled = true
                    self.updateGenerateButtonState()
                    
                    let nsError = error as NSError
                    var message = "Failed to generate report: \(error.localizedDescription)"
                    
                    #if targetEnvironment(simulator)
                    if nsError.code == NSURLErrorNetworkConnectionLost || nsError.code == NSURLErrorTimedOut {
                        message += "\n\nThis may be a Simulator networking issue. Please try again or test on a physical device."
                    }
                    #endif
                    
                    let alert = UIAlertController(title: "Error", message: message, preferredStyle: .alert)
                    alert.addAction(UIAlertAction(title: "OK", style: .default))
                    self.present(alert, animated: true)
                }
            }
        }
    }

    private func updateGenerateButtonState() {
        genrateReportButton.isEnabled = !isGenerating && (selectedProject != nil && selectedDateRange != nil && selectedReportType != nil && selectedFileFormat != nil)
    }
    
    private func fetchAIAnalysis(for project: Project) {
        isAnalyzing = true
        aiInsight = nil
        
        Task {
            do {
                // Fetch real inspections from Supabase for AI analysis
                let inspections = try await DataService.shared.fetchInspections(for: project.id)
                let insight = try await AIEngine.shared.analyze(inspections: inspections)
                
                await MainActor.run {
                    self.aiInsight = insight
                    self.isAnalyzing = false
                    
                    // Update selection based on new insight
                    self.suggestParameters()
                }
            } catch {
                print("AI Analysis Failed: \(error)")
                await MainActor.run {
                    self.isAnalyzing = false
                }
            }
        }
    }

    private func suggestParameters() {
        guard let insight = aiInsight else { return }
        let suggestion = AIEngine.shared.suggestReportParameters(from: insight)
        
        // Stop auto-selecting report type as per user request
        // self.selectedReportType = suggestion.type
        self.selectedFileFormat = suggestion.format
        self.tableView.reloadRows(at: [IndexPath(row: 1, section: 0)], with: .none)
    }

    // MARK: - Table Structure
    override func numberOfSections(in tableView: UITableView) -> Int {
        // Always show 1 section so the form is visible immediately (projects populate in background)
        hideEmptyState()
        return 1
    }

    override func tableView(_ tableView: UITableView,
                            numberOfRowsInSection section: Int) -> Int {
        if let project = selectedProject {
            // If we are actively checking or if we know we have cracks, show the normal form
            if isCheckingCracks || hasActiveCracks {
                hideEmptyState()
                return 3
            } else {
                showEmptyState(message: "No active cracks found.\nAdd a new crack to generate reports.")
                return 1 // Only show project selector
            }
        }
        
        hideEmptyState()
        return 3
    }
    
    // MARK: - Empty State
    private func showEmptyState(message: String) {
        let emptyLabel = UILabel()
        emptyLabel.text = message
        emptyLabel.textColor = .secondaryLabel
        emptyLabel.textAlignment = .center
        emptyLabel.numberOfLines = 0
        emptyLabel.font = .preferredFont(forTextStyle: .headline)
        
        let containerView = UIView(frame: CGRect(x: 0, y: 0, width: tableView.bounds.width, height: tableView.bounds.height))
        emptyLabel.translatesAutoresizingMaskIntoConstraints = false
        containerView.addSubview(emptyLabel)
        
        NSLayoutConstraint.activate([
            emptyLabel.centerXAnchor.constraint(equalTo: containerView.centerXAnchor),
            // Offset slightly below the project selector cell or in center if no projects
            emptyLabel.centerYAnchor.constraint(equalTo: containerView.topAnchor, constant: projects.isEmpty ? 360 : 250) 
        ])
        
        tableView.backgroundView = containerView
    }
    
    private func hideEmptyState() {
        tableView.backgroundView = nil
    }

    // MARK: - Cells
    override func tableView(_ tableView: UITableView,
                            cellForRowAt indexPath: IndexPath) -> UITableViewCell {

        switch indexPath.row {

        // SELECT PROJECT
        case 0:
            let cell = tableView.dequeueReusableCell(
                withIdentifier: "SelectProjectCell",
                for: indexPath
            ) as! ProjectReportSelectTableViewCell

            cell.configure(with: projects, selected: selectedProject)

            cell.onSelect = { [weak self] project in
                guard let self else { return }
                self.setupProjectData(for: project)
            }

            return cell

        //  REPORT TYPE
        case 1:
            let cell = tableView.dequeueReusableCell(
                withIdentifier: "ReportTypeCell",
                for: indexPath
            ) as! ReportTypeTableViewCell
            
            cell.configure(selected: selectedReportType)
            
            cell.onSelect = { [weak self] type in
                guard let self else { return }
                self.selectedReportType = type
                self.updateGenerateButtonState()
            }
            
            return cell

        case 2:
            let cell = tableView.dequeueReusableCell(
                withIdentifier: "DateRangeCell",
                for: indexPath
            ) as! DateRangeTableViewCell

            cell.configure(
                with: availableDateRanges,
                selected: selectedDateRange
            )

            cell.onSelect = { [weak self] range in
                guard let self else { return }
                self.selectedDateRange = range
                self.updateGenerateButtonState()
                self.tableView.reloadData()
            }

            return cell

        default:
            return UITableViewCell()
        }
    }

    @IBAction func dismissPressed(_ sender: UIBarButtonItem) {
        dismiss(animated: true)
    }
    
    override func tableView(_ tableView: UITableView,
                            heightForRowAt indexPath: IndexPath) -> CGFloat {

        switch indexPath.row {
        case 0: return 130
        case 1: return 220
        case 2: return 150
        case 3: return 80
        default:
            return UITableView.automaticDimension
        }
    }
    
    // MARK: - Helper
    private func setupProjectData(for project: Project) {
        self.selectedProject = project
        self.selectedDateRange = nil
        self.selectedReportType = nil // Explicitly clear to prevent auto-selection
        self.selectedFileFormat = .pdf // Default to PDF since UI for format is missing
        
        // Trigger AI Analysis in background IF they already consented, otherwise wait for Generate button
        if AIPrivacyConsentManager.shared.hasConsent(for: .reportGeneration) {
            fetchAIAnalysis(for: project)
        }
        
        self.isCheckingCracks = true
        self.tableView.reloadData()
        
        Task {
            do {
                //  Extract UNIQUE date ranges for selected project
                let allRanges = self.reports
                    .filter { $0.projectID == project.id }
                    .map { $0.dateRange }
                
                var uniqueRanges = Set(allRanges)
                
                //  Generate Synthetic Range from Inspections (if any)
                let inspections = try await DataService.shared.fetchInspections(for: project.id)
                let activeCracks = inspections.filter { $0.status != .resolved }
                
                await MainActor.run {
                    self.hasActiveCracks = !activeCracks.isEmpty
                    self.isCheckingCracks = false
                }
                
                if !inspections.isEmpty {
                    let sortedInspections = inspections.sorted { $0.date < $1.date }
                    if let firstDate = sortedInspections.first?.date, let lastDate = sortedInspections.last?.date {
                        // Create a range covering all inspections
                        let allTimeRange = DateRange(startDate: firstDate, endDate: lastDate)
                        uniqueRanges.insert(allTimeRange)
                    }
                }
                
                await MainActor.run {
                    // Deduplicate using Set (requires Hashable) & Sort by recent start date
                    self.availableDateRanges = Array(uniqueRanges).sorted { $0.startDate > $1.startDate }

                    self.updateGenerateButtonState()
                    self.tableView.reloadData()
                }
            } catch {
                print("Error fetching inspections for date range: \(error)")
                await MainActor.run {
                    self.isCheckingCracks = false
                    self.tableView.reloadData()
                }
            }
        }
    }

    private func setupSyncProgressBar() {}
}

