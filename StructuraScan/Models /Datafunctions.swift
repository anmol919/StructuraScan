//
//  Datafunctions.swift
//  homeScreen
//
//  Created by AARYUSHI on 17/11/25.
//

import Foundation
import UIKit


class Datafunctions {
    
    static let shared = Datafunctions()
    
    private let documentsDirectory = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!

        // JSON archive URLs (documents directory)
        private let usersArchiveURL: URL
        private let projectsArchiveURL: URL
        private let inspectionsArchiveURL: URL
        private let reportsArchiveURL: URL

        private var users: [User] = []
        // DEPRECATED: Standardizing on Supabase via DataService
        private var projects: [Project] = []
        private var inspections: [Inspection] = []
        private var reports: [Report] = []

    // MARK: - Session Management
    private(set) var currentUser: User?

    private init() {
        usersArchiveURL = documentsDirectory.appendingPathComponent("users").appendingPathExtension("json")
        projectsArchiveURL = documentsDirectory.appendingPathComponent("projects").appendingPathExtension("json")
        inspectionsArchiveURL = documentsDirectory.appendingPathComponent("inspections").appendingPathExtension("json")
        reportsArchiveURL = documentsDirectory.appendingPathComponent("reports").appendingPathExtension("json")
        
        // CLEAR LOCAL CACHE FOR CLEAN SLATE
        self.users = []
        self.projects = []
        self.inspections = []
        self.reports = []
        
        print("DEBUG: Datafunctions initialized. Local arrays cleared.")
    }
    
    
    // MARK: - Date Formatter Helpers

    func formatDate(_ date: Date, format: String = "yyyy-MM-dd") -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = format
        return formatter.string(from: date)
    }

    func formatDateTime(_ date: Date, format: String = "d MMMM yyyy • h:mm a") -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = format
        return formatter.string(from: date)
    }

    func formatMonth(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMMM yyyy"
        return formatter.string(from: date)
    }
    func parseDateTime(
        _ dateTime: String,
        format: String = "yyyy-MM-dd hh:mm a"
    ) -> Date {
        let formatter = DateFormatter()
        formatter.dateFormat = format
        return formatter.date(from: dateTime) ?? .distantPast
    }

    
/* DEPRECATED
    func fetchProject(by id: UUID) -> Project? {
        return projects.first { $0.id == id }
    }
*/

    
    // MARK: - Home Page Methods
    
    
    /// Returns the count of active projects
/* DEPRECATED: Moving to Supabase DataService
        func getActiveProjectsCount() -> Int { return 0 }
        func getTotalDefectsCount() -> Int { return 0 }
        func getCriticalIssuesCount() -> Int { return 0 }
*/


    
    /// Returns Active Issues for the Home Screen
    /// Sorted by status priority (Investigating → Pending → Monitoring), then by newest date
    func getActiveIssues(limit: Int? = 3) -> [Inspection] {

        // Only active projects
        let activeProjectIDs = Set(
            projects
                .filter { $0.status == .active }
                .map { $0.id }
        )

        // Status types considered as "active issues"
        let activeStatuses: [InspectionStatus] = [
            .inProgress,      // Investigating
            .pendingReview,   // Pending
            .monitoring       // Monitoring
        ]

        // Filter inspections from active projects with active statuses
        var filtered = inspections.filter { insp in
            activeProjectIDs.contains(insp.projectID) &&
            activeStatuses.contains(insp.status)
        }

        // Sort by UI priority → then by newest date
        let statusPriority: [InspectionStatus] = [
            .inProgress,      // Investigating (highest)
            .pendingReview,   // Pending
            .monitoring       // Monitoring (lowest)
        ]

        filtered.sort { a, b in
            let aIndex = statusPriority.firstIndex(of: a.status) ?? 99
            let bIndex = statusPriority.firstIndex(of: b.status) ?? 99

            if aIndex != bIndex {
                return aIndex < bIndex   // Higher priority first
            }

            return a.date > b.date       // Newest inspection first
        }

        // Limit results
        if let limit = limit {
            filtered = Array(filtered.prefix(limit))
        }

        return filtered
    }
    
    /// Returns the most recent projects for the Home Screen
    func getRecentProjects(limit: Int = 2) -> [Project] {
        let sorted = projects.sorted { $0.startDate > $1.startDate }
        return Array(sorted.prefix(limit))
    }


    /// Returns the most recent scans (all inspections)
    func getRecentScans(limit: Int = 3) -> [Inspection] {
        let sorted = inspections.sorted { $0.date > $1.date }
        return Array(sorted.prefix(limit))
    }


    /// Converts a Date into "time ago" format for Home Screen UI
    func getTimeAgoString(from date: Date) -> String {
        let now = Date()
        let seconds = Int(now.timeIntervalSince(date))

        if seconds < 60 {
            return "Just now"
        }

        let minutes = seconds / 60
        if minutes < 60 {
            return "\(minutes) min ago"
        }

        let hours = minutes / 60
        if hours < 24 {
            return "\(hours) hours ago"
        }

        let days = hours / 24
        if days == 1 {
            return "1 day ago"
        }

        return "\(days) days ago"
    }

    // MARK: - Helper Methods

    /// Counts inspections for a given project
    public func getInspectionsCountForProject(projectID: UUID) -> Int {
        return inspections.filter { $0.projectID == projectID }.count
    }

    /// Counts critical inspections for a given project
    public func getCriticalInspectionsCountForProject(projectID: UUID) -> Int {
        return inspections.filter {
            $0.projectID == projectID && $0.severity == .critical
        }.count
    }
    
    
    
    
    // MARK: - Projects Screen Methods
    
   

    func getAllProjectsForList() -> [Project] {
        return projects
    }

  

    func getTotalIssues(for projectID: UUID) -> Int {
        inspections.filter { $0.projectID == projectID }.count
    }

    func getResolvedIssues(for projectID: UUID) -> Int {
        inspections.filter {
            $0.projectID == projectID && $0.status == .resolved
        }.count
    }

    func getCriticalCracks(for projectID: UUID) -> Int {
        inspections.filter {
            $0.projectID == projectID && $0.severity == .critical
        }.count
    }

  

    func getLastInspectionDate(for projectID: UUID) -> String {
        let projectInspections = inspections.filter {
            $0.projectID == projectID
        }
        
        guard let latest = projectInspections.sorted(by: { $0.date > $1.date }).first else {
            return "No inspections"
        }
        
        return formatDate(latest.date)  // uses your common formatter
    }

    func getProjectsByStatus(_ status: ProjectStatus) -> [Project] {
        return projects.filter { $0.status == status }
    }

    
    // MARK: - New Inspection Screen Methods
        
       /// Scenario 1: From Home Screen - Need to select project first
        func getProjectsForSelection() -> [Project] {
            return projects
        }
        
       /// Scenario 2: From Project Screen - Project is already selected
        func getProjectDetails(projectID: UUID) -> (name: String, location: String, status: ProjectStatus)? {
            for project in projects {
                if project.id == projectID {
                    return (project.name, project.location, project.status)
                }
            }
            return nil
        }
        
      /// Creates a new inspection record and associates it with the specified project
      /// Handles both new inspection scenarios by accepting projectID as parameter
       func createNewInspection(projectID: UUID, location: String, crackType: CrackType, severity: SeverityLevel, length: Double, width: Double, notes: String?, imageData: Data?) -> Bool {
            
            let newInspection = Inspection(
                projectID: projectID,
                date: Date(),
                location: location,
                crackType: crackType,
                severity: severity,
                length: length,
                width: width,
                depth: 0.0,
                description: "New inspection at \(location)",
                notes: notes,
                imageUrls: nil, // Would upload imageData and receive URL
                status: .pendingReview,
                inspectionHistory: []
            )
            
            inspections.append(newInspection)
            
            // Find the project and add this inspection's ID to its inspectionIDs array
            var projectUpdated = false
            for i in 0..<projects.count {
                if projects[i].id == projectID {
                    projects[i].inspectionIDs.append(newInspection.id)
                    projectUpdated = true
                    break
                }
            }
            // If project was successfully updated, save all data and return success
            if projectUpdated {
                saveAllData()
                return true
            } else {
                return false
            }
        }
    
    func createReInspection(inspectionID: UUID,severity: SeverityLevel,length: Double,width: Double,notes: String?,imageData: Data?) -> Bool {

        guard let index = inspections.firstIndex(where: { $0.id == inspectionID }) else {
            print("Inspection not found")
            return false
        }

        var inspection = inspections[index]


        let historyItem = InspectionHistoryItem(
            id: UUID(),
            inspectorName: "Inspector",
            date: inspection.date,
            measurements: CrackMeasurements(length: inspection.length, width: inspection.width, depth: inspection.depth),
            severity: inspection.severity,
            description: inspection.description,
            images: nil // Mock images not copied over
        )

        inspection.inspectionHistory.insert(historyItem, at: 0)

        inspection.date = Date()
        inspection.severity = severity
        inspection.length = length
        inspection.width = width
        // depth remains same from inspection
        inspection.notes = notes
        inspection.status = .pendingReview

        inspections[index] = inspection
        saveAllData()

        return true
    }
        
        func getAllCrackTypes() -> [CrackType] {
            return CrackType.allCases
        }
        
        func getAllSeverityLevels() -> [SeverityLevel] {
            return SeverityLevel.allCases
        }
    
    
    // MARK: - New Project Screen Methods

    /// Creates a new project and associates it with the specified user
    /// Sets default values for status, dates, and empty relationships
    func createNewProject( name: String,location: String,description: String?,imageData: Data?,userID: UUID,projectManager: String) -> Bool {
        
        let newProject = Project(
            userID: userID,
            name: name,
            location: location,
            description: description,
            status: .active,
            imageUrl: nil, // Mock, would upload and get URL
            startDate: Date(),
            expectedCompletionDate: Calendar.current.date(byAdding: .month, value: 6, to: Date())!,
            projectManager: projectManager,
            inspectionIDs: [],
            reportID: nil
        )
        
        projects.append(newProject)

        // Attach project to user
        if let index = users.firstIndex(where: { $0.id == userID }) {
            users[index].projectsCount += 1
            saveAllData()
            return true
        }

        // If user not found — DON'T save the project
        return false
    }

    /// Retrieves the UUID of the currently logged-in user
    func getCurrentUserID() -> UUID? {
        return currentUser?.id ?? users.first?.id
    }

    /// Validates project input data before creating a new project
    func validateProjectData(name: String, location: String)
    -> (isValid: Bool, errorMessage: String?) {
        
        if name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return (false, "Project name is required")
        }
        if location.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return (false, "Location is required")
        }
        if name.count < 2 {
            return (false, "Project name must be at least 2 characters long")
        }
        if location.count < 3 {
            return (false, "Location must be at least 3 characters long")
        }
        
        return (true, nil)
    }

    /// Checks if a project name is unique across all existing projects
    func isProjectNameUnique(_ name: String) -> Bool {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return !projects.contains { $0.name.lowercased() == trimmedName }
    }

    
    
    // MARK: - Project Detail Screen Methods

    /// Returns project overview for the header section
//    func getProjectOverview(projectID: UUID) -> (
//        name: String,
//        location: String,
//        startDate: String,
//        expectedCompletion: String,
//        projectManager: String,
//        totalCracks: Int,
//        resolvedIssues: Int,
//        inProgressIssues: Int,
//        criticalInspections: Int
//    ) {
//
//        guard let project = getProjectByID(projectID) else {
//            return ("", "", "", "", "", 0, 0, 0, 0)
//        }
//
//        let startDateString = formatDate(project.startDate, format: "MMMM d, yyyy")
//        let expectedString = formatDate(project.expectedCompletionDate, format: "MMMM d, yyyy")
//
//        return (
//            name: project.name,
//            location: project.location,
//            startDate: startDateString,
//            expectedCompletion: expectedString,
//            projectManager: project.projectManager,
//            totalCracks: getTotalInspectionsCount(projectID: projectID),
//            resolvedIssues: getResolvedInspectionsCount(projectID: projectID),
//            inProgressIssues: getInProgressInspectionsCount(projectID: projectID),
//            criticalInspections: getCriticalInspectionsCount(projectID: projectID)
//        )
//    }
    
    func getProjectOverview(projectID: UUID)
    -> (totalCracks: Int, resolvedIssues: Int, inProgressIssues: Int, criticalInspections: Int) {
        return (
            getTotalInspectionsCount(projectID: projectID),
            getResolvedInspectionsCount(projectID: projectID),
            getInProgressInspectionsCount(projectID: projectID),
            getCriticalInspectionsCount(projectID: projectID)
        )
    }


    /// Returns inspection list sorted (newest first)
    func getProjectInspectionsList(projectID: UUID) -> [
        (location: String, crackType: String, dateTime: String, description: String)
    ] {
        let projectInspections = inspections
            .filter { $0.projectID == projectID }
            .sorted { $0.date > $1.date }

        return projectInspections.map { inspection in
            let dateTime = formatDateTime(inspection.date, format: "yyyy-MM-dd • hh:mm a")
            return (
                inspection.location,
                inspection.crackType.rawValue,
                dateTime,
                inspection.description
            )
        }
    }

    /// Generates a timeline for Project Detail Screen
    func getProjectTimelineEvents(projectID: UUID) -> [TimelineEvent] {

        guard let project = getProjectByID(projectID) else { return [] }

        var events: [TimelineEvent] = []

        let dateFmt = "yyyy-MM-dd"
        let timeFmt = "hh:mm a"

        ///Project Status Update
        events.append(
            TimelineEvent(
                title: "Project status updated to \(project.status.rawValue)",
                date: formatDate(project.startDate, format: dateFmt),
                time: formatDate(project.startDate, format: timeFmt),
                type: .statusUpdate,
                isCompleted: project.status == .completed
            )
        )

        ///Completion Event
        if project.status == .completed {
            events.append(
                TimelineEvent(
                    title: "Project fully completed",
                    date: formatDate(project.expectedCompletionDate, format: dateFmt),
                    time: formatDate(project.expectedCompletionDate, format: timeFmt),
                    type: .completion,
                    isCompleted: true
                )
            )
        }

        ///All Inspections (creation events)
        let projectInspections = inspections
            .filter { $0.projectID == projectID }
            .sorted { $0.date > $1.date }

        for inspection in projectInspections {

            let title: String
            let type: TimelineEventType

            if inspection.severity == .critical {
                type = .issueIdentified
                title = "Critical crack identified in \(inspection.location)"
            }
            
            else {
                type = .inspection
                title = "Routine inspection completed at location \(inspection.location)"
            }
            events.append(
                TimelineEvent(
                    title: title,
                    date: formatDate(inspection.date, format: dateFmt),
                    time: formatDate(inspection.date, format: timeFmt),
                    type: type,
                    isCompleted: inspection.status == .resolved
                )
            )
        }

        /// STATUS UPDATE EVENT
        for inspection in projectInspections {

            if let updatedAt = inspection.statusUpdatedAt{

                events.append(
                    TimelineEvent(
                        title: "Status updated to \(inspection.status.rawValue) at location \(inspection.location)",
                        date: formatDate(updatedAt, format: dateFmt),
                        time: formatDate(updatedAt, format: timeFmt),
                        type: .inspectionStatus,
                        isCompleted: inspection.status == .resolved
                    )
                )
            }
        }


        ///Sort by newest first
        events.sort { e1, e2 in
            let d1 = "\(e1.date) \(e1.time)"
            let d2 = "\(e2.date) \(e2.time)"
            
            let dt1 = Datafunctions.shared.parseDateTime(d1)
            let dt2 = Datafunctions.shared.parseDateTime(d2)
            
            return dt1 > dt2
        }
        return events
    }

    /// Project statistics (reused in multiple screens)
    func getProjectStats(projectID: UUID) -> (totalCracks: Int,resolvedIssues: Int,inProgressIssues: Int,criticalInspections: Int) {
        (
            getTotalInspectionsCount(projectID: projectID),
            getResolvedInspectionsCount(projectID: projectID),
            getInProgressInspectionsCount(projectID: projectID),
            getCriticalInspectionsCount(projectID: projectID)
        )
    }

    // MARK: - Private Helpers

    public func getProjectByID(_ projectID: UUID) -> Project? {
        return projects.first { $0.id == projectID }
    }

    private func getTotalInspectionsCount(projectID: UUID) -> Int {
        inspections.count { $0.projectID == projectID }
    }

    private func getResolvedInspectionsCount(projectID: UUID) -> Int {
        inspections.count { $0.projectID == projectID && $0.status == .resolved }
    }

    private func getInProgressInspectionsCount(projectID: UUID) -> Int {
        inspections.count { $0.projectID == projectID && $0.status == .inProgress }
    }

    private func getCriticalInspectionsCount(projectID: UUID) -> Int {
        inspections.count { $0.projectID == projectID && $0.severity == .critical }
    }

    
    // MARK: - Latest Inspection Details
       
      
    func getLatestInspectionForCrack(location: String,projectID: UUID) -> Inspection? {

        let crackInspections = getInspectionsForCrack(
            location: location,
            projectID: projectID
        )

        return crackInspections.first
    }
    
    func getInspectionHistoryCount(
        location: String,
        projectID: UUID
    ) -> Int {
        getInspectionsForCrack(location: location, projectID: projectID).count
    }
    
    /// Deletes a report by its ID and removes the associated PDF file
    func deleteReport(reportID: UUID) -> Bool {
        guard let index = reports.firstIndex(where: { $0.id == reportID }) else { return false }
        
        let report = reports[index]
        reports.remove(at: index)
        saveAllData()
        
        NotificationCenter.default.post(name: NSNotification.Name("ReportsUpdated"), object: nil)
        
        // Attempt to delete the PDF file
        let fileName = "Report-\(report.id.uuidString).pdf"
        let fileURL = documentsDirectory.appendingPathComponent(fileName)
        
        do {
            if FileManager.default.fileExists(atPath: fileURL.path) {
                try FileManager.default.removeItem(at: fileURL)
            }
            return true
        } catch {
            print("Error deleting report file: \(error)")
            return false // Data removed, but file deletion failed (partial success)
        }
    }
    
    // MARK: - Download Tracking
    
    func incrementDownloadCount(for reportID: UUID) {
        if let index = reports.firstIndex(where: { $0.id == reportID }) {
            var report = reports[index]
            report.downloadCount = (report.downloadCount ?? 0) + 1
            reports[index] = report
            saveAllData()
            
            NotificationCenter.default.post(name: NSNotification.Name("ReportsUpdated"), object: nil)
        }
    }
    
    func getInspectorName(projectID: UUID) -> String {
        getProjectByID(projectID)?.projectManager ?? "Unknown"
    }



       
       // MARK: - Inspection Status Update
       
       


    func updateInspectionStatus(inspectionID: UUID,newStatus: InspectionStatus,notes: String?) {
        guard var inspection = getInspectionByID(inspectionID) else { return }

        inspection.status = newStatus
        inspection.statusUpdatedAt = Date()

        updateInspection(inspection)
    }
    
      /// Used to populate status selection dropdowns, pickers, or button groups
       func getAllStatusOptions() -> [InspectionStatus] {
           return InspectionStatus.allCases
       }
       
    /// Used to provide context and guidance when users are selecting statuses
       func getStatusDescription(for status: InspectionStatus) -> String {
           switch status {
           case .pendingReview:
               return "Awaiting inspection or assessment"
           case .inProgress:
               return "Currently being addressed or monitored"
           case .resolved:
               return "Issue has been fixed or addressed"
           case .monitoring:
               return "Under observation for changes"

           }
       }
       
       // MARK: - Inspection History
       
      /// Retrieves the complete inspection history for a specific crack location within a projec
    func getInspectionHistoryForCrack(location: String, projectID: UUID) -> [Inspection] {
        return getInspectionsForCrack(location: location, projectID: projectID)
    }

       
       func getInspectionHistoryCountForCrack(location: String, projectID: UUID) -> Int {
           return getInspectionsForCrack(location: location, projectID: projectID).count
       }
       
       // MARK: - Historical Inspection Details (Screen 9.png)
       
       /// Used when users want to view the complete details of a past inspection
       /// Provides the same level of detail as current inspections but for historical records
//       func getHistoricalInspectionDetails(inspectionID: UUID) -> (location: String, crackType: String, severity: SeverityLevel, inspector: String, dateTime: String, description: String, measurements: CrackMeasurements)? {
//           
//           guard let inspection = getInspectionByID(inspectionID) else {
//               return nil
//           }
//           
//           let dateFormatter = DateFormatter()
//           dateFormatter.dateFormat = "yyyy-MM-dd • hh:mm a"
//           
//           return (
//               location: inspection.location,
//               crackType: inspection.crackType.rawValue,
//               severity: inspection.severity,
//               inspector: getInspectorNameForInspection(inspection),
//               dateTime: dateFormatter.string(from: inspection.date),
//               description: inspection.description,
//               measurements: inspection.measurements
//           )
//       }
    
    func getHistoricalInspectionItem(inspectionID: UUID,historyID: UUID) -> InspectionHistoryItem? {

        guard let inspection = getInspectionByID(inspectionID) else {
            return nil
        }

        return inspection.inspectionHistory.first { $0.id == historyID }
    }


       
// MARK: - Re-inspection Creation
       
      /// Creates a new re-inspection based on an existing inspection, preserving historical context
    func createReInspection(from inspectionID: UUID, newInspection: Inspection) -> UUID {

        guard let originalInspection = getInspectionByID(inspectionID) else {
            return newInspection.id
        }

        var updatedInspection = newInspection

        let historyRecord = InspectionHistoryItem(
            id: originalInspection.id,
            inspectorName: getCurrentInspectorName(),
            date: Date(),
            measurements: CrackMeasurements(length: originalInspection.length, width: originalInspection.width, depth: originalInspection.depth),
            severity: originalInspection.severity,
            description: originalInspection.description,
            images: nil // Using nil for mock images to avoid Data to String mismatch
        )

        updatedInspection.inspectionHistory.append(historyRecord)
        addInspection(updatedInspection, to: originalInspection.projectID)

        return updatedInspection.id
    }


       
       /// Private Helper Methods
       private func getInspectionsForCrack(location: String, projectID: UUID) -> [Inspection] {
           var crackInspections: [Inspection] = []
           
           for inspection in inspections {
               if inspection.projectID == projectID && inspection.location == location {
                   crackInspections.append(inspection)
               }
           }
           
           crackInspections.sort { $0.date > $1.date }
           return crackInspections
       }
       
       public func getInspectionByID(_ inspectionID: UUID) -> Inspection? {
           for inspection in inspections {
               if inspection.id == inspectionID {
                   return inspection
               }
           }
           return nil
       }
          private func getCurrentInspectorName() -> String {
        if let user = currentUser ?? users.first {
            return "\(user.firstName) \(user.lastName)"
        }
        return "Unknown Inspector"
    }
       
       private func getInspectorNameForInspection(_ inspection: Inspection) -> String {
           if let firstRecord = inspection.inspectionHistory.first {
               return firstRecord.inspectorName
           }
           return "Inspector not found"
       }
       
         // Existing CRUD Operations
       
       func getInspection(by id: UUID) -> Inspection? {
           return getInspectionByID(id)
       }
       
       func addInspection(_ inspection: Inspection, to projectID: UUID) {
           inspections.append(inspection)
           if let projectIndex = projects.firstIndex(where: { $0.id == projectID }) {
               projects[projectIndex].inspectionIDs.append(inspection.id)
           }
           saveAllData()
       }
       
       func updateInspection(_ inspection: Inspection) {
           if let index = inspections.firstIndex(where: { $0.id == inspection.id }) {
               inspections[index] = inspection
               saveAllData()
           }
       }
       
       func deleteInspection(_ inspection: Inspection) {
           inspections.removeAll { $0.id == inspection.id }
           for i in 0..<projects.count {
               projects[i].inspectionIDs.removeAll { $0 == inspection.id }
           }
           saveAllData()
       }
       
       func getInspections(for projectID: UUID) -> [Inspection] {
           return inspections.filter { $0.projectID == projectID }
       }
    
    
    // MARK: - Reports Statistics Methods
        
        func getTotalReportsCount() -> Int {
            return reports.count
        }
        
        func getThisMonthReportsCount() -> Int {
            let calendar = Calendar.current
            let currentDate = Date()
            let currentMonth = calendar.component(.month, from: currentDate)
            let currentYear = calendar.component(.year, from: currentDate)
            
            let thisMonthReports = reports.filter { report in
                let reportMonth = calendar.component(.month, from: report.generatedDate)
                let reportYear = calendar.component(.year, from: report.generatedDate)
                return reportMonth == currentMonth && reportYear == currentYear
            }.count
            
            return thisMonthReports
        }
        
        func getTotalDownloadsCount() -> Int {
            return reports.reduce(0) { $0 + ($1.downloadCount ?? 0) }
        }
        
        /// - Recent Reports Methods
        
        func getAllReports() -> [Report] {
            return reports.sorted { $0.generatedDate > $1.generatedDate }
        }

        func getReportTitle(_ report: Report) -> String {

            let projectName = getProjectName(for: report.projectID) ?? "All Projects"

            switch report.reportType {
            case .summary:
                let monthFormatter = DateFormatter()
                monthFormatter.dateFormat = "MMMM yyyy"
                return "\(monthFormatter.string(from: report.dateRange.startDate)) Summary"

            case .detailed:
                return "Detailed Report - \(projectName)"
            }
        }

          // Private Helper Methods
    
          public func getProjectName(for projectID: UUID?) -> String? {
            guard let projectID = projectID else { return nil }
            for project in projects {
                if project.id == projectID {
                    return project.name
                }
            }
            return nil
          }

    
    // MARK: - Report Generation Methods
    
    func createNewReport(
        projectID: UUID,
        reportType: ReportType,
        dateRange: DateRange,
        fileFormat: FileFormat,
        aiInsights: AIInsight? = nil
    ) -> Report? {
        let projectName = getProjectName(for: projectID) ?? "Project"
        let projectInspections = getInspections(for: projectID)
        
        // ML INTEGRATION: Use provided AI insights or nil
        
        let newReport = Report(
            projectID: projectID,
            reportType: reportType,
            dateRange: dateRange,
            generatedDate: Date(),
            fileFormat: fileFormat,
            shareableLink: nil,
            aiInsights: aiInsights
        )
        
        reports.insert(newReport, at: 0) // Newest first
        saveAllData()
        Task {
            await updateUserStatistics()
        }
        
        NotificationCenter.default.post(name: NSNotification.Name("ReportsUpdated"), object: nil)
        
        return newReport
    }

    func getLocalPDFURL(for report: Report) -> URL? {
        guard report.fileFormat == .pdf else { return nil }
        
        let fileName = "Report-\(report.id.uuidString).pdf"
        let documentsURL = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
        return documentsURL.appendingPathComponent(fileName)
    }

    
    // MARK: - Profile Screen Methods
        
    func getCurrentUserProfile() -> (fullName: String,
                                     phoneNumber: String,
                                     email: String,
                                     jobTitle: String,
                                     company: String,
                                     location: String,
                                     bio: String?,
                                     statistics: UserStatistics_Compatible,
                                     profileImageUrl: String?)? {

        guard let user = currentUser ?? users.first else {
            return nil
        }

        return (
            fullName: "\(user.firstName) \(user.lastName)",
            phoneNumber: user.phoneNumber,
            email: user.email,
            jobTitle: user.jobTitle,
            company: user.company,
            location: user.location,
            bio: user.bio,
            statistics: user.statistics,
            profileImageUrl: user.profileImageUrl
        )
    }
        
        private func updateUserProfile(fullName: String, jobTitle: String, company: String, email: String, phoneNumber: String, location: String, bio: String?, profileImageUrl: String?) -> Bool {
            guard var user = currentUser ?? users.first,
                  let userIndex = users.firstIndex(where: { $0.id == user.id }) else {
                return false
            }
            
            // Split full name if possible
            let components = fullName.components(separatedBy: " ")
            user.firstName = components.first ?? ""
            user.lastName = components.count > 1 ? components.last! : ""
            
            user.email = email
            user.phoneNumber = phoneNumber
            user.location = location
            user.bio = bio
            user.jobTitle = jobTitle
            user.company = company
            
            if let url = profileImageUrl {
                user.profileImageUrl = url
            }
            
            users[userIndex] = user
            currentUser = user
            saveAllData()
            
            return true
        }

        func updateUserProfileAsync(fullName: String, jobTitle: String, company: String, email: String, phoneNumber: String, location: String, bio: String?, profileImage: UIImage?, currentImageUrl: String?) async throws -> Bool {
            
            let finalImageUrl: String?
            if let newImage = profileImage, let imageData = newImage.jpegData(compressionQuality: 0.8) {
                // Try uploading to 'images' bucket; if it fails, the error will correctly propagate instead of failing silently
                // The user must create the 'images' bucket in Supabase and configure RLS policies
                finalImageUrl = try await StorageService.shared.uploadImage(imageData, bucket: "images")
            } else {
                finalImageUrl = currentImageUrl
            }
            
            // 2. Update local data
            let success = updateUserProfile(
                fullName: fullName,
                jobTitle: jobTitle,
                company: company,
                email: email,
                phoneNumber: phoneNumber,
                location: location,
                bio: bio,
                profileImageUrl: finalImageUrl
            )
            
            guard success, let updatedUser = currentUser else { return false }
            
            // 3. Sync to Supabase
            try await DataService.shared.updateUser(user: updatedUser)
            
            return true
        }
        
        func getUserStatistics() -> UserStatistics_Compatible? {
            return (currentUser ?? users.first)?.statistics
        }
        
        func updateUserStatistics() async {
            guard var user = currentUser ?? users.first, 
                  let userIndex = users.firstIndex(where: { $0.id == user.id }) else { return }
            
            do {
                let ic = try await DataService.shared.getTotalDefectsCount()
                let pc = try await DataService.shared.getActiveProjectsCount()
                let rc = try await DataService.shared.fetchReports().count
                
                user.inspectionsCount = ic
                user.projectsCount = pc
                user.reportsCount = rc
                
                users[userIndex] = user
                currentUser = user
                saveAllData()
            } catch {
                print("DEBUG: Failed to update user statistics from Supabase: \(error)")
            }
        }
        
        // MARK: - Account Settings Methods
        
        func getAccountSettings() -> (name: String, email: String, phoneNumber: String, jobTitle: String, company: String, twoFactorEnabled: Bool)? {
            guard let user = currentUser ?? users.first else {
                return nil
            }
            
            return (
                name: "\(user.firstName) \(user.lastName)",
                email: user.email,
                phoneNumber: user.phoneNumber,
                jobTitle: user.jobTitle,
                company: user.company,
                twoFactorEnabled: user.twoFactorEnabled
            )
        }
    func login(emailOrPhone: String, password: String) -> Bool {
        for user in users {
            if (emailOrPhone == user.email || emailOrPhone == user.phoneNumber) {
                // Password check would be here in legacy, but now uses Supabase Auth
                self.currentUser = user
                return true
            }
        }
        return false
    }

    func registerUser(user: User) {
        users.append(user)
        self.currentUser = user
        saveAllData()
    }

    func setCurrentUser(_ user: User) {
        self.currentUser = user
        if let index = users.firstIndex(where: { $0.id == user.id }) {
            users[index] = user
        } else {
            users.append(user)
        }
        
        // Clear local cache to prevent leakage into statistics for the new user
        self.projects.removeAll()
        self.inspections.removeAll()
        self.reports.removeAll()
        
        DataService.shared.clearAllCaches()
        saveAllData()
    }
        func updateAccountSettings(name: String, email: String, phoneNumber: String, jobTitle: String, company: String, department: String, employeeID: String) -> Bool {
            guard var user = currentUser ?? users.first, 
                  let userIndex = users.firstIndex(where: { $0.id == user.id }) else {
                return false
            }
            
            let components = name.components(separatedBy: " ")
            user.firstName = components.first ?? ""
            user.lastName = components.count > 1 ? components.last! : ""
            
            user.email = email
            user.phoneNumber = phoneNumber
            user.jobTitle = jobTitle
            user.company = company
            // department and employeeID ignored in flattened model for now
            
            users[userIndex] = user
            currentUser = user
            saveAllData()
            return true
        }
        
   
        func toggleTwoFactorAuthentication() -> Bool {
            guard var user = currentUser ?? users.first, let userIndex = users.firstIndex(where: { $0.id == user.id }) else {
                return false
            }
            
            user.twoFactorEnabled.toggle()
            users[userIndex] = user
            saveAllData()
            return user.twoFactorEnabled
        }
        
        func getTwoFactorStatus() -> Bool {
            return (currentUser ?? users.first)?.twoFactorEnabled ?? false
        }
        
        // MARK: - App Information Methods
        
        func getAppVersion() -> (version: String, build: String) {
            let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0.0"
            let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
            return (version: version, build: build)
        }
        
        func getNotificationSettings() -> [(title: String, isEnabled: Bool)] {
            // In a real app, this would be stored in UserDefaults
            return [
                ("Inspection Reminders", true),
                ("Critical Issues", true),
                ("Report Generation", true),
                ("Project Updates", true)
            ]
        }
        
        func updateNotificationSetting(title: String, isEnabled: Bool) -> Bool {
            // This would update UserDefaults
            print("Setting \(title) to \(isEnabled)")
            return true
        }
        
        func getPrivacySettings() -> [(title: String, description: String)] {
            return [
                ("Account Settings", "Manage your account preferences"),
                ("Privacy & Security", "Control your privacy and security settings"),
                ("Data & Storage", "Manage your app data and storage")
            ]
        }
        
        func getAboutInfo() -> String {
            return "CrackTrack is a comprehensive structural inspection app that helps inspectors track, monitor, and report on structural cracks and defects in buildings and infrastructure projects."
        }
        
        // MARK: - User Management Methods
        
        func signOut() -> Bool {
            // Clear all in-memory data so the next user starts fresh
            currentUser = nil
            projects.removeAll()
            inspections.removeAll()
            reports.removeAll()
            users.removeAll()
            DataService.shared.clearAllCaches()
            print("DEBUG: [Datafunctions] All local caches cleared on sign out.")
            return true
        }
        
        func deactivateAccount() -> Bool {
            // Simulate deactivation
            return true
        }
        
        func deleteAccount() -> Bool {
            // This clears all local data
            users.removeAll()
            projects.removeAll()
            inspections.removeAll()
            reports.removeAll()
            saveAllData()
            return true
        }
        
         ///Validation Methods
        func validateProfileData(fullName: String, email: String, phoneNumber: String) -> (isValid: Bool, errorMessage: String?) {
            if fullName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                return (false, "Full name is required")
            }
            
            if email.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                return (false, "Email is required")
            }
            
            if !isValidEmail(email) {
                return (false, "Please enter a valid email address")
            }
            
            if phoneNumber.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                return (false, "Phone number is required")
            }
            
            return (true, nil)
        }
        
        private func isValidEmail(_ email: String) -> Bool {
            let emailRegEx = "[A-Z0-9a-z._%+-]+@[A-Z0a-z.-]+\\.[A-Za-z]{2,64}"
            let emailPred = NSPredicate(format:"SELF MATCHES %@", emailRegEx)
            return emailPred.evaluate(with: email)
        }
    
    
    // MARK: - Notifications
    
    func loadNotificationsJSON() -> [NotificationItem] {
        guard let url = Bundle.main.url(forResource: "sampleNotifications", withExtension: "json") else {
            print("Missing sampleNotifications.json")
            return []
        }

        do {
            let data = try Data(contentsOf: url)
            let decoder = JSONDecoder()
            return try decoder.decode([NotificationItem].self, from: data)
        } catch {
            print("Failed to decode sampleNotifications.json:", error)
            return []
        }
    }


       
    // MARK: - Private Data Management
    
  
    
//    private func loadUsers() {
//        if let savedUsers = loadFromDisk(url: usersArchiveURL, type: [User].self) {
//            users = savedUsers
//        }
//    }
    
    private func loadProjects() { }
    private func loadInspections() { }
    private func loadReports() { }
    private func saveAllData() { }
    
    /// Generic saver for JSON to disk
        private func saveToDisk<T: Codable>(data: T, url: URL) {
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            encoder.dateEncodingStrategy = .iso8601
            do {
                let codedData = try encoder.encode(data)
                try codedData.write(to: url, options: .atomic)
            } catch {
                debugPrint("Failed to save \(url.lastPathComponent): \(error)")
            }
        }
    func getProjectByName(_ name: String) -> Project? {
        return projects.first { $0.name == name }
    }

    private func loadAllData() {
        print("Datafunctions: Pure-Backend Mode - Local data load skipped.")
    }
    
    private func loadSampleDataFromBundle() -> Bool {
        return false
    }
            
            
        }
    
