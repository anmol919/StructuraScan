import UIKit

class PDFGenerator {

    // MARK: - Main Entry Point
    static func generateReportPDF(
        report: Report,
        project: Project,
        inspectorName: String,
        inspections: [Inspection]
    ) async -> URL? {
        let safeName = project.name.replacingOccurrences(of: "/", with: "-").replacingOccurrences(of: "\\", with: "-")
        let fileName = "\(safeName) - \(report.reportType.rawValue).pdf"
        
        let documentsURL = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
        let fileURL = documentsURL.appendingPathComponent(fileName)

        let pageRect = CGRect(x: 0, y: 0, width: 595, height: 842) // A4
        let renderer = UIGraphicsPDFRenderer(bounds: pageRect)

        let margin: CGFloat = 40
        let contentWidth = pageRect.width - margin * 2
        let pageBottom: CGFloat = pageRect.height - 30 // Increased usable area

        let fonts = ReportFonts()
        let dateFormatter = DateFormatter()
        dateFormatter.dateStyle = .medium
        
        let isDetailed = report.reportType == .detailed

        // Helper for text height
        func height(for text: String, font: UIFont, width: CGFloat) -> CGFloat {
            let rect = NSString(string: text).boundingRect(
                with: CGSize(width: width, height: .greatestFiniteMagnitude),
                options: [.usesLineFragmentOrigin, .usesFontLeading],
                attributes: [NSAttributedString.Key.font: font],
                context: nil
            )
            return ceil(rect.height)
        }

        // Helper to fetch image from URL
        func fetchImage(from urlString: String) async -> UIImage? {
            var finalURL: URL? = URL(string: urlString)
            if finalURL == nil, let encoded = urlString.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) {
                finalURL = URL(string: encoded)
            }
            guard let url = finalURL else { return nil }
            do {
                let (data, _) = try await URLSession.shared.data(from: url)
                return UIImage(data: data)
            } catch {
                return nil
            }
        }

        // Pre-fetch images in parallel
        var projectImage: UIImage? = nil
        var inspectionImages: [String: UIImage] = [:]
        
        await withTaskGroup(of: (String?, UIImage?).self) { group in
            // Add project image task
            if let projectUrl = project.imageUrl {
                group.addTask {
                    let img = await fetchImage(from: projectUrl)
                    return ("PROJECT_COVER", img)
                }
            }
            
            // Add inspection image tasks
            for inspection in inspections {
                if let firstUrl = inspection.imageUrls?.first {
                    group.addTask {
                        let img = await fetchImage(from: firstUrl)
                        return (inspection.id.uuidString, img)
                    }
                }
            }
            
            // Collect results
            for await (key, image) in group {
                if let image = image {
                    if key == "PROJECT_COVER" {
                        projectImage = image
                    } else if let k = key {
                        inspectionImages[k] = image
                    }
                }
            }
        }

        do {
            return try await MainActor.run {
                try renderer.writePDF(to: fileURL) { context in
                    context.beginPage()
                    var y: CGFloat = margin

                    var pageNumber = 1
                    
                    func cleanAIText(_ text: String) -> String {
                        var t = text
                        let prefixes = ["Raw AI Response:", "SUMMARY:", "RISK:", "ACTIONS:", "OBSERVATIONS:", "MAINTENANCE:"]
                        for p in prefixes {
                            let range = t.range(of: p, options: .caseInsensitive)
                            if let r = range {
                                t.removeSubrange(r)
                            }
                        }
                        return t.trimmingCharacters(in: .whitespacesAndNewlines)
                    }
                    
                        func generateInspectionTimeline() -> String {
                            let sorted = inspections.sorted { $0.date < $1.date }
                            let df = DateFormatter()
                            df.dateFormat = "dd MMM yyyy"
                            
                            var lines: [String] = []
                            for item in sorted {
                                let typeStr = item.status == .resolved ? "Resolved" : "Pending Action"
                                lines.append("• \(df.string(from: item.date)) – \(item.location) (\(item.crackType.rawValue.capitalized)): \(typeStr)")
                            }
                            return lines.isEmpty ? "No inspection history found." : lines.joined(separator: "\n")
                        }

                    func drawFooter() {
                        if pageNumber > 1 {
                            let footerText = "Page \(pageNumber)"
                            let footerFont = UIFont.systemFont(ofSize: 8)
                            let footerWidth = (footerText as NSString).size(withAttributes: [.font: footerFont]).width
                            let footerRect = CGRect(x: (pageRect.width - footerWidth) / 2, y: pageRect.height - 25, width: footerWidth, height: 12)
                            footerText.draw(in: footerRect, withAttributes: [.font: footerFont, .foregroundColor: UIColor.lightGray])
                        }
                    }

                    func startNewPage() {
                        drawFooter()
                        context.beginPage()
                        pageNumber += 1
                        y = margin
                    }

                    // Helper to draw text
                    func draw(_ text: String, font: UIFont, spacing: CGFloat = 8, color: UIColor = .black, xOffset: CGFloat = 0) {
                        let h = height(for: text, font: font, width: contentWidth - xOffset)
                        if y + h > pageBottom {
                            startNewPage()
                        }
                        let rect = CGRect(x: margin + xOffset, y: y, width: contentWidth - xOffset, height: h)
                        text.draw(in: rect, withAttributes: [NSAttributedString.Key.font: font, NSAttributedString.Key.foregroundColor: color])
                        y += h + spacing
                    }

                    func drawLine(color: UIColor = .lightGray, width: CGFloat = 0.5, spacing: CGFloat = 10) {
                        y += spacing / 2
                        let path = UIBezierPath()
                        path.move(to: CGPoint(x: margin, y: y))
                        path.addLine(to: CGPoint(x: pageRect.width - margin, y: y))
                        color.setStroke()
                        path.lineWidth = width
                        path.stroke()
                        y += spacing / 2
                    }

                    // ================= DETAILED REPORT PATH =================
                    if isDetailed {
                        let brandColor = UIColor.systemBlue // Standard blue branding
                        
                        // COVER PAGE (Page 1)
                        draw("\(project.name.uppercased()) – DETAILED ENGINEERING REPORT", font: fonts.brand, spacing: 15, color: brandColor)
                        drawLine(color: brandColor, width: 2, spacing: 15)
                        
                        draw("1. PROJECT INFORMATION", font: fonts.sectionHeader, spacing: 8)
                        let detailedInfo = [
                            ("Project Name", project.name), ("Location", project.location),
                            ("Inspector", inspectorName), ("Date", dateFormatter.string(from: report.generatedDate))
                        ]
                        for (l, v) in detailedInfo {
                            let lh = max(height(for: l, font: fonts.bodyBold, width: 120), height(for: v, font: fonts.body, width: contentWidth - 130))
                            l.draw(in: CGRect(x: margin, y: y, width: 120, height: lh), withAttributes: [NSAttributedString.Key.font: fonts.bodyBold])
                            v.draw(in: CGRect(x: margin + 130, y: y, width: contentWidth - 130, height: lh), withAttributes: [NSAttributedString.Key.font: fonts.body])
                            y += lh + 2
                        }
                        y += 15
                        
                        // Key Metrics Block (Space Fill)
                        let metricsRect = CGRect(x: margin, y: y, width: contentWidth, height: 40)
                        UIColor.systemGray6.setFill()
                        UIRectFill(metricsRect)
                        
                        let mFontBold = fonts.tinyBold
                        let mFont = fonts.tiny
                        let mCol = contentWidth / 2
                        
                        let total = inspections.count
                        let criticals = inspections.filter { $0.severity == .critical }.count
                        
                        func drawM(_ title: String, _ val: String, _ x: CGFloat) {
                            title.draw(in: CGRect(x: x + 10, y: y + 8, width: mCol - 20, height: 12), withAttributes: [.font: mFont, .foregroundColor: UIColor.darkGray])
                            val.draw(in: CGRect(x: x + 10, y: y + 20, width: mCol - 20, height: 15), withAttributes: [.font: mFontBold, .foregroundColor: brandColor])
                        }
                        
                        drawM("TOTAL CRACKS", "\(total)", margin)
                        drawM("CRITICAL CRACKS", "\(criticals)", margin + mCol)
                        y += 55
                        
                        // Cover Image
                        let imgH: CGFloat = 380
                        let finalCoverRect = CGRect(x: margin, y: y, width: contentWidth, height: imgH)
                        if let pImage = projectImage {
                            pImage.draw(in: finalCoverRect)
                            y += imgH + 20
                        } else {
                            let sysConfig = UIImage.SymbolConfiguration(pointSize: 60, weight: .thin)
                            if let placeholder = UIImage(systemName: "building.2.fill", withConfiguration: sysConfig) {
                                let pSize = placeholder.size
                                let pRect = CGRect(x: (pageRect.width - pSize.width)/2, y: y + 20, width: pSize.width, height: pSize.height)
                                placeholder.withTintColor(.systemGray5).draw(in: pRect)
                                y += pSize.height + 40
                            }
                        }
                        
                        draw("EXECUTIVE SUMMARY", font: fonts.sectionHeader, spacing: 8)
                        let rawSummaryText = report.aiInsights?.projectSummary.executiveSummary ?? "AI Analysis currently unavailable for this report. Manual engineering review required."
                        draw(cleanAIText(rawSummaryText), font: fonts.body, spacing: 20)
                        
                        // Branding at bottom
                        let brandRect = CGRect(x: margin, y: pageRect.height - 80, width: contentWidth, height: 20)
                        project.name.uppercased().draw(in: brandRect, withAttributes: [
                            .font: fonts.bodyBold,
                            .foregroundColor: brandColor,
                            .paragraphStyle: {
                                let p = NSMutableParagraphStyle()
                                p.alignment = .center
                                return p
                            }()
                        ])

                        // 3. DETAILED INSPECTION FINDINGS
                        if y + 120 > pageBottom { startNewPage() }
                        draw("3. DETAILED INSPECTION FINDINGS", font: fonts.sectionHeader, spacing: 10)
                        
                        let groupedInspections = Dictionary(grouping: inspections, by: { $0.location.lowercased().trimmingCharacters(in: .whitespacesAndNewlines) })
                        let sortedGroups = groupedInspections.values.sorted { groupA, groupB in
                            (groupA.min(by: { $0.date < $1.date })?.date ?? Date.distantFuture) < (groupB.min(by: { $0.date < $1.date })?.date ?? Date.distantFuture)
                        }

                        for (index, group) in sortedGroups.enumerated() {
                            let orderedGroup = group.sorted { $0.date < $1.date }
                            guard let original = orderedGroup.first, let latest = orderedGroup.last else { continue }
                            let isRescan = orderedGroup.count > 1
                            let pad: CGFloat = 12
                            let leftW = contentWidth * 0.58 - pad
                            let imgW = contentWidth * 0.42 - pad
                            
                            let aiDetail = report.aiInsights?.detailedInspections.first(where: { $0.inspectionId == "\(index+1)" })
                            
                            let aiAnalysisText = cleanAIText(aiDetail?.deteriorationAnalysis ?? {
                                if isRescan {
                                    let wDiff = latest.width - original.width
                                    if wDiff > 0 {
                                        return "Comparative analysis suggests active structural shift detected. The width expansion of \(String(format: "%.1f", wDiff)) mm since baseline indicates potential load stress on material integrity."
                                    } else {
                                        return "Structural stability confirmed through multi-scan verification. The monitored area maintains its signature width of \(String(format: "%.1f", latest.width)) mm with zero detectable drift since original detection."
                                    }
                                } else {
                                    return "Current data serves as the baseline structural signature for this \(latest.crackType.rawValue.lowercased()) finding. Future rescans will calibrate against these baseline measurements to monitor for structural shift."
                                }
                            }())

                            let aiRecText = cleanAIText(aiDetail?.aiCorrectiveRecommendation ?? {
                                switch latest.severity {
                                case .critical: return "IMMEDIATE structural shoring and professional engineering evaluation required to mitigate safety risks and prevent cascading structural failure."
                                case .high: return "Urgent repair and epoxy reinforcement advised within 7 days. Implement continuous monitoring to detect any pre-failure widening patterns."
                                default: return "Routine monitoring protocol activated. Perform follow-up rescan in 6 months to differentiate between environmental weathering and active structural movement."
                                }
                            }())
                            
                            // Measure text height to set dynamic card bounds
                            var simCy: CGFloat = pad
                            func measure(_ t: String, f: UIFont) { simCy += height(for: t, font: f, width: leftW) + 3 }
                            
                            measure("#\(index+1) \(latest.location)", f: fonts.bodyBold)
                            measure("Location: \(latest.location)", f: fonts.tinyBold)
                            measure("Type: \(latest.crackType.rawValue)", f: fonts.tiny)
                            measure("Orientation: Vertical", f: fonts.tiny)
                            
                            if isRescan {
                                measure("Original Scan (\(dateFormatter.string(from: original.date))):", f: fonts.tiny)
                                measure("Width: \(String(format: "%.1f", original.width)) mm | Length: \(String(format: "%.1f", original.length)) mm", f: fonts.tiny)
                                measure("Latest Rescan (\(dateFormatter.string(from: latest.date))):", f: fonts.tiny)
                                measure("Width: \(String(format: "%.1f", latest.width)) mm | Length: \(String(format: "%.1f", latest.length)) mm", f: fonts.tiny)
                                measure("Observation: \((latest.width - original.width > 0 || latest.length - original.length > 0) ? "Expansion Detected: Crack size increased." : "Stability Observed: Crack size remained stable.")", f: fonts.tinyBold)
                            } else {
                                measure("Width: \(String(format: "%.1f", latest.width)) mm", f: fonts.tiny)
                                measure("Length: \(String(format: "%.1f", latest.length)) mm", f: fonts.tiny)
                            }
                            
                            measure("Severity: \(latest.severity.rawValue.uppercased())", f: fonts.captionBold)
                            measure("Urgency Level: \(latest.severity == .critical ? "Immediate" : (latest.severity == .high ? "7 Days" : "Routine"))", f: fonts.tinyBold)
                            
                            simCy += 6
                            measure("Analysis:", f: fonts.tinyBold)
                            measure(aiAnalysisText, f: fonts.tiny)
                            
                            simCy += 6
                            measure("Recommendation:", f: fonts.tinyBold)
                            measure(aiRecText, f: fonts.tiny)
                            
                            let cardH: CGFloat = max(simCy + pad, isRescan ? 240 : 185)
                            
                            if y + cardH > pageBottom { startNewPage() }
                            
                            let cardRect = CGRect(x: margin, y: y, width: contentWidth, height: cardH)
                            UIColor.systemGray5.setStroke()
                            let path = UIBezierPath(roundedRect: cardRect, cornerRadius: 8)
                            path.lineWidth = 0.5
                            path.stroke()
                            
                            var cy = y + pad
                            func dc(_ t: String, f: UIFont, c: UIColor = UIColor.black) {
                                let h = height(for: t, font: f, width: leftW)
                                t.draw(in: CGRect(x: margin + pad, y: cy, width: leftW, height: h), withAttributes: [NSAttributedString.Key.font: f, NSAttributedString.Key.foregroundColor: c])
                                cy += h + 3
                            }
                            
                             dc("#\(index+1) \(latest.location)", f: fonts.bodyBold, c: brandColor)
                             dc("Location: \(latest.location)", f: fonts.tinyBold)
                             dc("Type: \(latest.crackType.rawValue)", f: fonts.tiny)
                             dc("Orientation: Vertical", f: fonts.tiny)
                             
                             let critColor = latest.severity == .critical ? UIColor.systemRed : UIColor.black
                             
                             if isRescan {
                                 dc("Original Scan (\(dateFormatter.string(from: original.date))):", f: fonts.tiny, c: .darkGray)
                                 dc("Width: \(String(format: "%.1f", original.width)) mm | Length: \(String(format: "%.1f", original.length)) mm", f: fonts.tiny)
                                 
                                 dc("Latest Rescan (\(dateFormatter.string(from: latest.date))):", f: fonts.tiny, c: .darkGray)
                                 dc("Width: \(String(format: "%.1f", latest.width)) mm | Length: \(String(format: "%.1f", latest.length)) mm", f: fonts.tiny)
                                 
                                 let diffText = (latest.width - original.width > 0 || latest.length - original.length > 0) ? "Expansion Detected: Crack size increased." : "Stability Observed: Crack size remained stable."
                                 dc("Observation: \(diffText)", f: fonts.tinyBold, c: (latest.width - original.width > 0 || latest.length - original.length > 0) ? .systemRed : .systemGreen)
                             } else {
                                 dc("Width: \(String(format: "%.1f", latest.width)) mm", f: fonts.tiny)
                                 dc("Length: \(String(format: "%.1f", latest.length)) mm", f: fonts.tiny)
                             }
                             
                             dc("Severity: \(latest.severity.rawValue.uppercased())", f: fonts.captionBold, c: critColor)
                             let urgencyStr = latest.severity == .critical ? "Immediate" : (latest.severity == .high ? "7 Days" : "Routine")
                             dc("Urgency Level: \(urgencyStr)", f: fonts.tinyBold)
                             
                             cy += 6
                             dc("Analysis:", f: fonts.tinyBold, c: UIColor.darkGray)
                             dc(aiAnalysisText, f: fonts.tiny)
                             
                             cy += 6
                             dc("Recommendation:", f: fonts.tinyBold, c: UIColor.darkGray)
                             dc(aiRecText, f: fonts.tiny)
                            
                            // Images Area
                            if isRescan {
                                let imgH = (cardH - pad*2 - 4) / 2
                                let irTop = CGRect(x: margin + leftW + pad, y: y + pad, width: imgW, height: imgH)
                                let irBot = CGRect(x: margin + leftW + pad, y: y + pad + imgH + 4, width: imgW, height: imgH)
                                
                                if let img1 = inspectionImages[original.id.uuidString] {
                                    img1.draw(in: irTop)
                                } else {
                                    UIColor.systemGray6.setFill()
                                    UIRectFill(irTop)
                                }
                                "Initial Scan".draw(in: CGRect(x: irTop.minX, y: irTop.minY, width: irTop.width, height: 12), withAttributes: [.font: fonts.tinyBold, .foregroundColor: UIColor.white, .backgroundColor: UIColor.black.withAlphaComponent(0.6)])
                                
                                if let img2 = inspectionImages[latest.id.uuidString] {
                                    img2.draw(in: irBot)
                                } else {
                                    UIColor.systemGray6.setFill()
                                    UIRectFill(irBot)
                                }
                                "Rescan".draw(in: CGRect(x: irBot.minX, y: irBot.minY, width: irBot.width, height: 12), withAttributes: [.font: fonts.tinyBold, .foregroundColor: UIColor.white, .backgroundColor: UIColor.black.withAlphaComponent(0.6)])
                                
                            } else {
                                let ir = CGRect(x: margin + leftW + pad, y: y + pad, width: imgW, height: cardH - pad*2)
                                if let img = inspectionImages[latest.id.uuidString] {
                                    img.draw(in: ir)
                                } else {
                                    UIColor.systemGray6.setFill()
                                    UIRectFill(ir)
                                }
                            }
                            
                            y += cardH + 15
                        }
                        
                        // 4. PRIORITY REPAIR MATRIX
                        if y + 60 > pageBottom { startNewPage() }
                        draw("4. PRIORITY REPAIR MATRIX", font: fonts.sectionHeader, spacing: 5)
                        if let aiSummary = report.aiInsights?.projectSummary, !aiSummary.immediateActions.isEmpty {
                            let bulletedText = aiSummary.immediateActions.map { $0.hasPrefix("•") ? $0 : "• \($0)" }.joined(separator: "\n")
                            draw(cleanAIText(bulletedText), font: fonts.body, spacing: 12)
                        } else {
                            draw("• No AI-generated repair matrix available. Please enable processing for actionable engineering insights.", font: fonts.body, color: .gray)
                        }
                        y += 5
                        drawLine(spacing: 5)
                        
                        // 5. OBSERVATIONS
                        if y + 60 > pageBottom { startNewPage() }
                        draw("5. OBSERVATIONS", font: fonts.sectionHeader, spacing: 5)
                        if let aiSummary = report.aiInsights?.projectSummary, !aiSummary.systemicPatternDetected.isEmpty {
                            let textToProcess = aiSummary.systemicPatternDetected.replacingOccurrences(of: "\n\n", with: "\n")
                            let segments = textToProcess.contains("\n") ? textToProcess.components(separatedBy: "\n") : textToProcess.components(separatedBy: ". ")
                            
                            let bulletedObs = segments.map { line -> String in
                                var t = line.trimmingCharacters(in: .whitespacesAndNewlines)
                                if t.isEmpty { return "" }
                                if !t.hasSuffix(".") && t.count > 5 { t += "." }
                                t = t.replacingOccurrences(of: "•", with: "").trimmingCharacters(in: .whitespaces)
                                return "• \(t)"
                            }.filter { !$0.isEmpty }.joined(separator: "\n")
                            draw(cleanAIText(bulletedObs), font: fonts.body, spacing: 12)
                        } else {
                            draw("• No systemic patterns or technical observations available through AI analysis.", font: fonts.body, color: .gray)
                        }
                        
                        // 6. RISK & TREND ANALYSIS
                        if y + 80 > pageBottom { startNewPage() }
                        drawLine(spacing: 5)
                        draw("6. RISK & TREND ANALYSIS", font: fonts.sectionHeader, spacing: 3)
                        if let aiSummary = report.aiInsights?.projectSummary {
                            draw("Risk Classification: \(aiSummary.riskClassification)", font: fonts.bodyBold, spacing: 2, color: aiSummary.riskClassification.lowercased().contains("high") ? UIColor.systemRed : UIColor.orange)
                            draw(cleanAIText(aiSummary.deteriorationTrend), font: fonts.body, spacing: 8)
                        } else {
                            draw("Real-time risk assessment currently unavailable. Manual monitoring advised for structural integrity.", font: fonts.body, color: .gray)
                        }
                        
                        // 7. ROOT CAUSE & MAINTENANCE
                        if y + 80 > pageBottom { startNewPage() }
                        drawLine(spacing: 5)
                        draw("7. ROOT CAUSE & MAINTENANCE", font: fonts.sectionHeader, spacing: 5)
                        if let aiSummary = report.aiInsights?.projectSummary {
                            let bulletedMain = aiSummary.longTermPrevention.map { $0.hasPrefix("•") ? $0 : "• \($0)" }.joined(separator: "\n")
                            draw(cleanAIText(bulletedMain), font: fonts.body, spacing: 12)
                        } else {
                            draw("• Advanced root cause and long-term maintenance recommendations require high-precision AI analysis.", font: fonts.body, color: .gray)
                        }
                        
                        // 8. INSPECTION TIMELINE
                        if y + 100 > pageBottom { startNewPage() }
                        drawLine(spacing: 5)
                        draw("8. INSPECTION TIMELINE", font: fonts.sectionHeader, spacing: 3)
                        let tlFont = UIFont.monospacedSystemFont(ofSize: 10, weight: .regular)
                        draw(generateInspectionTimeline(), font: tlFont, spacing: 10)

                    } else {
                        // ================= SUMMARY REPORT PATH =================
                        draw("\(project.name.uppercased()) – INSPECTION SUMMARY REPORT", font: fonts.brand, spacing: 20, color: UIColor.black)
                        drawLine(color: UIColor.black, width: 2, spacing: 20)
                        
                        // 1. PROJECT INFORMATION
                        draw("1. PROJECT INFORMATION", font: fonts.sectionHeader, spacing: 12)
                        let infoFields = [
                            ("Project Name", project.name),
                            ("Project Location", project.location),
                            ("Inspection Date", dateFormatter.string(from: inspections.first?.date ?? Date())),
                            ("Inspector Name", inspectorName),
                            ("Report Generated Date", dateFormatter.string(from: report.generatedDate))
                        ]
                        
                        for (label, value) in infoFields {
                            let labelFont = fonts.bodyBold
                            let valueFont = fonts.body
                            let lineH = max(height(for: label, font: labelFont, width: 150), height(for: value, font: valueFont, width: contentWidth - 160))
                            
                            if y + lineH > pageBottom { startNewPage() }
                            
                            label.draw(in: CGRect(x: margin, y: y, width: 150, height: lineH), withAttributes: [NSAttributedString.Key.font: labelFont])
                            value.draw(in: CGRect(x: margin + 160, y: y, width: contentWidth - 160, height: lineH), withAttributes: [NSAttributedString.Key.font: valueFont])
                            y += lineH + 4
                        }
                        
                        y += 10
                        drawLine(spacing: 20)

                        // 2. INSPECTION OVERVIEW
                        draw("2. INSPECTION OVERVIEW", font: fonts.sectionHeader, spacing: 12)
                        
                        let totalCount = inspections.count
                        let criticalCount = inspections.filter { $0.severity == .critical }.count
                        let activeCount = inspections.filter { $0.status != .resolved }.count
                        
                        let overviewItems = [
                            ("Total Inspection Areas", "\(totalCount)"),
                            ("Critical Severity Points", "\(criticalCount)"),
                            ("Active Issues Observed", "\(activeCount)")
                        ]
                        
                        for (label, value) in overviewItems {
                            let labelFont = fonts.bodyBold
                            let valueFont = fonts.body
                            let lineH: CGFloat = 14
                            
                            if y + lineH > pageBottom { startNewPage() }
                            
                            label.draw(in: CGRect(x: margin, y: y, width: 150, height: lineH), withAttributes: [NSAttributedString.Key.font: labelFont])
                            value.draw(in: CGRect(x: margin + 160, y: y, width: contentWidth - 160, height: lineH), withAttributes: [NSAttributedString.Key.font: valueFont])
                            y += lineH + 2
                        }
                        
                        y += 10
                        drawLine(spacing: 15)

                        // 3. INSPECTED AREA SUMMARY (Card Based, MAX 4)
                        draw("3. TOP PRIORITY INSPECTED AREAS", font: fonts.sectionHeader, spacing: 15)
                        
                        let groupedInspections = Dictionary(grouping: inspections, by: { $0.location.lowercased().trimmingCharacters(in: .whitespacesAndNewlines) })
                        let sortedGroups = groupedInspections.values.sorted { groupA, groupB in
                            (groupA.min(by: { $0.date < $1.date })?.date ?? Date.distantFuture) < (groupB.min(by: { $0.date < $1.date })?.date ?? Date.distantFuture)
                        }
                        
                        let summaryItems = sortedGroups.prefix(4)
                        let gridPadding: CGFloat = 12
                        let colW = (contentWidth - gridPadding) / 2
                        let rowH: CGFloat = 180
                        
                        var currentX = margin
                        var startY = y
                        
                        for (index, group) in summaryItems.enumerated() {
                            let orderedGroup = group.sorted { $0.date < $1.date }
                            guard let original = orderedGroup.first, let latest = orderedGroup.last else { continue }
                            let isRescan = orderedGroup.count > 1
                            
                            if index > 0 && index % 2 == 0 {
                                currentX = margin
                                startY += rowH + gridPadding
                            }
                            
                            if startY + rowH > pageBottom { startNewPage(); startY = y; currentX = margin }
                            
                            let cardRect = CGRect(x: currentX, y: startY, width: colW, height: rowH)
                            UIColor.systemGray6.setFill()
                            UIRectFill(cardRect)
                            
                            // Image relative to card
                            let imgH = rowH * 0.55
                            let imgRect = CGRect(x: currentX + 5, y: startY + 5, width: colW - 10, height: imgH)
                            
                            if isRescan {
                                let topR = CGRect(x: imgRect.minX, y: imgRect.minY, width: imgRect.width, height: imgH/2 - 1)
                                let botR = CGRect(x: imgRect.minX, y: imgRect.minY + imgH/2 + 1, width: imgRect.width, height: imgH/2 - 1)
                                
                                if let img1 = inspectionImages[original.id.uuidString] { img1.draw(in: topR) }
                                else { UIColor.systemGray4.setFill(); UIRectFill(topR) }
                                
                                if let img2 = inspectionImages[latest.id.uuidString] { img2.draw(in: botR) }
                                else { UIColor.systemGray4.setFill(); UIRectFill(botR) }
                            } else {
                                if let img = inspectionImages[latest.id.uuidString] {
                                    img.draw(in: imgRect)
                                } else {
                                    UIColor.systemGray4.setFill()
                                    UIRectFill(imgRect)
                                }
                            }
                            
                            // Text relative to card
                            let textY = startY + imgH + 10
                            "\(original.location)".draw(in: CGRect(x: currentX + 5, y: textY, width: colW - 10, height: 12), withAttributes: [.font: fonts.bodyBold])
                            
                            let sevColor = latest.severity == .critical ? UIColor.systemRed : UIColor.label
                            "\(latest.severity.rawValue.capitalized) Severity".draw(in: CGRect(x: currentX + 5, y: textY + 14, width: colW - 10, height: 10), withAttributes: [.font: fonts.tinyBold, .foregroundColor: sevColor])
                            
                            if isRescan {
                                let wDiff = latest.width - original.width
                                let lDiff = latest.length - original.length
                                let diffText = (wDiff > 0 || lDiff > 0) ? "Rescan: Increased (+)" : "Rescan: Stable (=)"
                                let dCol = (wDiff > 0 || lDiff > 0) ? UIColor.systemRed : UIColor.systemGreen
                                "\(diffText)".draw(in: CGRect(x: currentX + 5, y: textY + 26, width: colW - 10, height: 10), withAttributes: [.font: fonts.captionBold, .foregroundColor: dCol])
                                
                                "Old L: \(String(format: "%.1f", original.length)) mm | W: \(String(format: "%.1f", original.width)) mm".draw(in: CGRect(x: currentX + 5, y: textY + 38, width: colW - 10, height: 10), withAttributes: [.font: UIFont.systemFont(ofSize: 7, weight: .regular), .foregroundColor: UIColor.secondaryLabel])
                                "New L: \(String(format: "%.1f", latest.length)) mm | W: \(String(format: "%.1f", latest.width)) mm".draw(in: CGRect(x: currentX + 5, y: textY + 48, width: colW - 10, height: 10), withAttributes: [.font: UIFont.systemFont(ofSize: 7, weight: .medium), .foregroundColor: UIColor.label])
                                
                            } else {
                                "L: \(String(format: "%.1f", latest.length)) mm | W: \(String(format: "%.1f", latest.width)) mm".draw(in: CGRect(x: currentX + 5, y: textY + 26, width: colW - 10, height: 10), withAttributes: [.font: fonts.tiny, .foregroundColor: UIColor.secondaryLabel])
                            }
                            
                            currentX += colW + gridPadding
                            y = max(y, startY + rowH + 10)
                        }
                        

                    }
                     
                     // Final footer for the last page
                     drawFooter()
                }
                return fileURL
            }
        } catch {
            return nil
        }
    }

    struct ReportFonts {
        let brand = UIFont.boldSystemFont(ofSize: 20)
        let title = UIFont.boldSystemFont(ofSize: 16)
        let sectionHeader = UIFont.boldSystemFont(ofSize: 14)
        let body = UIFont.systemFont(ofSize: 10)
        let bodyBold = UIFont.boldSystemFont(ofSize: 10)
        let caption = UIFont.systemFont(ofSize: 8)
        let captionBold = UIFont.boldSystemFont(ofSize: 8)
        let tiny = UIFont.systemFont(ofSize: 7)
        let tinyBold = UIFont.boldSystemFont(ofSize: 7)
    }
}
