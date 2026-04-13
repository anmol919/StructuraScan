//
//  UpdateStatusTableViewController.swift
//  StructuraScan
//
//  Created by Vasu_SKH on 15/12/25.
//

import UIKit
import Supabase

class UpdateStatusTableViewController: UITableViewController {
    
    var inspectionID: UUID?
    var currentStatus: InspectionStatus = .pendingReview
    private var selectedStatus: InspectionStatus?
    private var notesText: String = ""

    override func viewDidLoad() {
        super.viewDidLoad()
        
        selectedStatus = currentStatus
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
    }
    
    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
    }
    
    func saveStatus() {
        guard let inspectionID = inspectionID,
              let newStatus = selectedStatus else { return }

        Task {
            do {
                try await DataService.shared.updateInspectionStatus(
                    inspectionID: inspectionID,
                    newStatus: newStatus,
                    notes: notesText.isEmpty ? nil : notesText
                )
                // Project status is now automatically synced securely inside updateInspectionStatus natively in DataService.
                
                await MainActor.run {
                    NotificationCenter.default.post(name: NSNotification.Name("InspectionStatusDidUpdate"), object: nil)
                    NotificationCenter.default.post(name: NSNotification.Name("DataDidChange"), object: nil)
                    
                    let alert = UIAlertController(title: "Success", message: "Crack status updated successfully!", preferredStyle: .alert)
                    alert.addAction(UIAlertAction(title: "OK", style: .default) { _ in
                        self.dismiss(animated: true)
                    })
                    self.present(alert, animated: true)
                }
            } catch {
                print("Failed to update status: \(error)")
                await MainActor.run {
                }
            }
        }
    }
    



    // MARK: - Table view data source

    override func numberOfSections(in tableView: UITableView) -> Int {
        // #warning Incomplete implementation, return the number of sections
        return 3
    }

    override func tableView(_ tableView: UITableView,numberOfRowsInSection section: Int) -> Int {
            switch section {
            case 0: return 1
            case 1: return InspectionStatus.allCases.count
            case 2: return 1
            case 3: return 1
            default: return 0
            }
        }
    
    override func tableView(_ tableView: UITableView,titleForHeaderInSection section: Int) -> String? {

            switch section {
            case 0: return "Current Status"
            case 1: return "Select New Status"
            case 2: return "Notes (Optional)"
            default: return nil
            }
        }


    
    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        switch indexPath.section {

                // CURRENT STATUS
                case 0:
                  let cell = tableView.dequeueReusableCell(withIdentifier: "CurrentStatusCell") as! CurrentStatusCell

            cell.configure(with: currentStatus )
                    return cell

                // STATUS OPTIONS
                case 1:
                 let status = InspectionStatus.allCases[indexPath.row]

                 let cell = tableView.dequeueReusableCell(withIdentifier: "StatusOptionCell",for: indexPath
                ) as! StatusOptionCell

            cell.configure(
                status: status,
                isSelected: (status == selectedStatus)
            )

            return cell

               case 2:
               let cell = tableView.dequeueReusableCell(withIdentifier: "NotesCell", for: indexPath) as! NotesCell
            cell.delegate = self
            return cell


                default:
                    return UITableViewCell()
                }
            }
    

    override func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat {
        if indexPath.section == 1  { return 90 }
        if indexPath.section == 2  { return 200 }
        return 60
    }
    
    override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        selectedStatus = InspectionStatus.allCases[indexPath.row]
        tableView.reloadData()
    }

    private func setupSyncProgressBar() {}
}

extension UpdateStatusTableViewController: NotesCellDelegate {

    func notesCell(_ cell: NotesCell, didChangeText text: String) {
        notesText = text
    }

    func notesCellDidTapUpdate(_ cell: NotesCell) {
        saveStatus()
    }
}



extension InspectionStatus {

    var subtitle: String {
        switch self {
        case .pendingReview: return "Awaiting inspection or assessment"
        case .inProgress: return "Currently being addressed or monitored"
        case .resolved: return "Issue has been fixed or addressed"
        case .monitoring: return "Under observation for changes"
        }
    }

    var iconName: String {
        switch self {
        case .pendingReview: return "clock"
        case .inProgress: return "exclamationmark.triangle"
        case .monitoring: return "exclamationmark.triangle"
        case .resolved: return "checkmark.circle"
        }
    }

    var iconColor: UIColor {
        switch self {
        case .pendingReview: return .systemYellow
        case .inProgress: return .systemBlue
        case .resolved: return .systemGreen
        case .monitoring: return .systemOrange
        }
    }

    var badgeText: String {
        switch self {
        case .pendingReview: return "Pending"
        case .inProgress: return "Active"
        case .resolved: return "Done"
        case .monitoring: return "Watch"
        }
    }

    var badgeBackgroundColor: UIColor {
        iconColor.withAlphaComponent(0.15)
    }

    var badgeTextColor: UIColor {
        iconColor
    }
}
