import Foundation

#if canImport(FoundationModels)
import FoundationModels
#endif

class AIEngine {
    
    static let shared = AIEngine()
    private init() {}
    
    func suggestReportParameters(from analysis: AIInsight) -> (type: ReportType, format: FileFormat) {
        let risk = analysis.projectSummary.riskClassification.lowercased()
        return (risk.contains("high") || risk.contains("critical")) ? (.detailed, .pdf) : (.summary, .pdf)
    }
    
    func analyze(inspections: [Inspection]) async throws -> AIInsight {
        
        let base = LogicBasedService.generateInsight(for: inspections)
        
        if #available(iOS 18.0, *),
           AIAvailabilityChecker.isAvailable {
            
            do {
                let enhanced = try await AppleIntelligenceService.enhance(
                    base: base,
                    inspections: inspections
                )
                return enhanced
            } catch {
                print("AI failed: \(error)")
                var errorBase = base
                errorBase.projectSummary.executiveSummary = "Apple Intelligence Error: \(error.localizedDescription)"
                return errorBase
            }
        }
        
        return base
    }
}

// MARK: - Apple Intelligence Layer

private struct AppleIntelligenceService {
    
    @available(iOS 18.0, *)
    static func enhance(base: AIInsight, inspections: [Inspection]) async throws -> AIInsight {
        
        let prompt = constructPrompt(from: inspections)
        let session = LanguageModelSession()
        
        let response = try await session.respond(to: prompt)
        let text = response.content.trimmingCharacters(in: .whitespacesAndNewlines)
        
        //  FALLBACK IF EMPTY
        guard !text.isEmpty else {
            return base
        }
        
        let parsed = parseAIResponse(text)
        
        var enhanced = base
        
        // Safe injection (only if parsed properly)
        if !parsed.summary.isEmpty {
            enhanced.projectSummary.executiveSummary = parsed.summary
        } else {
            // If parser couldn't find "SUMMARY:", show the raw text so it doesn't just silently fail.
            enhanced.projectSummary.executiveSummary = "Raw AI Response:\n" + text
        }
        
        if !parsed.risk.isEmpty {
            enhanced.projectSummary.deteriorationTrend = parsed.risk
        }
        
        if !parsed.actions.isEmpty {
            enhanced.projectSummary.immediateActions = parsed.actions
        }
        
        if !parsed.observations.isEmpty {
            enhanced.projectSummary.systemicPatternDetected = parsed.observations
        }
        
        if !parsed.maintenance.isEmpty {
            enhanced.projectSummary.longTermPrevention = parsed.maintenance
            enhanced.projectSummary.shortTermPlan30Days = [] 
        }
        
        // Map per-finding recommendations
        for i in 0..<enhanced.detailedInspections.count {
            let id = String(i + 1)
            if let rec = parsed.findings[id] {
                enhanced.detailedInspections[i].aiCorrectiveRecommendation = rec
            }
        }
        
        return enhanced
    }
    
    //  STRONG PROMPT (MORE STABLE)
    @available(iOS 18.0, *)
    static func constructPrompt(from inspections: [Inspection]) -> String {
        
        var data = ""
        
        for item in inspections {
            data += """
            - Location: \(item.location) (Crack Type: \(item.crackType.rawValue), Severity: \(item.severity.rawValue), Width: \(item.width)mm, Length: \(item.length)m, Description: \(item.description))
            """
        }

        return """
        Act as an expert structural engineer. Analyze the following crack inspection data:
        
        \(data)

        Based on the data above, provide a professional assessment formatted exactly as follows:
        
        Important Guidelines:
        - If cracks are surface-level or hairline (width < 0.2mm), avoid attributing them to systemic soil/foundation failure unless explicitly labeled as 'Settlement'.
        - Focus on material, environmental, or thermal stressors for non-structural cracks.
        - Avoid repetitive or generic mentions of 'soil compaction' unless clearly supported by the data.
        - IMPORTANT: Use the EXACT numerical values and units provided in the input data (e.g., if input says 3mm, do not write 0.003mm). DO NOT perform your own unit conversions or rounding.
        
        SUMMARY:
        (Write a 3-4 sentence comprehensive summary of the structural issues found.)

        RISK:
        (Write a 1 sentence overall risk assessment and deterioration trend.)

        ACTIONS:
        (Write 3-4 immediate, actionable repair steps as clean bullet points starting with "• ". Do not use headers.)
        
        OBSERVATIONS:
        (Write 3-4 technical observations identifying systemic patterns or root causes as clean bullet points starting with "• ". Do not use headers.)
        
        MAINTENANCE:
        (Write 3-4 long-term maintenance recommendations as clean bullet points starting with "• ". Do not use headers.)

        FINDINGS:
        (For each inspection ID provided above, write a 1-sentence specific technical recommendation. Format: #ID: recommendation.)
        """
    }
    
    //  FOOLPROOF STATE-MACHINE PARSER
    static func parseAIResponse(_ text: String) -> (summary: String, risk: String, actions: [String], observations: String, maintenance: [String], findings: [String: String]) {
        var summaryLines = [String]()
        var riskLines = [String]()
        var actionLines = [String]()
        var observationLines = [String]()
        var maintenanceLines = [String]()
        var findingRecs = [String: String]()
        
        enum State { case none, summary, risk, actions, observations, maintenance, findings }
        var state: State = .none
        
        let lines = text.split(separator: "\n")
        
        for line in lines {
            let cleanLine = line.replacingOccurrences(of: "*", with: "").trimmingCharacters(in: .whitespaces)
            let upper = cleanLine.uppercased()
            
            // Section Boundary Detection
            if upper.hasPrefix("SUMMARY") || (upper.contains("SUMMARY") && cleanLine.count < 30) {
                state = .summary
                continue
            } else if upper.hasPrefix("RISK") || (upper.contains("RISK") && cleanLine.count < 30) {
                state = .risk
                continue
            } else if upper.hasPrefix("ACTION") || (upper.contains("ACTION") && cleanLine.count < 30) {
                state = .actions
                continue
            } else if upper.hasPrefix("OBSERVATION") || (upper.contains("OBSERVATION") && cleanLine.count < 30) {
                state = .observations
                continue
            } else if upper.hasPrefix("MAINTENANCE") || (upper.contains("MAINTENANCE") && cleanLine.count < 30) {
                state = .maintenance
                continue
            } else if upper.hasPrefix("FINDINGS") || (upper.contains("FINDINGS") && cleanLine.count < 30) {
                state = .findings
                continue
            } else if upper.hasPrefix("DATA") {
                break
            }
            
            if cleanLine.isEmpty { continue }
            
            // Text Accumulation
            switch state {
            case .summary:
                summaryLines.append(cleanLine)
            case .risk:
                riskLines.append(cleanLine)
            case .actions, .maintenance:
                var actionText = cleanLine
                
                // Strip common bullet characters
                if actionText.hasPrefix("-") || actionText.hasPrefix("•") || actionText.hasPrefix(">") {
                    actionText = String(actionText.dropFirst()).trimmingCharacters(in: .whitespaces)
                } else if let dotIndex = actionText.firstIndex(of: ".") {
                    // Try to strip numbered lists like "1. ", "2. "
                    let prefix = actionText[..<dotIndex]
                    if Int(prefix) != nil {
                        actionText = String(actionText[actionText.index(after: dotIndex)...]).trimmingCharacters(in: .whitespaces)
                    }
                }
                
                if !actionText.isEmpty {
                    if state == .actions {
                        actionLines.append(actionText)
                    } else {
                        maintenanceLines.append(actionText)
                    }
                }
            case .observations:
                observationLines.append(cleanLine)
            case .findings:
                if cleanLine.contains(":") {
                    let parts = cleanLine.split(separator: ":", maxSplits: 1).map { String($0).trimmingCharacters(in: .whitespaces) }
                    if parts.count == 2 {
                        let id = parts[0].replacingOccurrences(of: "#", with: "")
                        findingRecs[id] = parts[1]
                    }
                }
            case .none:
                // If it starts outputting data before a header, guess it's a summary
                if !cleanLine.hasPrefix("- Location") {
                    summaryLines.append(cleanLine)
                }
            }
        }
        
        return (summaryLines.joined(separator: " "), riskLines.joined(separator: " "), actionLines, observationLines.joined(separator: " "), maintenanceLines, findingRecs)
    }
}

// MARK: - Availability Checker

struct AIAvailabilityChecker {
    
    static var isAvailable: Bool {
#if canImport(FoundationModels)
        if #available(iOS 18.0, *) {
            return true
        }
#endif
        return false
    }
}

// MARK: - Logic Engine

private struct LogicBasedService {
    
    static func generateInsight(for inspections: [Inspection]) -> AIInsight {
        
        let total = inspections.count
        
        let grouped = Dictionary(grouping: inspections, by: { $0.severity })
        
        let critical = grouped[.critical]?.count ?? 0
        let high = grouped[.high]?.count ?? 0
        let medium = grouped[.medium]?.count ?? 0
        
        let risk: String = {
            if critical > 0 { return "Critical Risk" }
            if high > 0 { return "High Risk" }
            return "Moderate Risk"
        }()
        
        let summaryText = """
        AI-enhanced analysis is available on supported devices. Showing standard engineering report.

        Total inspections: \(total).
        Critical: \(critical), High: \(high), Medium: \(medium).
        """
        
        let summary = ProjectSummaryAI(
            executiveSummary: summaryText,
            inspectionStatistics: .init(
                totalInspections: total,
                severityBreakdown: [
                    "Critical": critical,
                    "High": high,
                    "Medium": medium
                ]
            ),
            structuralHealthScore: StructuralHealthScoreAI(
                score: 0,
                reasoning: "Not calculated"
            ),
            riskClassification: risk,
            deteriorationTrend: "No historical comparison available",
            systemicPatternDetected: "No systemic pattern detected",
            budgetRiskCategory: "Moderate",
            immediateActions: inspections
                .filter { $0.severity == .critical || $0.severity == .high }
                .map { "Inspect and address crack at \($0.location)" },
            shortTermPlan30Days: ["Re-evaluate critical areas"],
            longTermPrevention: ["Routine inspections"]
        )
        
        let detailed = inspections.map { item in
            
            DetailedInspectionAI(
                inspectionId: item.id.uuidString,
                floorUnit: "N/A",
                locationType: item.location,
                date: item.date.formatted(date: .numeric, time: .omitted),
                measurements: [
                    "width": item.width,
                    "length": item.length
                ],
                severity: item.severity.rawValue,
                riskAnalysis:
                    "\(item.crackType.rawValue.capitalized) crack at \(item.location) with width \(item.width)mm.",
                deteriorationAnalysis:
                    item.description.lowercased().contains("grow")
                    ? "Growth indicated in description"
                    : "No historical comparison available",
                aiCorrectiveRecommendation:
                    "AI Analysis Unavailable. Manual engineering review required based on \(item.severity.rawValue.lowercased()) severity and \(item.crackType.rawValue.lowercased()) crack.",
                preventiveAction:
                    "Prevent recurrence based on \(item.crackType.rawValue.lowercased()) behavior.",
                urgencyLevel:
                    item.severity == .critical ? "Immediate"
                    : item.severity == .high ? "7 Days"
                    : "Routine",
                longTermImpact:
                    "Potential structural impact if condition persists.",
                photoAnalysis:
                    "No image analysis available"
            )
        }
        
        return AIInsight(
            projectSummary: summary,
            detailedInspections: detailed
        )
    }
}
