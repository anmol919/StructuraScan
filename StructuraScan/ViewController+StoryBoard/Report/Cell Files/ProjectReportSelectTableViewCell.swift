//
//  ProjectReportSelectTableViewCell.swift
//  StructuraScan
//
//  Created by Sagar Midha on 18/12/25.
//

import UIKit

class ProjectReportSelectTableViewCell: UITableViewCell {

    @IBOutlet weak var projectButton: UIButton!
    @IBOutlet weak var container: UIView!

    private var projects: [Project] = []
    private var selectedProject: Project?

    var onSelect: ((Project) -> Void)?

    override func awakeFromNib() {
        super.awakeFromNib()

        projectButton.layer.cornerRadius = 10
        projectButton.layer.masksToBounds = true

        container.layer.cornerRadius = 10
        container.layer.borderWidth = 0.4

        projectButton.showsMenuAsPrimaryAction = true
    }

    // MARK: - Configure
    func configure(with projects: [Project], selected: Project?) {
        self.projects = projects
        self.selectedProject = selected

        if let selected = selected {
            projectButton.setTitle(selected.name, for: .normal)
        } else {
            projectButton.setTitle("Choose Project", for: .normal)
            applySelectedStyle(true)
        }

        projectButton.menu = makeMenu()
    }

    // MARK: - Menu
    private func makeMenu() -> UIMenu {
        let actions = projects.map { project in
            UIAction(title: project.name) { [weak self] _ in
                guard let self = self else { return }

                self.selectedProject = project
                self.projectButton.setTitle(project.name, for: .normal)
                self.applySelectedStyle(true)

                // Notify VC
                self.onSelect?(project)
            }
        }

        return UIMenu(title: "", options: .displayInline, children: actions)
    }

    // MARK: - UI State
    private func applySelectedStyle(_ selected: Bool) {
//        projectButton.backgroundColor = selected ? .systemOrange : .systemGray6
        projectButton.setTitleColor(selected ? .black : .black, for: .normal)
    }
}
