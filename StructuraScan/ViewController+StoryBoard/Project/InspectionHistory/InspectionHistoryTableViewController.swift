//
//  InspectionHistoryTableViewController.swift
//  StructuraScan
//
//  Created by Vasu_SKH on 10/12/25.
//



import UIKit

class InspectionHistoryTableViewController: UITableViewController {

   
    var latestInspectionID: UUID?
    private var isDataLoaded = false
    private var isSkeletonLoading = false
    
    // Data Sources
    var inspectionList: [Inspection] = []
    var items: [HistoryDisplayItem] = []
    
    // For local fetching
    var location: String?
    var projectID: UUID?

    enum HistoryDisplayItem {
        case inspection(Inspection, isLatest: Bool)
    }

   
    override func viewDidLoad() {
        super.viewDidLoad()

        setupNavigationTitle()
        
        // Match Home Screen styling
        tableView.backgroundColor = .systemGroupedBackground
        tableView.separatorStyle = .none
        tableView.contentInset = UIEdgeInsets(top: 8, left: 0, bottom: 20, right: 0)
        
        if #available(iOS 15.0, *) {
            tableView.sectionHeaderTopPadding = 0
        }
        
        // Setup Refresh Control
        refreshControl = UIRefreshControl()
        refreshControl?.addTarget(self, action: #selector(handleRefresh), for: .valueChanged)
        
        if inspectionList.isEmpty {
            fetchHistory(showLoader: false)
        } else {
            refreshDisplay()
        }
    }
    
    @objc private func handleRefresh() {
        fetchHistory(showLoader: false)
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        if location != nil && projectID != nil {
            fetchHistory()
        } else {
            refreshDisplay()
        }
    }
    
    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
    }
    
    private func fetchHistory(showLoader: Bool = true) {
        guard let location = location, let projectID = projectID else { 
            print("DEBUG: [History] Missing location or projectID (Location: \(String(describing: location)), ProjectID: \(String(describing: projectID)))")
            return 
        }
        
        print("DEBUG: [History] Starting fetch for location: '\(location)' in project: \(projectID)")
        
        if !isDataLoaded { 
            self.isSkeletonLoading = true 
            self.tableView.reloadData()
        }
        
        Task {
            do {
                let all = try await DataService.shared.fetchInspections(for: projectID, forceRefresh: true)
                
                // Normalizing for extremely robust matching
                let cleanStr = { (s: String) -> String in
                    return s.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
                }
                
                let targetLoc = cleanStr(location)
                let history = all.filter { cleanStr($0.location) == targetLoc }
                
                print("DEBUG: [History] Found \(history.count) historical records out of \(all.count) total project inspections")

                await MainActor.run {
                    self.inspectionList = history
                    self.isSkeletonLoading = false
                    self.refreshDisplay()
                    self.refreshControl?.endRefreshing()
                    self.isDataLoaded = true
                }
            } catch {
                print("DEBUG: [History] Failed to fetch history: \(error)")
                await MainActor.run {
                    self.refreshControl?.endRefreshing()
                    self.isSkeletonLoading = false
                    self.tableView.reloadData()
                }
            }
        }
    }

    private func setupNavigationTitle() {
        let titleLabel = UILabel()
        titleLabel.text = "Crack History"
        titleLabel.font = UIFont.systemFont(ofSize: 20, weight: .bold)
        titleLabel.textColor = .label
        navigationItem.titleView = titleLabel
    }

    private func refreshDisplay() {
        inspectionList.sort { $0.date > $1.date }
        latestInspectionID = inspectionList.first?.id
        buildHistoryList()
        tableView.reloadData()
    }

  
    func buildHistoryList() {
        items.removeAll()
        
        for (index, inspection) in inspectionList.enumerated() {
            items.append(.inspection(inspection, isLatest: index == 0))
        }
    }

   
    override func numberOfSections(in tableView: UITableView) -> Int { 1 }

    override func tableView(_ tableView: UITableView,
                            numberOfRowsInSection section: Int) -> Int {
        if isSkeletonLoading { return 5 }
        return items.count
    }

    override func tableView(_ tableView: UITableView, willDisplay cell: UITableViewCell, forRowAt indexPath: IndexPath) {
        cell.backgroundColor = .clear
        cell.selectionStyle = .none
    }
    
    override func tableView(_ tableView: UITableView,
                            cellForRowAt indexPath: IndexPath) -> UITableViewCell {

        let cell = tableView.dequeueReusableCell(
            withIdentifier: "HistoryCell",
            for: indexPath
        ) as! InspectionHistoryDetailCell

        if isSkeletonLoading {
            cell.showSkeleton()
            return cell
        }
        
        cell.hideSkeleton()
        
        // Defensive check to prevent index out of range crash
        guard indexPath.row < items.count else {
            print("DEBUG: [History] Row index out of bounds: \(indexPath.row) but items count is \(items.count)")
            return cell
        }
        
        let item = items[indexPath.row]

        switch item {
        case .inspection(let inspection, let isLatest):
            cell.configure(with: inspection, isLatest: isLatest)
            cell.chevronImageView.isHidden = isLatest // Arrow hidden for latest
            cell.selectionStyle = isLatest ? .none : .default
        }
        return cell
    }


    func severityColors(for severity: SeverityLevel) -> (background: UIColor, text: UIColor) {
        switch severity {
        case .critical, .high:
            return (.systemRed.withAlphaComponent(0.18), .systemRed)
        case .medium:
            return (.systemOrange.withAlphaComponent(0.18), .systemOrange)
        case .low:
            return (.systemGreen.withAlphaComponent(0.18), .systemGreen)
        }
    }

    // MARK: - Height
    override func tableView(_ tableView: UITableView,
                            heightForRowAt indexPath: IndexPath) -> CGFloat {
        return UITableView.automaticDimension
    }
    
    override func tableView(_ tableView: UITableView, estimatedHeightForRowAt indexPath: IndexPath) -> CGFloat {
        return 210
    }

    // MARK: - Tap Handling
    override func tableView(_ tableView: UITableView,
                            didSelectRowAt indexPath: IndexPath) {

        tableView.deselectRow(at: indexPath, animated: true)
        
        guard !isSkeletonLoading else { return }

        let item = items[indexPath.row]

        switch item {
        case .inspection(let insp, let isLatest):
            if isLatest { return } // Prevent loop for the latest scan
            
            let storyboard = UIStoryboard(name: "Project", bundle: nil)
            let vc = storyboard.instantiateViewController(
                withIdentifier: "CrackDetailTableViewController"
            ) as! CrackDetailTableViewController

            vc.isHistorical = true
            vc.historicalInspection = insp
            vc.projectID = insp.projectID
            vc.latestInspection = insp
            
            navigationController?.pushViewController(vc, animated: true)
        }
    }

}
