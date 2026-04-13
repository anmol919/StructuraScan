//
//  ProfileHeaderCellTableViewCell.swift
//  StructuraScan
//
//  Created by Anmol Mehta on 17/12/25.
//

import UIKit

class ProfileHeaderCell: UITableViewCell {

    // MARK: - UI Elements (programmatic, no IBOutlets)

    private let cardContainerView: UIView = {
        let view = UIView()
        view.backgroundColor = .secondarySystemGroupedBackground
        view.layer.cornerRadius = 24
        view.layer.shadowColor = UIColor.black.cgColor
        view.layer.shadowOffset = CGSize(width: 0, height: 2)
        view.layer.shadowRadius = 16
        view.layer.shadowOpacity = 0.05
        view.translatesAutoresizingMaskIntoConstraints = false
        return view
    }()

    private let profileImageView: UIImageView = {
        let iv = UIImageView()
        iv.contentMode = .scaleAspectFill
        iv.clipsToBounds = true
        iv.layer.cornerRadius = 60
        iv.image = UIImage(systemName: "person.crop.circle.fill")
        iv.tintColor = .systemGray3
        iv.layer.borderWidth = 3
        iv.layer.borderColor = UIColor.white.cgColor
        iv.translatesAutoresizingMaskIntoConstraints = false
        return iv
    }()

    private let nameLabel: UILabel = {
        let lbl = UILabel()
        lbl.font = UIFont.systemFont(ofSize: 24, weight: .bold)
        lbl.textAlignment = .center
        lbl.textColor = .label
        lbl.translatesAutoresizingMaskIntoConstraints = false
        return lbl
    }()

    private let infoStack: UIStackView = {
        let stack = UIStackView()
        stack.axis = .vertical
        stack.spacing = 6
        stack.alignment = .center
        stack.translatesAutoresizingMaskIntoConstraints = false
        return stack
    }()

    private func makeInfoRow(image: String, label: UILabel) -> UIStackView {
        let iv = UIImageView(image: UIImage(systemName: image))
        iv.contentMode = .scaleAspectFit
        iv.tintColor = UIColor(red: 222/255, green: 77/255, blue: 20/255, alpha: 1)
        iv.widthAnchor.constraint(equalToConstant: 14).isActive = true
        iv.heightAnchor.constraint(equalToConstant: 14).isActive = true
        
        let row = UIStackView(arrangedSubviews: [iv, label])
        row.axis = .horizontal
        row.spacing = 6
        row.alignment = .center
        return row
    }

    private let phoneLabel: UILabel = {
        let lbl = UILabel()
        lbl.font = UIFont.systemFont(ofSize: 14, weight: .medium)
        lbl.textColor = .secondaryLabel
        return lbl
    }()

    private let emailLabel: UILabel = {
        let lbl = UILabel()
        lbl.font = UIFont.systemFont(ofSize: 14, weight: .medium)
        lbl.textColor = .secondaryLabel
        return lbl
    }()

    private let editProfileButton: UIButton = {
        let btn = UIButton(type: .system)
        var config = UIButton.Configuration.filled()
        config.title = "Edit Profile"
        config.image = UIImage(systemName: "pencil")
        config.imagePadding = 8
        config.baseBackgroundColor = UIColor(red: 222/255, green: 77/255, blue: 20/255, alpha: 1)
        config.baseForegroundColor = .white
        config.cornerStyle = .capsule
        
        config.titleTextAttributesTransformer = UIConfigurationTextAttributesTransformer { attrs in
            var a = attrs
            a.font = UIFont.systemFont(ofSize: 15, weight: .bold)
            return a
        }
        btn.configuration = config
        btn.translatesAutoresizingMaskIntoConstraints = false
        return btn
    }()

    // MARK: - Init

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        setupUI()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupUI()
    }

    // MARK: - Setup

    private func setupUI() {
        selectionStyle = .none
        backgroundColor = .clear

        contentView.addSubview(cardContainerView)
        
        let phoneRow = makeInfoRow(image: "phone.fill", label: phoneLabel)
        let emailRow = makeInfoRow(image: "envelope.fill", label: emailLabel)
        
        [phoneRow, emailRow].forEach { infoStack.addArrangedSubview($0) }
        
        [profileImageView, nameLabel, infoStack, editProfileButton].forEach {
            cardContainerView.addSubview($0)
        }

        editProfileButton.addTarget(self, action: #selector(editProfileTapped), for: .touchUpInside)

        NSLayoutConstraint.activate([
            cardContainerView.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 0),
            cardContainerView.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 0),
            cardContainerView.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: 0),
            cardContainerView.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: 0),

            profileImageView.topAnchor.constraint(equalTo: cardContainerView.topAnchor, constant: 24),
            profileImageView.centerXAnchor.constraint(equalTo: cardContainerView.centerXAnchor),
            profileImageView.widthAnchor.constraint(equalToConstant: 120),
            profileImageView.heightAnchor.constraint(equalToConstant: 120),

            nameLabel.topAnchor.constraint(equalTo: profileImageView.bottomAnchor, constant: 12),
            nameLabel.leadingAnchor.constraint(equalTo: cardContainerView.leadingAnchor, constant: 16),
            nameLabel.trailingAnchor.constraint(equalTo: cardContainerView.trailingAnchor, constant: -16),

            infoStack.topAnchor.constraint(equalTo: nameLabel.bottomAnchor, constant: 8),
            infoStack.leadingAnchor.constraint(equalTo: cardContainerView.leadingAnchor, constant: 16),
            infoStack.trailingAnchor.constraint(equalTo: cardContainerView.trailingAnchor, constant: -16),

            editProfileButton.topAnchor.constraint(equalTo: infoStack.bottomAnchor, constant: 20),
            editProfileButton.centerXAnchor.constraint(equalTo: cardContainerView.centerXAnchor),
            editProfileButton.widthAnchor.constraint(equalToConstant: 140),
            editProfileButton.heightAnchor.constraint(equalToConstant: 40),
            editProfileButton.bottomAnchor.constraint(equalTo: cardContainerView.bottomAnchor, constant: -24)
        ])
    }

    // MARK: - Configure

    func configure(profile: (fullName: String, phone: String, email: String)?, imageUrl: String?, isGuest: Bool = false) {
        if isGuest {
            nameLabel.text = "Guest User"
            phoneLabel.text = "Sign in to sync your data"
            emailLabel.text = "guest@structurascan.com"
            editProfileButton.isHidden = true
            profileImageView.image = UIImage(systemName: "person.crop.circle.badge.questionmark.fill")
            profileImageView.tintColor = .systemGray3
        } else {
            nameLabel.text = profile?.fullName
            phoneLabel.text = profile?.phone
            emailLabel.text = profile?.email
            editProfileButton.isHidden = false
            
            if let url = imageUrl {
                profileImageView.loadImage(from: url, placeholder: UIImage(systemName: "person.crop.circle.fill"))
            } else {
                profileImageView.image = UIImage(systemName: "person.crop.circle.fill")
                profileImageView.tintColor = .systemGray3
            }
        }

        profileImageView.layer.cornerRadius = 60
        profileImageView.clipsToBounds = true
        profileImageView.contentMode = .scaleAspectFill
    }

    // MARK: - Actions

    @objc private func editProfileTapped() {
        // Find the nearest UIViewController and trigger the edit profile flow
        var responder: UIResponder? = self
        while let next = responder?.next {
            if let vc = next as? ProfileTableViewController {
                vc.navigateToEditProfile()
                return
            }
            responder = next
        }
    }
}
