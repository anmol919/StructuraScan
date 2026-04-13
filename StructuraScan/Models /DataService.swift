import Foundation
import Supabase

struct DashboardData: Codable {
    let activeProjectsCount: Int
    let totalDefectsCount: Int
    let criticalIssuesCount: Int
    let activeIssues: [Inspection]
    let recentProjects: [Project]
    let recentScans: [Inspection]
    let allInspections: [Inspection]
    let allProjects: [Project]
}

struct ReportsWithProjects {
    let reports: [Report]
    let projectsMap: [UUID: Project]
}

class DataService {
    
    static let shared = DataService()
    private let client = SupabaseManager.shared.client
    
    // MARK: - In-Memory Cache
    private var cachedDashboard: DashboardData?
    private var cachedReportsWithProjects: ReportsWithProjects?
    private var cachedProjectsList: [Project]?
    private var cachedProjectsByID: [UUID: Project] = [:]
    private var cachedInspectionsByProject: [UUID: [Inspection]] = [:]
    private var cachedSingleInspections: [UUID: Inspection] = [:]
    private var lastCachedUserID: UUID?
    
    private var isGuest: Bool {
        return AuthService.shared.isGuestUser
    }
    
    // Cache freshness tracking
    private var lastDashboardFetch: Date?
    private var lastReportsFetch: Date?
    private var lastProjectsFetch: Date?
    private let cacheTTL: TimeInterval = 300 // 5 minutes
    
    private init() {
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleDataDidChange),
            name: NSNotification.Name("DataDidChange"),
            object: nil
        )
    }
    
    @objc private func handleDataDidChange() {
        invalidateCache()
    }
    
    func invalidateCache() {
        cachedDashboard = nil
        cachedReportsWithProjects = nil
        cachedProjectsList = nil
        cachedProjectsByID.removeAll()
        cachedInspectionsByProject.removeAll()
        cachedSingleInspections.removeAll()
        lastCachedUserID = nil
        lastDashboardFetch = nil
        lastReportsFetch = nil
        lastProjectsFetch = nil
        print("DEBUG: [DataService] Cache invalidated")
    }
    
    /// Call on sign-out to prevent the next logged-in user from seeing stale data.
    func clearAllCaches() {
        invalidateCache()
        
        // Also clear disk cache
        try? FileManager.default.removeItem(at: getDashboardDiskCacheURL())
        
        print("DEBUG: [DataService] All caches cleared on sign out.")
    }
    
    // MARK: - Disk Caching for Dashboard
    
    private func getDashboardDiskCacheURL() -> URL {
        let urls = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)
        let dir = urls[0].appendingPathComponent("DataCache")
        if !FileManager.default.fileExists(atPath: dir.path) {
            try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true, attributes: nil)
        }
        return dir.appendingPathComponent("DashboardData.json")
    }
    
    func getCachedDashboardData() -> DashboardData? {
        let fileURL = getDashboardDiskCacheURL()
        if let data = try? Data(contentsOf: fileURL),
           let dashboard = try? JSONDecoder().decode(DashboardData.self, from: data) {
            return dashboard
        }
        return nil
    }
    
    private func saveDashboardToDisk(_ data: DashboardData) {
        let fileURL = getDashboardDiskCacheURL()
        if let encoded = try? JSONEncoder().encode(data) {
            try? encoded.write(to: fileURL)
        }
    }
    
    // MARK: - Batch Dashboard Fetch (Single round-trip for the entire Home screen)
    
    func fetchDashboardData(forceRefresh: Bool = false) async throws -> DashboardData {
        if isGuest {
            return getEmptyDashboardData()
        }
        
        let currentUser = try await AuthService.shared.getCurrentUser()
        let currentUID = currentUser.id.uuidString.lowercased()
        
        // Invalidate if user changed
        if lastCachedUserID != currentUser.id {
            print("DEBUG: [DataService] User ID changed from \(String(describing: lastCachedUserID)) to \(currentUser.id). Invalidating cache.")
            invalidateCache()
            lastCachedUserID = currentUser.id
        }
        
        let isCacheFresh = lastDashboardFetch != nil && Date().timeIntervalSince(lastDashboardFetch!) < cacheTTL
        
        if !forceRefresh, let cached = cachedDashboard, isCacheFresh {
            print("DEBUG: [DataService] Returning fresh cached dashboard data")
            return cached
        }
        
        // If we have data but it's stale, we can still return it but the caller should probably refresh in background
        if !forceRefresh, let cached = cachedDashboard {
             print("DEBUG: [DataService] Returning stale cached dashboard data for instant view")
             // We return it, but maybe trigger a background fetch elsewhere or rely on the caller
             return cached
        }
        
        let allProjects: [Project] = try await client
            .from("projects")
            .select()
            .eq("user_id", value: currentUID)
            .execute()
            .value
        
        var projects = allProjects.filter { p in
            guard let owner = p.userID else { return false }
            return owner.uuidString.lowercased() == currentUID
        }
        
        let projectIds = projects.map { $0.id.uuidString }
        
        let allInspections: [Inspection]
        if projectIds.isEmpty {
            allInspections = []
        } else {
            allInspections = try await client
                .from("inspections")
                .select()
                .in("project_id", values: projectIds)
                .execute()
                .value
        }
        
        let activeStatuses: [InspectionStatus] = [.inProgress, .pendingReview, .monitoring]
        
        // Group by location to represent unique issues (cracks)
        let groupedByLocation = Dictionary(grouping: allInspections, by: { $0.location.lowercased().trimmingCharacters(in: .whitespaces) })
        let latestUniqueInspections = groupedByLocation.values.compactMap { $0.sorted(by: { $0.date > $1.date }).first }
        
        //  SELF-HEALING: Retroactively fix outdated historical project statuses
        let groupedByProject = Dictionary(grouping: latestUniqueInspections, by: { $0.projectID })
        for i in 0..<projects.count {
            let pid = projects[i].id
            let projectCracks = groupedByProject[pid] ?? []
            
            if !projectCracks.isEmpty {
                let hasMonitoring = projectCracks.contains { $0.status == .monitoring }
                let allResolved = projectCracks.allSatisfy { $0.status == .resolved }
                
                let targetStatus: ProjectStatus = hasMonitoring ? .pending : (allResolved ? .completed : .active)
                
                if projects[i].status != targetStatus {
                    projects[i].status = targetStatus // Fix immediately for UI
                    // Silently correct the database in background
                    Task.detached { try? await self.updateProjectStatus(projectID: pid, newStatus: targetStatus) }
                }
            }
        }
        
        let activeUniqueInspections = latestUniqueInspections.filter { activeStatuses.contains($0.status) }
        
        let activeProjectsCount = projects.filter { $0.status == .active }.count
        let totalDefectsCount = activeUniqueInspections.count
        let criticalIssuesCount = activeUniqueInspections.filter { $0.severity == .critical }.count
        
        let activeIssues = activeUniqueInspections
            .sorted { $0.date > $1.date }
            .prefix(3)
        
        let recentProjects = projects
            .sorted { $0.startDate > $1.startDate }
            .prefix(3)
        
        let recentScans = latestUniqueInspections
            .sorted { $0.date > $1.date }
            .prefix(3)
        
        let data = DashboardData(
            activeProjectsCount: activeProjectsCount,
            totalDefectsCount: totalDefectsCount,
            criticalIssuesCount: criticalIssuesCount,
            activeIssues: Array(activeIssues),
            recentProjects: Array(recentProjects),
            recentScans: Array(recentScans),
            allInspections: allInspections,
            allProjects: projects
        )
        
        // Clean caches before repopulating to prevent duplication on force refresh
        cachedDashboard = data
        cachedProjectsByID.removeAll()
        cachedInspectionsByProject.removeAll()
        
        for p in projects {
            cachedProjectsByID[p.id] = p
        }
        for insp in allInspections {
            cachedInspectionsByProject[insp.projectID, default: []].append(insp)
            cachedSingleInspections[insp.id] = insp
        }
        self.lastDashboardFetch = Date()
        
        // Persist to disk for instant next launch
        saveDashboardToDisk(data)
        
        return data
    }
    
    // MARK: - Batch Reports Fetch (Single round-trip for the Reports screen)
    
    func fetchReportsWithProjects(forceRefresh: Bool = false) async throws -> ReportsWithProjects {
        if isGuest {
            return ReportsWithProjects(reports: [], projectsMap: [:])
        }
        
        let currentUser = try await AuthService.shared.getCurrentUser()
        
        // Invalidate if user changed
        if lastCachedUserID != currentUser.id {
            print("DEBUG: [DataService] User ID changed. Invalidating cache.")
            invalidateCache()
            lastCachedUserID = currentUser.id
        }
        
        let isCacheFresh = lastReportsFetch != nil && Date().timeIntervalSince(lastReportsFetch!) < cacheTTL
        
        if !forceRefresh, let cached = cachedReportsWithProjects, isCacheFresh {
            print("DEBUG: [DataService] Returning fresh cached reports data")
            return cached
        }
        
        if !forceRefresh, let cached = cachedReportsWithProjects {
            print("DEBUG: [DataService] Returning stale cached reports data for instant view")
            return cached
        }
        let currentUID = currentUser.id.uuidString.lowercased()
        
        let allProjects: [Project] = try await client
            .from("projects")
            .select()
            .eq("user_id", value: currentUID)
            .execute()
            .value
        
        let projects = allProjects.filter { p in
            guard let owner = p.userID else { return false }
            return owner.uuidString.lowercased() == currentUID
        }
        
        let projectIds = projects.map { $0.id.uuidString }
        
        let reports: [Report]
        if projectIds.isEmpty {
            reports = []
        } else {
            reports = try await client
                .from("reports")
                .select()
                .in("project_id", values: projectIds)
                .order("generated_date", ascending: false)
                .execute()
                .value
        }
        
        var projectsMap: [UUID: Project] = [:]
        for p in projects {
            projectsMap[p.id] = p
        }
        
        let result = ReportsWithProjects(reports: reports, projectsMap: projectsMap)
        self.cachedReportsWithProjects = result
        self.lastReportsFetch = Date()
        return result
    }
    
    // MARK: - Generic Model Types conforming to Codable for Supabase
    // We map our existing Swift project structs with their respective Supabase table queries

    func fetchUserProfile(userId: UUID) async throws -> User {
        if isGuest {
            return getDemoUser()
        }
        
        print("DEBUG: [fetchUserProfile] Querying users table for id: \(userId.uuidString.lowercased())")
        
        // Fetch from custom `users` public table
        let users: [User] = try await client
            .from("users")
            .select()
            .eq("id", value: userId.uuidString.lowercased())
            .execute()
            .value
            
        print("DEBUG: [fetchUserProfile] Supabase returned \(users.count) user(s)")
        
        if let user = users.first {
            print("DEBUG: [fetchUserProfile] Loaded profile for: \(user.email)")
            return user
        } else {
            // Profile doesn't exist, meaning the user was deleted manually or data is corrupt.
            // Throw an error so SceneDelegate can log them out properly.
            print("DEBUG: [fetchUserProfile] No profile found for id: \(userId). Throwing error.")
            throw NSError(domain: "DataService", code: 404, userInfo: [NSLocalizedDescriptionKey: "Account Data Not Found. This account may have been previously deleted. Please create a new account."])
        }
    }

    // Create Custom User Profile
    
    // Check if a user profile exists by email (used for detecting deleted accounts)
    func userProfileExists(email: String) async -> Bool {
        do {
            let users: [User] = try await client
                .from("users")
                .select()
                .eq("email", value: email)
                .execute()
                .value
            return !users.isEmpty
        } catch {
            return false
        }
    }
    func createUser(user: User) async throws -> User {
        return try await client
            .from("users")
            .insert(user)
            .select()
            .single()
            .execute()
            .value
    }

    // Update Custom User Profile
    func updateUser(user: User) async throws {
        try await client
            .from("users")
            .update(user)
            .eq("id", value: user.id.uuidString)
            .execute()
    }

    // MARK: - Projects
    
    func fetchUserProjectIDs() async throws -> [String] {
        let projects = try await fetchProjects()
        return projects.map { $0.id.uuidString }
    }
    
    func fetchProjects(forceRefresh: Bool = false) async throws -> [Project] {
        if isGuest {
            return []
        }
        
        let currentUser = try await AuthService.shared.getCurrentUser()
        
        // Invalidate if user changed
        if lastCachedUserID != currentUser.id {
            print("DEBUG: [DataService] User ID changed. Invalidating cache.")
            invalidateCache()
            lastCachedUserID = currentUser.id
        }
        
        let isCacheFresh = lastProjectsFetch != nil && Date().timeIntervalSince(lastProjectsFetch!) < cacheTTL
        
        if !forceRefresh, let cached = cachedProjectsList, isCacheFresh {
            print("DEBUG: [DataService] Returning fresh cached projects data")
            return cached
        }
        
        if !forceRefresh, let cached = cachedProjectsList {
            print("DEBUG: [DataService] Returning stale cached projects data for instant view")
            return cached
        }

        let currentUID = currentUser.id.uuidString.lowercased()
        
        let allProjects: [Project] = try await client
            .from("projects")
            .select()
            .eq("user_id", value: currentUser.id.uuidString.lowercased())
            .execute()
            .value
        
        print("DEBUG: [fetchProjects] Supabase returned \(allProjects.count) projects for this UserID.")
        
        for p in allProjects {
            let ownerID = p.userID?.uuidString.lowercased() ?? "nil"
            let isMatch = (ownerID == currentUID)
            print("DEBUG: [fetchProjects] -> Project: '\(p.name)', OwnerID: \(ownerID), Match: \(isMatch)")
        }
        
        // Strict local filter (Fail-safe)
        let filtered = allProjects.filter { p in
            guard let owner = p.userID else { return false }
            return owner.uuidString.lowercased() == currentUID
        }
        
        print("DEBUG: [fetchProjects] Final count: \(filtered.count)")
        
        self.cachedProjectsList = filtered
        self.lastProjectsFetch = Date()
        return filtered
    }
    
    func getActiveProjectsCount() async throws -> Int {
        let currentUser = try await AuthService.shared.getCurrentUser()
        let projects = try await fetchProjects()
        let count = projects.filter { $0.status == .active }.count
        print("DEBUG: [getActiveProjectsCount] Result: \(count)")
        return count
    }
    
    func createProject(project: Project) async throws -> Project {
        let result: Project = try await client
            .from("projects")
            .insert(project) // Assuming `Project` conforms to `Codable` and keys match columns
            .select()
            .single()
            .execute()
            .value
        
        // Invalidate cache and update profile stats immediately
        invalidateCache()
        await Datafunctions.shared.updateUserStatistics()
        return result
    }
    
    func claimOrphanedProjects(for userId: UUID) async throws {
        try await client
            .from("projects")
            .update(["user_id": userId.uuidString])
            .is("user_id", value: nil)
            .execute()
    }
    
    func updateProjectStatus(projectID: UUID, newStatus: ProjectStatus) async throws {
        try await client
            .from("projects")
            .update(["status": newStatus.rawValue])
            .eq("id", value: projectID.uuidString.lowercased())
            .execute()
        
        // Invalidate cache so Dashboard reflects the status change immediately
        invalidateCache()
    }

    
    // MARK: - Inspections
    
    func fetchInspections(for projectId: UUID? = nil, forceRefresh: Bool = false) async throws -> [Inspection] {
        if isGuest {
            return []
        }
        
        if !forceRefresh, let projectId = projectId, let cached = cachedInspectionsByProject[projectId] {
            print("DEBUG: [DataService] Returning cached inspections for project \(projectId)")
            return cached
        }
        
        var query = client.from("inspections").select()
        
        if let projectId = projectId {
            query = query.eq("project_id", value: projectId.uuidString.lowercased())
            let result: [Inspection] = try await query.execute().value
            cachedInspectionsByProject[projectId] = result
            for insp in result { cachedSingleInspections[insp.id] = insp }
            return result
        } else {
            let projectIds = try await fetchUserProjectIDs()
            if projectIds.isEmpty { return [] }
            query = query.in("project_id", values: projectIds)
            let result: [Inspection] = try await query.execute().value
            
            // Clean cache before repopulating to prevent duplication
            cachedInspectionsByProject.removeAll()
            
            for insp in result {
                cachedInspectionsByProject[insp.projectID, default: []].append(insp)
                cachedSingleInspections[insp.id] = insp
            }
            return result
        }
    }
    
    func getTotalDefectsCount() async throws -> Int {
        let projects = try await fetchProjects()
        let projectIds = projects.map { $0.id.uuidString }
        if projectIds.isEmpty { return 0 }
        
        let activeStatuses = [
            InspectionStatus.inProgress.rawValue,
            InspectionStatus.pendingReview.rawValue,
            InspectionStatus.monitoring.rawValue
        ]
        
        let response = try await client
            .from("inspections")
            .select("id", head: true, count: .exact)
            .in("project_id", values: projectIds)
            .in("status", values: activeStatuses)
            .execute()
        
        return response.count ?? 0
    }
    
    func getCriticalIssuesCount() async throws -> Int {
        let projects = try await fetchProjects()
        let projectIds = projects.map { $0.id.uuidString }
        if projectIds.isEmpty { return 0 }
        
        let activeStatuses = [
            InspectionStatus.inProgress.rawValue,
            InspectionStatus.pendingReview.rawValue,
            InspectionStatus.monitoring.rawValue
        ]
        
        let response = try await client
            .from("inspections")
            .select("id", head: true, count: .exact)
            .in("project_id", values: projectIds)
            .in("status", values: activeStatuses)
            .eq("severity", value: SeverityLevel.critical.rawValue)
            .execute()
        
        return response.count ?? 0
    }
    
    func getActiveIssues(limit: Int = 3) async throws -> [Inspection] {
        let projects = try await fetchProjects()
        let projectIds = projects.map { $0.id.uuidString }
        if projectIds.isEmpty { return [] }
        
        let inspections: [Inspection] = try await client
            .from("inspections")
            .select()
            .in("project_id", values: projectIds)
            .in("status", values: [
                InspectionStatus.inProgress.rawValue,
                InspectionStatus.pendingReview.rawValue,
                InspectionStatus.monitoring.rawValue
            ])
            .order("date", ascending: false)
            .limit(limit * 3) // Fetch more to account for grouping
            .execute()
            .value
            
        let grouped = Dictionary(grouping: inspections, by: { $0.location.lowercased().trimmingCharacters(in: .whitespaces) })
        let latest = grouped.values.compactMap { $0.sorted(by: { $0.date > $1.date }).first }
            .sorted(by: { $0.date > $1.date })
            
        return Array(latest.prefix(limit))
    }

    func getRecentProjects(limit: Int = 3) async throws -> [Project] {
        let projects = try await fetchProjects()
        let sorted = projects.sorted { $0.startDate > $1.startDate }
        return Array(sorted.prefix(limit))
    }

    func getRecentScans(limit: Int = 3) async throws -> [Inspection] {
        let projects = try await fetchProjects()
        let projectIds = projects.map { $0.id.uuidString }
        if projectIds.isEmpty { return [] }
        
        let inspections: [Inspection] = try await client
            .from("inspections")
            .select()
            .in("project_id", values: projectIds)
            .order("date", ascending: false)
            .limit(limit * 3) // Fetch more to account for grouping
            .execute()
            .value
            
        let grouped = Dictionary(grouping: inspections, by: { $0.location.lowercased().trimmingCharacters(in: .whitespaces) })
        let latest = grouped.values.compactMap { $0.sorted(by: { $0.date > $1.date }).first }
            .sorted(by: { $0.date > $1.date })
            
        return Array(latest.prefix(limit))
    }
    
    func fetchProject(id: UUID, forceRefresh: Bool = false) async throws -> Project {
        if isGuest {
            throw NSError(domain: "DataService", code: 401, userInfo: [NSLocalizedDescriptionKey: "Authentication required to view project details."])
        }
        
        if !forceRefresh, let cached = cachedProjectsByID[id] {
            print("DEBUG: [DataService] Returning cached project \(id)")
            return cached
        }
        
        let project: Project = try await client
            .from("projects")
            .select()
            .eq("id", value: id.uuidString.lowercased())
            .single()
            .execute()
            .value
        cachedProjectsByID[id] = project
        return project
    }
    
    func deleteProject(projectId: UUID) async throws {
        // 1. Delete associated reports
        try await client
            .from("reports")
            .delete()
            .eq("project_id", value: projectId.uuidString.lowercased())
            .execute()

        // 2. Delete associated inspections
        try await client
            .from("inspections")
            .delete()
            .eq("project_id", value: projectId.uuidString.lowercased())
            .execute()

        // 3. Delete the project itself
        try await client
            .from("projects")
            .delete()
            .eq("id", value: projectId.uuidString.lowercased())
            .execute()
            
        // 4. Invalidate all local caches so stale data isn't reloaded
        invalidateCache()
        await Datafunctions.shared.updateUserStatistics()
    }

    func fetchInspection(id: UUID, forceRefresh: Bool = false) async throws -> Inspection {
        if isGuest {
            throw NSError(domain: "DataService", code: 401, userInfo: [NSLocalizedDescriptionKey: "Authentication required to view inspection details."])
        }
        
        if !forceRefresh, let cached = cachedSingleInspections[id] {
            print("DEBUG: [DataService] Returning cached inspection \(id)")
            return cached
        }
        
        let inspection: Inspection = try await client
            .from("inspections")
            .select()
            .eq("id", value: id.uuidString.lowercased())
            .single()
            .execute()
            .value
        cachedSingleInspections[id] = inspection
        cachedInspectionsByProject[inspection.projectID, default: []].removeAll { $0.id == id }
        cachedInspectionsByProject[inspection.projectID, default: []].append(inspection)
        return inspection
    }

    func getProjectStats(projectID: UUID) async throws -> (totalCracks: Int, resolvedIssues: Int, inProgressIssues: Int, criticalInspections: Int) {
        let inspections = try await fetchInspections(for: projectID)
        
        // Group by location to count unique cracks
        let grouped = Dictionary(grouping: inspections, by: { $0.location.lowercased().trimmingCharacters(in: .whitespaces) })
        let latestInspections = grouped.values.compactMap { $0.sorted(by: { $0.date > $1.date }).first }
        
        let totalCracks = latestInspections.count
        let resolvedIssues = latestInspections.filter { $0.status == .resolved }.count
        let inProgressIssues = latestInspections.filter { $0.status != .resolved }.count
        let criticalInspections = latestInspections.filter { $0.severity == .critical && $0.status != .resolved }.count
        
        return (totalCracks, resolvedIssues, inProgressIssues, criticalInspections)
    }

    func getProjectTimelineEvents(projectID: UUID) async throws -> [TimelineEvent] {
        let project = try await fetchProject(id: projectID)
        let inspections = try await fetchInspections(for: projectID)
        
        var events: [TimelineEvent] = []
        let dateFmt = "yyyy-MM-dd"
        let timeFmt = "hh:mm a"
        
        // Find the most recent activity date to use for status changes
        let sortedInspections = inspections.sorted { $0.date > $1.date }
        let latestActivityDate = sortedInspections.first?.date ?? project.startDate

        // Project Status Update
        events.append(TimelineEvent(
            title: "Project status updated to \(project.status.rawValue)",
            date: Datafunctions.shared.formatDate(latestActivityDate, format: dateFmt),
            time: Datafunctions.shared.formatDate(latestActivityDate, format: timeFmt),
            type: .statusUpdate,
            isCompleted: project.status == .completed
        ))
        
        // Completion Event
        if project.status == .completed {
            // If completed, the completion date is effectively the date of the last resolved inspection, or 'today' if none.
            let latestResolvedTarget = sortedInspections.filter { $0.status == .resolved }.first?.date ?? Date()
            
            events.append(TimelineEvent(
                title: "Project fully completed",
                date: Datafunctions.shared.formatDate(latestResolvedTarget, format: dateFmt),
                time: Datafunctions.shared.formatDate(latestResolvedTarget, format: timeFmt),
                type: .completion,
                isCompleted: true
            ))
        }

        // All Inspections (creation events)
        let projectInspections = inspections.sorted { $0.date > $1.date }

        for inspection in projectInspections {
            let type: TimelineEventType = (inspection.severity == .critical) ? .issueIdentified : .inspection
            let title = (inspection.severity == .critical) 
                ? "Critical crack identified in \(inspection.location)" 
                : "Routine inspection completed at location \(inspection.location)"
            
            events.append(TimelineEvent(
                title: title,
                date: Datafunctions.shared.formatDate(inspection.date, format: dateFmt),
                time: Datafunctions.shared.formatDate(inspection.date, format: timeFmt),
                type: type,
                isCompleted: inspection.status == .resolved
            ))
        }
            
        // STATUS UPDATE EVENT
        for inspection in projectInspections {
            if let updatedAt = inspection.statusUpdatedAt {
                events.append(TimelineEvent(
                    title: "Status updated to \(inspection.status.rawValue) at location \(inspection.location)",
                    date: Datafunctions.shared.formatDate(updatedAt, format: dateFmt),
                    time: Datafunctions.shared.formatDate(updatedAt, format: timeFmt),
                    type: .inspectionStatus,
                    isCompleted: inspection.status == .resolved
                ))
            }
        }

        events.sort { e1, e2 in
            let d1 = "\(e1.date) \(e1.time)"
            let d2 = "\(e2.date) \(e2.time)"
            return Datafunctions.shared.parseDateTime(d1) > Datafunctions.shared.parseDateTime(d2)
        }
        
        return events
    }
    
    // MARK: - Auto-Calculate Project Status
    
    private func evaluateAndSyncProjectStatus(projectID: UUID) async {
        do {
            let inspections = try await fetchInspections(for: projectID, forceRefresh: true)
            let project = try await fetchProject(id: projectID, forceRefresh: true)
            
            let grouped = Dictionary(grouping: inspections, by: { $0.location.lowercased().trimmingCharacters(in: .whitespaces) })
            let latestInspections = grouped.values.compactMap { $0.sorted(by: { $0.date > $1.date }).first }
            
            if latestInspections.isEmpty { return }
            
            let hasMonitoring = latestInspections.contains(where: { $0.status == .monitoring })
            let allResolved = latestInspections.allSatisfy { $0.status == .resolved }
            
            let newStatus: ProjectStatus
            if hasMonitoring {
                newStatus = .pending
            } else if allResolved {
                newStatus = .completed
            } else {
                newStatus = .active
            }
            
            if project.status != newStatus {
                print("DEBUG: Auto-updating project \(project.name) status to \(newStatus.rawValue)")
                try await updateProjectStatus(projectID: projectID, newStatus: newStatus)
            }
        } catch {
            print("DEBUG: Failed to evaluate project status: \(error)")
        }
    }
    
    func createInspection(inspection: Inspection) async throws -> Inspection {
        if isGuest {
            throw NSError(domain: "DataService", code: 401, userInfo: [NSLocalizedDescriptionKey: "Authentication required to create inspections."])
        }
        let result: Inspection = try await client
            .from("inspections")
            .insert(inspection)
            .select()
            .single()
            .execute()
            .value
            
        // Invalidate cache and update profile stats immediately
        invalidateCache()
        await Datafunctions.shared.updateUserStatistics()
        
        await evaluateAndSyncProjectStatus(projectID: inspection.projectID)
        
        return result
    }
    
    func deleteInspection(inspectionId: UUID) async throws {
        if isGuest {
            throw NSError(domain: "DataService", code: 401, userInfo: [NSLocalizedDescriptionKey: "Authentication required to delete inspections."])
        }
        
        var prjID: UUID?
        if let insp = cachedSingleInspections[inspectionId] {
            prjID = insp.projectID
        } else if let insp = try? await fetchInspection(id: inspectionId) {
            prjID = insp.projectID
        }
        
        try await client
            .from("inspections")
            .delete()
            .eq("id", value: inspectionId.uuidString.lowercased())
            .execute()
        
        // Invalidate cache so subsequent fetches reload fresh data
        invalidateCache()
        await Datafunctions.shared.updateUserStatistics()
        
        if let pid = prjID {
            await evaluateAndSyncProjectStatus(projectID: pid)
        }
    }
    
    func updateInspection(inspection: Inspection) async throws {
        if isGuest {
            throw NSError(domain: "DataService", code: 401, userInfo: [NSLocalizedDescriptionKey: "Authentication required to update inspections."])
        }
        try await client
            .from("inspections")
            .update(inspection)
            .eq("id", value: inspection.id.uuidString.lowercased())
            .execute()
        
        invalidateCache()
        await evaluateAndSyncProjectStatus(projectID: inspection.projectID)
    }

    func updateInspectionStatus(inspectionID: UUID, newStatus: InspectionStatus, notes: String? = nil) async throws {
        if isGuest {
            throw NSError(domain: "DataService", code: 401, userInfo: [NSLocalizedDescriptionKey: "Authentication required to update inspection status."])
        }
        
        var prjID: UUID?
        if let insp = cachedSingleInspections[inspectionID] {
            prjID = insp.projectID
        } else if let insp = try? await fetchInspection(id: inspectionID) {
            prjID = insp.projectID
        }
        
        var updateData: [String: String] = [
            "status": newStatus.rawValue,
            "status_updated_at": ISO8601DateFormatter().string(from: Date())
        ]
        
        if let notes = notes {
            updateData["notes"] = notes
        }
        
        try await client
            .from("inspections")
            .update(updateData)
            .eq("id", value: inspectionID.uuidString.lowercased())
            .execute()
            
        invalidateCache()
        
        if let pid = prjID {
            await evaluateAndSyncProjectStatus(projectID: pid)
        }
    }
    
    // MARK: - Reports
    
    func fetchReports() async throws -> [Report] {
        if isGuest { return [] }
        let projectIds = try await fetchUserProjectIDs()
        if projectIds.isEmpty { return [] }
        
        return try await client
            .from("reports")
            .select()
            .in("project_id", values: projectIds)
            .order("generated_date", ascending: false)
            .execute()
            .value
    }
    
    func deleteReport(reportId: UUID) async throws {
        if isGuest {
            throw NSError(domain: "DataService", code: 401, userInfo: [NSLocalizedDescriptionKey: "Authentication required to delete reports."])
        }
        try await client
            .from("reports")
            .delete()
            .eq("id", value: reportId.uuidString.lowercased())
            .execute()
        
        // Invalidate the reports cache so stale data isn't served on next fetch
        cachedReportsWithProjects = nil
        lastReportsFetch = nil
    }
    
    func createReport(report: Report) async throws -> Report {
        if isGuest {
            throw NSError(domain: "DataService", code: 401, userInfo: [NSLocalizedDescriptionKey: "Authentication required to create reports."])
        }
        let result: Report = try await client
            .from("reports")
            .insert(report)
            .select()
            .single()
            .execute()
            .value
        
        // Invalidate the reports cache so the new report appears on next fetch
        cachedReportsWithProjects = nil
        lastReportsFetch = nil
        
        return result
    }
    
    func incrementDownloadCount(reportId: UUID) async throws {
        if isGuest { return }
        // First get current count
        let report: Report = try await client
            .from("reports")
            .select()
            .eq("id", value: reportId.uuidString.lowercased())
            .single()
            .execute()
            .value
        
        let newCount = (report.downloadCount ?? 0) + 1
        
        try await client
            .from("reports")
            .update(["download_count": newCount])
            .eq("id", value: reportId.uuidString.lowercased())
            .execute()
    }
    
    // MARK: - Legacy Status Sync Removed (Now handled natively in evaluateAndSyncProjectStatus)
    
    // MARK: - Empty Data (Guest Mode)
    
    private func getEmptyDashboardData() -> DashboardData {
        return DashboardData(
            activeProjectsCount: 0,
            totalDefectsCount: 0,
            criticalIssuesCount: 0,
            activeIssues: [],
            recentProjects: [],
            recentScans: [],
            allInspections: [],
            allProjects: []
        )
    }
    
    private func getDemoUser() -> User {
        return User(
            id: UUID(),
            firstName: "Guest",
            lastName: "",
            jobTitle: "Guest Explorer",
            company: "StructuraScan",
            email: "guest@example.com",
            phoneNumber: "",
            location: "",
            bio: "Exploring StructuraScan in Guest Mode.",
            profileImageUrl: nil,
            twoFactorEnabled: false
        )
    }

    // MARK: - Account Cleanup
    
    func deleteAllUserData(userId: UUID) async throws {
        print("DEBUG: [deleteAllUserData] Starting cleanup for user: \(userId)")
        
        // 1. Fetch all projects for this user
        let projects: [Project] = try await client
            .from("projects")
            .select()
            .eq("user_id", value: userId.uuidString.lowercased())
            .execute()
            .value
            
        print("DEBUG: [deleteAllUserData] Found \(projects.count) projects to delete.")
        
        // 2. Delete each project (which handles reports and inspections)
        for project in projects {
            try await deleteProject(projectId: project.id)
        }
        
        // 3. Clear caches
        invalidateCache()
        
        print("DEBUG: [deleteAllUserData] Cleanup complete.")
    }
}
