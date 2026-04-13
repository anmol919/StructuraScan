//
//  Structure.swift
//  homeScreen
//
//  Created by AARYUSHI on 17/11/25.
//



import Foundation
import UIKit

// User Profile Structure
// User Profile Structure
struct User: Equatable, Codable {
    let id: UUID
    // Flattened data matching public.users table
    var firstName: String
    var lastName: String
    var jobTitle: String
    var company: String
    var email: String
    var phoneNumber: String
    var location: String
    var bio: String?
    var profileImageUrl: String?
    var twoFactorEnabled: Bool
    
    // Additional Profile Settings (Required by DB)
    var settingName: String
    var settingEmail: String
    var settingPhoneNumber: String
    var settingJobTitle: String
    var companyDepartment: String
    var companyEmployeeId: String
    
    // Statistics
    var inspectionsCount: Int
    var projectsCount: Int
    var reportsCount: Int
    
    enum CodingKeys: String, CodingKey {
        case id
        case firstName = "first_name"
        case lastName = "last_name"
        case jobTitle = "job_title"
        case company, email, location, bio
        case phoneNumber = "phone_number"
        case profileImageUrl = "profile_image_url"
        case twoFactorEnabled = "two_factor_enabled"
        case settingName = "setting_name"
        case settingEmail = "setting_email"
        case settingPhoneNumber = "setting_phone_number"
        case settingJobTitle = "setting_job_title"
        case companyDepartment = "company_department"
        case companyEmployeeId = "company_employee_id"
        case inspectionsCount = "stat_inspections_count"
        case projectsCount = "stat_projects_count"
        case reportsCount = "stat_reports_count"
    }
    
    
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.id = try container.decode(UUID.self, forKey: .id)

        // Core profile fields — use decodeIfPresent with safe defaults to survive NULL DB values
        let decodeFirstName = (try? container.decodeIfPresent(String.self, forKey: .firstName)) ?? ""
        let decodeLastName  = (try? container.decodeIfPresent(String.self, forKey: .lastName))  ?? ""
        let decodeSettingName  = (try? container.decodeIfPresent(String.self, forKey: .settingName))  ?? ""
        let decodePhone        = (try? container.decodeIfPresent(String.self, forKey: .phoneNumber))  ?? ""
        let decodeSettingPhone = (try? container.decodeIfPresent(String.self, forKey: .settingPhoneNumber)) ?? ""

        // Sync logic during decoding: if firstName is empty but settingName isn't, use settingName.
        self.settingName = decodeSettingName
        if decodeFirstName.isEmpty && !decodeSettingName.isEmpty && decodeSettingName != "User" {
            let parts = decodeSettingName.components(separatedBy: " ")
            self.firstName = parts.first ?? ""
            self.lastName = parts.count > 1 ? parts.dropFirst().joined(separator: " ") : ""
        } else {
            self.firstName = decodeFirstName
            self.lastName = decodeLastName
        }

        // Sync phone logic during decoding
        self.settingPhoneNumber = decodeSettingPhone
        if decodePhone.isEmpty && !decodeSettingPhone.isEmpty {
            self.phoneNumber = decodeSettingPhone
        } else {
            self.phoneNumber = decodePhone
        }

        self.jobTitle  = (try? container.decodeIfPresent(String.self, forKey: .jobTitle))  ?? ""
        self.company   = (try? container.decodeIfPresent(String.self, forKey: .company))   ?? ""
        self.email     = try container.decode(String.self, forKey: .email)   // required
        self.location  = (try? container.decodeIfPresent(String.self, forKey: .location))  ?? "Unknown"
        self.bio               = try container.decodeIfPresent(String.self, forKey: .bio)
        self.profileImageUrl   = try container.decodeIfPresent(String.self, forKey: .profileImageUrl)
        self.twoFactorEnabled  = (try? container.decodeIfPresent(Bool.self, forKey: .twoFactorEnabled)) ?? false
        self.settingEmail      = (try? container.decodeIfPresent(String.self, forKey: .settingEmail))    ?? ""
        self.settingJobTitle   = (try? container.decodeIfPresent(String.self, forKey: .settingJobTitle)) ?? ""
        self.companyDepartment = (try? container.decodeIfPresent(String.self, forKey: .companyDepartment)) ?? ""
        self.companyEmployeeId = (try? container.decodeIfPresent(String.self, forKey: .companyEmployeeId)) ?? ""
        self.inspectionsCount  = (try? container.decodeIfPresent(Int.self, forKey: .inspectionsCount)) ?? 0
        self.projectsCount     = (try? container.decodeIfPresent(Int.self, forKey: .projectsCount))    ?? 0
        self.reportsCount      = (try? container.decodeIfPresent(Int.self, forKey: .reportsCount))     ?? 0
    }

    init(id: UUID? = nil, firstName: String = "", lastName: String = "", jobTitle: String = "User", company: String = "Unknown", email: String = "", phoneNumber: String = "", location: String = "Unknown", bio: String? = nil, profileImageUrl: String? = nil, twoFactorEnabled: Bool = false) {
        self.id = id ?? UUID()
        self.firstName = firstName
        self.lastName = lastName
        self.jobTitle = jobTitle
        self.company = company
        self.email = email
        self.phoneNumber = phoneNumber
        self.location = location
        self.bio = bio
        self.profileImageUrl = profileImageUrl
        self.twoFactorEnabled = twoFactorEnabled
        
        // Default sync
        let fullName = "\(firstName) \(lastName)".trimmingCharacters(in: .whitespaces)
        self.settingName = fullName.isEmpty ? "User" : fullName
        self.settingEmail = email
        self.settingPhoneNumber = phoneNumber
        self.settingJobTitle = jobTitle
        self.companyDepartment = "Unknown"
        self.companyEmployeeId = ""
        
        self.inspectionsCount = 0
        self.projectsCount = 0
        self.reportsCount = 0
    }

    // MARK: - Legacy Compatibility Support
    // Providing computed properties to match old nested structure for minimal UI breakage
    
    var profileInfo: ProfileInfo_Compatible {
        return ProfileInfo_Compatible(user: self)
    }
    
    var accountSettings: AccountSettings_Compatible {
        return AccountSettings_Compatible(user: self)
    }
    
    var statistics: UserStatistics_Compatible {
        return UserStatistics_Compatible(user: self)
    }

    static func ==(lhs: User, rhs: User) -> Bool {
        return lhs.id == rhs.id
    }
}

// Compatibility Shims to prevent massive UI refactoring
struct ProfileInfo_Compatible {
    private var user: User
    init(user: User) { self.user = user }
    var firstName: String { user.firstName }
    var lastName: String { user.lastName }
    var jobTitle: String { user.jobTitle }
    var company: String { user.company }
    var email: String { user.email }
    var phoneNumber: String { user.phoneNumber }
    var location: String { user.location }
    var bio: String? { user.bio }
    var profileImageUrl: String? { user.profileImageUrl }
}

struct AccountSettings_Compatible {
    private var user: User
    init(user: User) { self.user = user }
    var name: String { "\(user.firstName) \(user.lastName)" }
    var email: String { user.email }
    var phoneNumber: String { user.phoneNumber }
    var jobTitle: String { user.jobTitle }
    var twoFactorEnabled: Bool { user.twoFactorEnabled }
    var companyInfo: CompanyInfo_Compatible { CompanyInfo_Compatible(user: user) }
}

struct CompanyInfo_Compatible {
    private var user: User
    init(user: User) { self.user = user }
    var company: String { user.company }
    var department: String { "Unknown" }
    var employeeID: String { "Unknown" }
}

struct UserStatistics_Compatible {
    private var user: User
    init(user: User) { self.user = user }
    var inspectionsCount: Int { user.inspectionsCount }
    var projectsCount: Int { user.projectsCount }
    var reportsCount: Int { user.reportsCount }
}

// Project Structure
struct Project: Equatable, Codable {
    let id: UUID
    var userID: UUID? // Reference to parent user
    var name: String
    var location: String
    var description: String?
    var status: ProjectStatus
    var imageUrl: String? // Changed from imageData to imageUrl
    var startDate: Date
    var expectedCompletionDate: Date
    var projectManager: String
    var inspectionIDs: [UUID] = [] // Local reference, not in DB table
    var reportID: UUID? // One-to-one with report   
    
    // Coding keys to match Supabase snake_case columns
    enum CodingKeys: String, CodingKey {
        case id
        case userID = "user_id"
        case name, location, description, status
        case imageUrl = "image_url"
        case startDate = "start_date"
        case expectedCompletionDate = "expected_completion_date"
        case projectManager = "project_manager"
        case reportID = "report_id"
    }

    init(userID: UUID? = nil, name: String, location: String, description: String?, status: ProjectStatus, imageUrl: String?, startDate: Date, expectedCompletionDate: Date, projectManager: String, inspectionIDs: [UUID] = [], reportID: UUID? = nil) {
        self.id = UUID()
        self.userID = userID
        self.name = name
        self.location = location
        self.description = description
        self.status = status
        self.imageUrl = imageUrl
        self.startDate = startDate
        self.expectedCompletionDate = expectedCompletionDate
        self.projectManager = projectManager
        self.inspectionIDs = inspectionIDs
        self.reportID = reportID
    }

    // Manual Decoder
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.id = try container.decode(UUID.self, forKey: .id)
        
        // Handle user_id with fallback/logging
        do {
            self.userID = try container.decodeIfPresent(UUID.self, forKey: .userID)
        } catch {
            print("DEBUG: [Project Decoder] Failed to decode user_id as UUID: \(error)")
            self.userID = nil
        }
        
        self.name = try container.decode(String.self, forKey: .name)
        self.location = try container.decode(String.self, forKey: .location)
        self.description = try container.decodeIfPresent(String.self, forKey: .description)
        self.status = try container.decode(ProjectStatus.self, forKey: .status)
        self.imageUrl = try container.decodeIfPresent(String.self, forKey: .imageUrl)
        self.startDate = try container.decode(Date.self, forKey: .startDate)
        self.expectedCompletionDate = try container.decode(Date.self, forKey: .expectedCompletionDate)
        self.projectManager = try container.decode(String.self, forKey: .projectManager)
        self.reportID = try container.decodeIfPresent(UUID.self, forKey: .reportID)
        self.inspectionIDs = [] // Managed separately
    }

    // Manual Encode
    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encodeIfPresent(userID, forKey: .userID)
        try container.encode(name, forKey: .name)
        try container.encode(location, forKey: .location)
        try container.encodeIfPresent(description, forKey: .description)
        try container.encode(status, forKey: .status)
        try container.encodeIfPresent(imageUrl, forKey: .imageUrl)
        try container.encode(startDate, forKey: .startDate)
        try container.encode(expectedCompletionDate, forKey: .expectedCompletionDate)
        try container.encode(projectManager, forKey: .projectManager)
        try container.encodeIfPresent(reportID, forKey: .reportID)
    }

    static func ==(lhs: Project, rhs: Project) -> Bool {
        return lhs.id == rhs.id
    }
}

enum ProjectStatus: String, Codable, CaseIterable {
    case active = "Active"
    case pending = "Pending"
    case completed = "Completed"
}

// Inspection Structure
struct Inspection: Equatable, Codable {
    let id: UUID
    var projectID: UUID // Reference to parent project
    var date: Date
    var location: String
    var crackType: CrackType
    var severity: SeverityLevel
    
    // Flatted out measurements for DB simplicity
    var length: Double
    var width: Double
    var depth: Double
    
    var description: String
    var notes: String?
    var imageUrls: [String]? // Changed from images [Data]
    var status: InspectionStatus
    var statusUpdatedAt: Date?
    var anchorID: UUID? // Reference to AR anchor for relocation
    var inspectionHistory: [InspectionHistoryItem] = []
    
    enum CodingKeys: String, CodingKey {
        case id
        case projectID = "project_id"
        case date, location, description, notes, status
        case crackType = "crack_type"
        case severity = "severity"
        case length = "measurement_length"
        case width = "measurement_width"
        case depth = "measurement_depth"
        case imageUrls = "image_urls"
        case statusUpdatedAt = "status_updated_at"
        case anchorID = "anchor_id"
        // case inspectionHistory = "inspection_history" // In its own table
    }
    
    init(projectID: UUID, date: Date, location: String, crackType: CrackType, severity: SeverityLevel, length: Double, width: Double, depth: Double, description: String, notes: String?, imageUrls: [String]?, status: InspectionStatus, anchorID: UUID? = nil, inspectionHistory: [InspectionHistoryItem] = []) {
        self.id = UUID()
        self.projectID = projectID
        self.date = date
        self.location = location
        self.crackType = crackType
        self.severity = severity
        self.length = length
        self.width = width
        self.depth = depth
        self.description = description
        self.notes = notes
        self.imageUrls = imageUrls
        self.status = status
        self.anchorID = anchorID
        self.inspectionHistory = inspectionHistory
    }

    // Manual Decoder
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.id = try container.decode(UUID.self, forKey: .id)
        self.projectID = try container.decode(UUID.self, forKey: .projectID)
        self.date = try container.decode(Date.self, forKey: .date)
        self.location = try container.decode(String.self, forKey: .location)
        self.crackType = try container.decode(CrackType.self, forKey: .crackType)
        self.severity = try container.decode(SeverityLevel.self, forKey: .severity)
        self.length = try container.decode(Double.self, forKey: .length)
        self.width = try container.decode(Double.self, forKey: .width)
        self.depth = try container.decode(Double.self, forKey: .depth)
        self.description = try container.decode(String.self, forKey: .description)
        self.notes = try container.decodeIfPresent(String.self, forKey: .notes)
        self.imageUrls = try container.decodeIfPresent([String].self, forKey: .imageUrls)
        self.status = try container.decode(InspectionStatus.self, forKey: .status)
        self.anchorID = try container.decodeIfPresent(UUID.self, forKey: .anchorID)
        self.statusUpdatedAt = try container.decodeIfPresent(Date.self, forKey: .statusUpdatedAt)
        self.inspectionHistory = [] // Managed separately
    }

    // Manual Encode
    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(projectID, forKey: .projectID)
        try container.encode(date, forKey: .date)
        try container.encode(location, forKey: .location)
        try container.encode(crackType, forKey: .crackType)
        try container.encode(severity, forKey: .severity)
        try container.encode(length, forKey: .length)
        try container.encode(width, forKey: .width)
        try container.encode(depth, forKey: .depth)
        try container.encode(description, forKey: .description)
        try container.encodeIfPresent(notes, forKey: .notes)
        try container.encodeIfPresent(imageUrls, forKey: .imageUrls)
        try container.encode(status, forKey: .status)
        try container.encodeIfPresent(statusUpdatedAt, forKey: .statusUpdatedAt)
    }

    static func ==(lhs: Inspection, rhs: Inspection) -> Bool {
        return lhs.id == rhs.id
    }
}

// Keeping this around for UI compatibility if needed, but DB uses flattened columns
struct CrackMeasurements: Equatable, Codable {
    var length: Double // in cm or meters
    var width: Double // in mm
    var depth: Double // in mm
}

enum CrackType: String, Codable, CaseIterable {
    case surface = "Surface"
    case structural = "Structural"
    case settlement = "Settlement"
    case thermal = "Thermal"
}

enum SeverityLevel: String, Codable, CaseIterable {
    case low = "Low"
    case medium = "Medium"
    case high = "High"
    case critical = "Critical"
}

enum InspectionStatus: String, Codable, CaseIterable {
    case pendingReview = "Pending Review"
    case inProgress = "In Progress"
    case resolved = "Resolved"
    case monitoring = "Monitoring"
}

struct InspectionHistoryItem: Equatable, Codable {
    let id: UUID
    var inspectorName: String
    var date: Date
    var measurements: CrackMeasurements?
    var severity: SeverityLevel?
    var description: String?
    var notes: String?
    var images: [Data]?
}


struct TimelineEvent {
    let title: String
    let date: String     // yyyy-MM-dd
    let time: String     // hh:mm a
    let type: TimelineEventType
    let isCompleted: Bool
}

enum TimelineEventType {
    case inspection
    case statusUpdate
    case issueIdentified
    case completion
    case inspectionStatus
}




// Report Structure
struct Report: Equatable, Codable {
    let id: UUID
    var projectID: UUID // One-to-one relationship with project
    var reportType: ReportType
    var dateRange: DateRange
    var generatedDate: Date
    var fileFormat: FileFormat
    var shareableLink: String?
    var aiInsights: AIInsight? // AI-powered structural analysis
    var downloadCount: Int? = 0 // Track real downloads

    enum CodingKeys: String, CodingKey {
        case id
        case projectID = "project_id"
        case reportType = "report_type"
        case generatedDate = "generated_date"
        case fileFormat = "file_format"
        case shareableLink = "shareable_link"
        case aiInsights = "ai_insights"
        case downloadCount = "download_count"
        case startDate = "date_range_start"
        case endDate = "date_range_end"
    }

    init(projectID: UUID, reportType: ReportType, dateRange: DateRange, generatedDate: Date, fileFormat: FileFormat, shareableLink: String?, aiInsights: AIInsight? = nil, downloadCount: Int? = 0) {
        self.id = UUID()
        self.projectID = projectID
        self.reportType = reportType
        self.dateRange = dateRange
        self.generatedDate = generatedDate
        self.fileFormat = fileFormat
        self.shareableLink = shareableLink
        self.aiInsights = aiInsights
        self.downloadCount = downloadCount
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(UUID.self, forKey: .id)
        projectID = try container.decode(UUID.self, forKey: .projectID)
        reportType = try container.decode(ReportType.self, forKey: .reportType)
        generatedDate = try container.decode(Date.self, forKey: .generatedDate)
        fileFormat = try container.decode(FileFormat.self, forKey: .fileFormat)
        shareableLink = try container.decodeIfPresent(String.self, forKey: .shareableLink)
        aiInsights = try container.decodeIfPresent(AIInsight.self, forKey: .aiInsights)
        downloadCount = try container.decodeIfPresent(Int.self, forKey: .downloadCount)
        
        // Reconstruct DateRange
        let start = try container.decode(Date.self, forKey: .startDate)
        let end = try container.decode(Date.self, forKey: .endDate)
        dateRange = DateRange(startDate: start, endDate: end)
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(projectID, forKey: .projectID)
        try container.encode(reportType, forKey: .reportType)
        try container.encode(generatedDate, forKey: .generatedDate)
        try container.encode(fileFormat, forKey: .fileFormat)
        try container.encodeIfPresent(shareableLink, forKey: .shareableLink)
        try container.encodeIfPresent(aiInsights, forKey: .aiInsights)
        try container.encodeIfPresent(downloadCount, forKey: .downloadCount)
        
        // Flatten DateRange
        try container.encode(dateRange.startDate, forKey: .startDate)
        try container.encode(dateRange.endDate, forKey: .endDate)
    }

    static func ==(lhs: Report, rhs: Report) -> Bool {
        return lhs.id == rhs.id
    }
}

struct AIInsight: Equatable, Codable {
    var projectSummary: ProjectSummaryAI
    var detailedInspections: [DetailedInspectionAI]
    
    enum CodingKeys: String, CodingKey {
        case projectSummary = "project_summary"
        case detailedInspections = "detailed_inspections"
    }

    // Helper for legacy support or simpler UI
    var riskLevel: SeverityLevel {
        let level = projectSummary.riskClassification.lowercased()
        if level.contains("critical") { return .critical }
        if level.contains("high") { return .high }
        if level.contains("medium") { return .medium }
        return .low
    }
}

struct ProjectSummaryAI: Equatable, Codable {
    var executiveSummary: String
    var inspectionStatistics: InspectionStatisticsAI
    var structuralHealthScore: StructuralHealthScoreAI
    var riskClassification: String
    var deteriorationTrend: String
    var systemicPatternDetected: String
    var budgetRiskCategory: String
    var immediateActions: [String]
    var shortTermPlan30Days: [String]
    var longTermPrevention: [String]
    
    enum CodingKeys: String, CodingKey {
        case executiveSummary = "executive_summary"
        case inspectionStatistics = "inspection_statistics"
        case structuralHealthScore = "structural_health_score"
        case riskClassification = "risk_classification"
        case deteriorationTrend = "deterioration_trend"
        case systemicPatternDetected = "systemic_pattern_detected"
        case budgetRiskCategory = "budget_risk_category"
        case immediateActions = "immediate_actions"
        case shortTermPlan30Days = "short_term_plan_30_days"
        case longTermPrevention = "long_term_prevention"
    }
}

struct InspectionStatisticsAI: Equatable, Codable {
    var totalInspections: Int
    var severityBreakdown: [String: Int]
    
    enum CodingKeys: String, CodingKey {
        case totalInspections = "total_inspections"
        case severityBreakdown = "severity_breakdown"
    }
}

struct StructuralHealthScoreAI: Equatable, Codable {
    var score: Int
    var reasoning: String
}

struct DetailedInspectionAI: Equatable, Codable {
    var inspectionId: String
    var floorUnit: String
    var locationType: String
    var date: String
    var measurements: [String: Double]
    var severity: String
    var riskAnalysis: String
    var deteriorationAnalysis: String
    var aiCorrectiveRecommendation: String
    var preventiveAction: String
    var urgencyLevel: String
    var longTermImpact: String
    var photoAnalysis: String
    
    enum CodingKeys: String, CodingKey {
        case inspectionId = "inspection_id"
        case floorUnit = "floor_unit"
        case locationType = "location_type"
        case date = "date"
        case measurements, severity
        case riskAnalysis = "risk_analysis"
        case deteriorationAnalysis = "deterioration_analysis"
        case aiCorrectiveRecommendation = "ai_corrective_recommendation"
        case preventiveAction = "preventive_action"
        case urgencyLevel = "urgency_level"
        case longTermImpact = "long_term_impact"
        case photoAnalysis = "photo_analysis"
    }
}

enum ReportType: String, Codable, CaseIterable {
    case summary = "Summary"
    case detailed = "Detailed"
}

struct DateRange: Equatable, Codable, Hashable {
    var startDate: Date
    var endDate: Date
    
    enum CodingKeys: String, CodingKey {
        case startDate = "start_date"
        case endDate = "end_date"
    }
}

enum FileFormat: String, Codable, CaseIterable, Hashable {
    case pdf = "PDF"
    case excel = "Excel"
}


//Notification
struct NotificationItem: Codable, Equatable {
    let id: UUID
    let title: String
    let description: String
    let time: String
    let type: NotificationType
    var isRead: Bool
}

enum NotificationType: String , Codable {
    case scan = "Scan"
    case report = "Report"
    case system = "System"
    case project = "Project"
    
    var color: UIColor {
        switch self {
        case .scan: return UIColor.systemBlue
        case .report: return UIColor.systemGray
        case .system: return UIColor.systemPurple
        case .project: return UIColor.systemGreen
        }
    }
    
    var iconName: String {
        switch self {
        case .scan: return "camera.fill"
        case .report: return "doc.text.fill"
        case .system: return "gear"
        case .project: return "folder.fill"
        }
    }
}
