import UIKit

class SelectProjectTableViewCell: UITableViewCell {

    @IBOutlet weak var projectButton: UIButton!
    @IBOutlet weak var container: UIView!

    private var projects: [Project] = []
    private var selectedProject: Project?

    var onSelect: ((Project) -> Void)?
    var onCreateNewProject: (() -> Void)?

    override func awakeFromNib() {
        super.awakeFromNib()

        projectButton.layer.cornerRadius = 10
        projectButton.layer.masksToBounds = true

        container.layer.cornerRadius = 10
        container.layer.backgroundColor = UIColor.systemBackground.cgColor
        container.layer.shadowColor = UIColor.black.cgColor
        container.layer.shadowOffset = CGSize(width: 0, height: 2)
        container.layer.shadowOpacity = 0.08
        container.layer.shadowRadius = 4
        container.layer.masksToBounds = false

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
        var actions = projects.map { project in
            UIAction(title: project.name) { [weak self] _ in
                guard let self = self else { return }

                self.selectedProject = project
                self.projectButton.setTitle(project.name, for: .normal)
                self.applySelectedStyle(true)

                // Notify VC
                self.onSelect?(project)
            }
        }
        
        // Add "Create New Project" option at the top
        let createNewAction = UIAction(title: "Create New Project", image: UIImage(systemName: "plus.circle")) { [weak self] _ in
            self?.onCreateNewProject?()
        }
        actions.insert(createNewAction, at: 0)

        return UIMenu(title: "", options: .displayInline, children: actions)
    }

    // MARK: - UI State
    private func applySelectedStyle(_ selected: Bool) {
//        projectButton.backgroundColor = selected ? .systemOrange : .systemGray6
        projectButton.setTitleColor(selected ? .black : .black, for: .normal)
    }
}
