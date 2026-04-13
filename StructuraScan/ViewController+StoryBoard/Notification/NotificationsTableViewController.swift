//
//  NotificationsTableViewController.swift
//  StructuraScan
//

import UIKit

class NotificationsTableViewController: UITableViewController {

   
    private var allNotifications: [NotificationItem] = []
    private var filteredNotifications: [NotificationItem] = []

  
    private  var filterSegment: UISegmentedControl = {
        let seg = UISegmentedControl(items: ["All", "Unread"])
        seg.selectedSegmentIndex = 0
        seg.addTarget(self, action: #selector(segmentChanged), for: .valueChanged)
        seg.backgroundColor = .secondarySystemBackground
        seg.selectedSegmentTintColor = .white
        seg.setTitleTextAttributes([.foregroundColor: UIColor.label], for: .selected)
        seg.setTitleTextAttributes([.foregroundColor: UIColor.secondaryLabel], for: .normal)
        seg.layer.cornerRadius = 10
        seg.layer.masksToBounds = true
        return seg
    }()


    private var emptyLabel: UILabel = {
        let label = UILabel()
        label.text = "No notifications"
        label.textAlignment = .center
        label.font = .systemFont(ofSize: 16, weight: .medium)
        label.textColor = .secondaryLabel
        label.isHidden = true
        return label
    }()

    // MARK: - Life Cycle
    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        loadNotifications()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        emptyLabel.frame = CGRect(x: 20, y: view.frame.height / 3,
                                  width: view.frame.width - 40, height: 40)
    }


    private func setupUI() {
        title = "Notifications"

        // Add segment to header
        let headerView = UIView(frame: CGRect(x: 0, y: 0,
                                              width: view.frame.width,
                                              height: 80))

        filterSegment.frame = CGRect(x: 16, y: 20,
                                     width: view.frame.width - 32, height: 36)

        headerView.addSubview(filterSegment)
        tableView.tableHeaderView = headerView

        tableView.separatorStyle = .none
        tableView.backgroundColor = UIColor.systemGroupedBackground

        tableView.addSubview(emptyLabel)
    }

    // MARK: - Load Notifications (JSON-driven)
    private func loadNotifications() {
        allNotifications = Datafunctions.shared.loadNotificationsJSON()
        applyFilter()
    }



    @objc private func segmentChanged() {
        applyFilter()
    }

    private func applyFilter() {
        if filterSegment.selectedSegmentIndex == 1 {
            filteredNotifications = allNotifications.filter { !$0.isRead }
        } else {
            filteredNotifications = allNotifications
        }

        updateEmptyState()
        tableView.reloadData()
    }

    private func updateEmptyState() {
        emptyLabel.isHidden = !filteredNotifications.isEmpty
    }


    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return filteredNotifications.count
    }

    override func tableView(_ tableView: UITableView,
                            cellForRowAt indexPath: IndexPath)
    -> UITableViewCell {

        let cell = tableView.dequeueReusableCell(withIdentifier: "NotificationCell",
                                                 for: indexPath) as! NotificationCell

        let item = filteredNotifications[indexPath.row]
        cell.configure(with: item)
        cell.selectionStyle = .none

        
        return cell
    }


    override func tableView(_ tableView: UITableView,
                            trailingSwipeActionsConfigurationForRowAt indexPath: IndexPath)
    -> UISwipeActionsConfiguration? {

        let delete = UIContextualAction(style: .destructive, title: "Delete") { _, _, done in

            let idToDelete = self.filteredNotifications[indexPath.row].id
            self.allNotifications.removeAll { $0.id == idToDelete }

            self.applyFilter()
            done(true)
        }

        return UISwipeActionsConfiguration(actions: [delete])
    }

   override func tableView(_ tableView: UITableView, leadingSwipeActionsConfigurationForRowAt indexPath: IndexPath)
    -> UISwipeActionsConfiguration? {

        let item = filteredNotifications[indexPath.row]

        let toggle = UIContextualAction(style: .normal,
                                        title: item.isRead ? "Unread" : "Read") { _, _, done in

            if let idx = self.allNotifications.firstIndex(where: { $0.id == item.id }) {
                self.allNotifications[idx].isRead.toggle()
            }

            self.applyFilter()
            done(true)
        }

        toggle.backgroundColor = item.isRead ? .systemBlue : .systemGreen

        return UISwipeActionsConfiguration(actions: [toggle])
    }

    

    
}
