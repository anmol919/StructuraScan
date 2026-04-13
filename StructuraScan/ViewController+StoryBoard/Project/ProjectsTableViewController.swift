import UIKit
import Supabase

class ProjectsTableViewController: UITableViewController {
    
    private var allProjects: [Project] = []
    private var filteredProjects: [Project] = []
    private var inspectionsByProject: [UUID: [Inspection]] = [:]
    
    private var selectedSegment = 0
    private var currentSearchText = ""
    private var isDataLoaded = false
    private var isSkeletonLoading = false
    
    // Persistent UI components for reliable interaction
    private let searchBar: UISearchBar = {
        let sb = UISearchBar()
        sb.placeholder = "Search projects..."
        sb.backgroundImage = UIImage() // Remove bottom line
        sb.backgroundColor = .clear
        return sb
    }()
    
    private let segmentedControl: UISegmentedControl = {
        let sc = UISegmentedControl(items: ["All", "Active", "Pending", "Completed"])
        sc.selectedSegmentIndex = 0
        return sc
    }()
    
    private lazy var consolidatedHeaderView: UIView = {
        let outerView = UIView()
        outerView.backgroundColor = .systemBackground

        let container = UIStackView()
        container.axis = .vertical
        container.spacing = 0
        container.alignment = .fill
        container.distribution = .fill
        container.backgroundColor = .clear

        outerView.addSubview(container)
        container.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            container.topAnchor.constraint(equalTo: outerView.topAnchor),
            container.bottomAnchor.constraint(equalTo: outerView.bottomAnchor),
            container.leadingAnchor.constraint(equalTo: outerView.leadingAnchor),
            container.trailingAnchor.constraint(equalTo: outerView.trailingAnchor)
        ])

        // 1. Search Bar Area
        let searchContainer = UIView()
        searchContainer.addSubview(searchBar)
        searchBar.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            searchBar.topAnchor.constraint(equalTo: searchContainer.topAnchor),
            searchBar.bottomAnchor.constraint(equalTo: searchContainer.bottomAnchor),
            searchBar.leadingAnchor.constraint(equalTo: searchContainer.leadingAnchor, constant: 10),
            searchBar.trailingAnchor.constraint(equalTo: searchContainer.trailingAnchor, constant: -10),
            searchContainer.heightAnchor.constraint(equalToConstant: 60)
        ])
        container.addArrangedSubview(searchContainer)

        // 2. Segmented Control Area
        let filterContainer = UIView()
        filterContainer.addSubview(segmentedControl)
        segmentedControl.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            segmentedControl.topAnchor.constraint(equalTo: filterContainer.topAnchor, constant: 10),
            segmentedControl.bottomAnchor.constraint(equalTo: filterContainer.bottomAnchor, constant: -15),
            segmentedControl.leadingAnchor.constraint(equalTo: filterContainer.leadingAnchor, constant: 16),
            segmentedControl.trailingAnchor.constraint(equalTo: filterContainer.trailingAnchor, constant: -16),
            filterContainer.heightAnchor.constraint(equalToConstant: 70)
        ])
        container.addArrangedSubview(filterContainer)

        return outerView
    }()
    
   
    override func viewDidLoad() {
        super.viewDidLoad()
        
        tableView.separatorStyle = .none
        tableView.backgroundColor = .systemBackground
        
        // Remove default iOS 15+ spacing above section headers
        if #available(iOS 15.0, *) {
            tableView.sectionHeaderTopPadding = 0
        }
        
        // Setup persistent UI targets
        searchBar.delegate = self
        segmentedControl.addTarget(self, action: #selector(segmentedControlChanged), for: .valueChanged)
        
        NotificationCenter.default.addObserver(self, selector: #selector(dataDidChange), name: NSNotification.Name("DataDidChange"), object: nil)
        
        setupRefreshControl()
        
        if let addButton = navigationItem.rightBarButtonItem {
            addButton.target = self
            addButton.action = #selector(addProjectTapped)
        }
        
        loadData()
    }
    
    @objc private func segmentedControlChanged() {
        selectedSegment = segmentedControl.selectedSegmentIndex
        applyFilters()
    }
    
    private func setupRefreshControl() {
        refreshControl = UIRefreshControl()
        refreshControl?.addTarget(self, action: #selector(handleRefresh), for: .valueChanged)
    }
    
    @objc private func handleRefresh() {
        loadData()
    }
    
    @objc private func addProjectTapped() {
        if AuthService.shared.isGuestUser {
            GuestAccessManager.shared.showGuestAccessAlert(on: self)
            return
        }
        let storyboard = UIStoryboard(name: "Project", bundle: nil)
        if let nav = storyboard.instantiateViewController(withIdentifier: "NewProjectNavigationController") as? UINavigationController {
            nav.modalPresentationStyle = .pageSheet
            present(nav, animated: true)
        }
    }
    
    @objc private func dataDidChange() {
        loadData()
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        loadData()
        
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
    
    
    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        if segue.identifier == "goToProjectDetail",
           let destinationVC = segue.destination as? ProjectDetailTableViewController,
           let id = sender as? UUID {
            destinationVC.projectID = id
        }
    }
    
   
    private func loadData() {
        if !isDataLoaded {
            self.isSkeletonLoading = true
            self.tableView.reloadData()
        } else {
            // High-visibility loader for data refresh
            self.showLinearLoader()
        }
        
        Task {
            do {
                let projects = try await DataService.shared.fetchProjects()
                let allInspections = try await DataService.shared.fetchInspections()
                
                // Group inspections by projectID for stats
                var grouped: [UUID: [Inspection]] = [:]
                for inspection in allInspections {
                    grouped[inspection.projectID, default: []].append(inspection)
                }
                
                await MainActor.run {
                    self.allProjects = projects.sorted { $0.startDate > $1.startDate }
                    self.inspectionsByProject = grouped
                    self.applyFilters()
                    if !self.isDataLoaded {
                        self.isDataLoaded = true
                        self.isSkeletonLoading = false
                        self.tableView.reloadData()
                    }
                    self.hideLinearLoader()
                    self.refreshControl?.endRefreshing()
                }
            } catch {
                print("Failed to load projects: \(error)")
                await MainActor.run {
                    self.isSkeletonLoading = false
                    self.tableView.reloadData()
                    self.hideLinearLoader()
                    self.refreshControl?.endRefreshing()
                }
            }
        }
    }
    
   
    private func applyFilters() {
        // Show loader briefly to indicate "Filtering..."
        if !currentSearchText.isEmpty {
           self.showLinearLoader()
        }
        
        // Filter by selected segment (status)
        let statusFilter: ProjectStatus? = {
            switch selectedSegment {
            case 1: return .active
            case 2: return .pending
            case 3: return .completed
            default: return nil
            }
        }()
        
        filteredProjects = statusFilter == nil
        ? allProjects
        : allProjects.filter { $0.status == statusFilter! }
        
        // Apply search filter
        let search = currentSearchText.lowercased()
        if !search.isEmpty {
            filteredProjects = filteredProjects.filter {
                $0.name.lowercased().contains(search) ||
                $0.location.lowercased().contains(search)
            }
        }
        
        tableView.reloadData()
        
        // Brief animation to acknowledge search complete
        if !currentSearchText.isEmpty {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                self.hideLinearLoader()
            }
        }
    }
    
   
    // MARK: - Sections
    override func numberOfSections(in tableView: UITableView) -> Int {
        return 3       // Search bar, Segmented control, Projects
    }
    
    override func tableView(_ tableView: UITableView, viewForHeaderInSection section: Int) -> UIView? {
        if section == 0 {
            return consolidatedHeaderView
        }
        return nil
    }
    
    override func tableView(_ tableView: UITableView, heightForHeaderInSection section: Int) -> CGFloat {
        switch section {
        case 0: return 130 // 60 (Search) + 70 (Filters)
        default: return 0.1
        }
    }
    
    override func tableView(_ tableView: UITableView, heightForFooterInSection section: Int) -> CGFloat {
        return 0.1
    }
    
    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        switch section {
        case 0, 1: return 0 // Now combined in section 0 header
        case 2:
            if isSkeletonLoading { return 5 }
            // If we have no projects after filter, return 1 to show the dynamic empty state row
            return filteredProjects.isEmpty ? 1 : filteredProjects.count
        default: return 0
        }
    }
    
    private func showEmptyState() {
        // No longer using backgroundView for fixed empty state
        tableView.backgroundView = nil
        tableView.reloadData()
    }
    
    private func hideEmptyState() {
        tableView.backgroundView = nil
    }
    
    // MARK: - Cells
    override func tableView(_ tableView: UITableView,
                            cellForRowAt indexPath: IndexPath)
    -> UITableViewCell {
        
        switch indexPath.section {
        case 2:
            if isSkeletonLoading {
                let cell = tableView.dequeueReusableCell(withIdentifier: "projectCell", for: indexPath) as! ProjectTableViewCell
                cell.showCustomSkeleton()
                return cell
            }
            
            // Dynamic Empty State Row
            if filteredProjects.isEmpty {
                let emptyCell = UITableViewCell(style: .default, reuseIdentifier: "dynamicEmptyCell")
                emptyCell.backgroundColor = .clear
                emptyCell.selectionStyle = .none
                
                let mainStack = UIStackView()
                mainStack.axis = .vertical
                mainStack.alignment = .center
                mainStack.spacing = 20
                mainStack.translatesAutoresizingMaskIntoConstraints = false

                // Build illustration container
                let iconCircle = UIView()
                iconCircle.backgroundColor = UIColor(red: 1.0, green: 0.55, blue: 0.15, alpha: 0.12)
                iconCircle.layer.cornerRadius = 45
                iconCircle.translatesAutoresizingMaskIntoConstraints = false

                let iconView = UIImageView(image: UIImage(systemName: "folder.badge.questionmark"))
                iconView.tintColor = UIColor(red: 1.0, green: 0.55, blue: 0.15, alpha: 1.0)
                iconView.contentMode = .scaleAspectFit
                iconView.translatesAutoresizingMaskIntoConstraints = false
                
                iconCircle.addSubview(iconView)

                let titleLabel = UILabel()
                titleLabel.text = "No Projects Found"
                titleLabel.font = UIFont.systemFont(ofSize: 22, weight: .bold)
                titleLabel.textColor = .label
                titleLabel.textAlignment = .center

                let subtitleLabel = UILabel()
                switch selectedSegment {
                case 1: subtitleLabel.text = "No active projects found."
                case 2: subtitleLabel.text = "No pending projects found."
                case 3: subtitleLabel.text = "No completed projects found."
                default: subtitleLabel.text = "Tap the + button to create\nyour first project."
                }
                subtitleLabel.font = UIFont.systemFont(ofSize: 15, weight: .regular)
                subtitleLabel.textColor = .secondaryLabel
                subtitleLabel.textAlignment = .center
                subtitleLabel.numberOfLines = 2
                
                let textStack = UIStackView(arrangedSubviews: [titleLabel, subtitleLabel])
                textStack.axis = .vertical
                textStack.alignment = .center
                textStack.spacing = 8

                mainStack.addArrangedSubview(iconCircle)
                mainStack.addArrangedSubview(textStack)

                emptyCell.contentView.addSubview(mainStack)

                NSLayoutConstraint.activate([
                    mainStack.centerXAnchor.constraint(equalTo: emptyCell.contentView.centerXAnchor),
                    mainStack.centerYAnchor.constraint(equalTo: emptyCell.contentView.centerYAnchor),
                    mainStack.leadingAnchor.constraint(greaterThanOrEqualTo: emptyCell.contentView.leadingAnchor, constant: 32),
                    mainStack.trailingAnchor.constraint(lessThanOrEqualTo: emptyCell.contentView.trailingAnchor, constant: -32),
                    
                    iconCircle.widthAnchor.constraint(equalToConstant: 90),
                    iconCircle.heightAnchor.constraint(equalToConstant: 90),

                    iconView.centerXAnchor.constraint(equalTo: iconCircle.centerXAnchor),
                    iconView.centerYAnchor.constraint(equalTo: iconCircle.centerYAnchor),
                    iconView.widthAnchor.constraint(equalToConstant: 42),
                    iconView.heightAnchor.constraint(equalToConstant: 42)
                ])

                return emptyCell
            }
            
            let cell = tableView.dequeueReusableCell(withIdentifier: "projectCell", for: indexPath) as! ProjectTableViewCell
            cell.hideCustomSkeleton()
            
            let project = filteredProjects[indexPath.row]
            let inspections = inspectionsByProject[project.id] ?? []
            let resolved = inspections.filter { $0.status == .resolved }.count
            let critical = inspections.filter { $0.severity == .critical && $0.status != .resolved }.count
            let lastDate = inspections.map { $0.date }.max().map { Datafunctions.shared.formatDate($0) } ?? "—"
            
            cell.configure(
                name: project.name,
                location: project.location,
                status: project.status,
                resolved: resolved,
                total: inspections.count,
                critical: critical,
                lastDate: lastDate,
                imageUrl: project.imageUrl
            )
            return cell
            
        default:
            return UITableViewCell()
        }
    }
    
   
    override func tableView(_ tableView: UITableView,
                            didSelectRowAt indexPath: IndexPath) {
        
        tableView.deselectRow(at: indexPath, animated: true)

        guard !isSkeletonLoading else { return }
        
        if indexPath.section == 2 {
            // Don't allow selection of empty state row
            guard !filteredProjects.isEmpty else { return }
            
            let project = filteredProjects[indexPath.row]
            performSegue(withIdentifier: "goToProjectDetail", sender: project.id)
        }
    }
    
    override func tableView(_ tableView: UITableView, trailingSwipeActionsConfigurationForRowAt indexPath: IndexPath) -> UISwipeActionsConfiguration? {
        guard !isSkeletonLoading else { return nil }
        
        if indexPath.section == 2 && !filteredProjects.isEmpty {
            let deleteAction = UIContextualAction(style: .destructive, title: "Delete") { [weak self] (action, view, completionHandler) in
                guard let self = self else { return }
                
                let projectToDelete = self.filteredProjects[indexPath.row]
                self.confirmDeleteProject(projectToDelete, at: indexPath, completionHandler: completionHandler)
            }
            deleteAction.image = UIImage(systemName: "trash")
            deleteAction.backgroundColor = .systemRed

            return UISwipeActionsConfiguration(actions: [deleteAction])
        }
        return nil
    }
    
    private func confirmDeleteProject(_ project: Project, at indexPath: IndexPath, completionHandler: @escaping (Bool) -> Void) {
        let alert = UIAlertController(
            title: "Delete Project",
            message: "Are you sure you want to delete this project? All associated reports and cracks will also be deleted. This action cannot be undone.",
            preferredStyle: .alert
        )
        
        let cancelAction = UIAlertAction(title: "Cancel", style: .default) { _ in
            completionHandler(false)
        }
        
        let deleteAction = UIAlertAction(title: "Delete", style: .destructive) { [weak self] _ in
            self?.performDeleteProject(project, at: indexPath, completionHandler: completionHandler)
        }
        
        alert.addAction(cancelAction)
        alert.addAction(deleteAction)
        
        present(alert, animated: true)
    }

    private func performDeleteProject(_ project: Project, at indexPath: IndexPath, completionHandler: @escaping (Bool) -> Void) {
        self.showLoader()
        
        Task {
            do {
                try await DataService.shared.deleteProject(projectId: project.id)
                
                if let index = self.allProjects.firstIndex(where: { $0.id == project.id }) {
                    self.allProjects.remove(at: index)
                }
                
                await MainActor.run {
                    self.applyFilters()
                    self.hideLoader()
                    NotificationCenter.default.post(name: NSNotification.Name("DataDidChange"), object: nil)
                    completionHandler(true)
                }
            } catch {
                await MainActor.run {
                    self.hideLoader()
                    let alert = UIAlertController(title: "Error", message: "Could not delete project: \(error.localizedDescription)", preferredStyle: .alert)
                    alert.addAction(UIAlertAction(title: "OK", style: .default))
                    self.present(alert, animated: true)
                    completionHandler(false)
                }
            }
        }
    }
    
  
    override func tableView(_ tableView: UITableView,
                            heightForRowAt indexPath: IndexPath) -> CGFloat {
        
        switch indexPath.section {
        case 0, 1: return 0       // Content moved to headers
        case 2: 
            if filteredProjects.isEmpty && !isSkeletonLoading {
                return 280 // Centered empty state illustration
            }
            return 170     // Normal project row
        default: return 44
        }
    }
}


extension ProjectsTableViewController: UISearchBarDelegate {
    
    func searchBar(_ searchBar: UISearchBar, textDidChange text: String) {
        currentSearchText = text
        applyFilters()
    }
    
    func searchBarSearchButtonClicked(_ searchBar: UISearchBar) {
        searchBar.resignFirstResponder()
    }
}

