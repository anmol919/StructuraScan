//
//  profileTableViewController.swift
//  StructuraScan
//
//  Created by Anmol Mehta on 17/12/25.
//

import UIKit
import Supabase

// MARK: - Section Model
private struct ProfileSection {
    let header: String?
    let rows: [ProfileRow]
}

private enum ProfileRow {
    case header
    case changePassword
    case deleteAccount
    case aboutApp
    case privacyPolicy
    case termsOfService
    case contactSupport
    case signOut
}

class ProfileTableViewController: UITableViewController {

    private var userProfile: (fullName: String, phone: String, email: String, profileImageUrl: String?)?
    private var isSkeletonLoading = false

    private var sections: [ProfileSection] {
        if AuthService.shared.isGuestUser {
            return [
                ProfileSection(header: nil, rows: [.header]),
                ProfileSection(header: "App", rows: [.aboutApp, .privacyPolicy, .termsOfService, .contactSupport]),
                ProfileSection(header: nil, rows: [.signOut]) // This will show "Sign In"
            ]
        }
        return [
            ProfileSection(header: nil, rows: [.header]),
            ProfileSection(header: "Account", rows: [.changePassword, .deleteAccount]),
            ProfileSection(header: "App", rows: [.aboutApp, .privacyPolicy, .termsOfService, .contactSupport]),
            ProfileSection(header: nil, rows: [.signOut])
        ]
    }

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        setupTableView()
        loadProfileData()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        loadProfileData()
    }
    
    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
    }

    // MARK: - Setup

    private func setupTableView() {
        // Use insetGrouped for native iOS look
        tableView = UITableView(frame: tableView.frame, style: .insetGrouped)
        tableView.backgroundColor = UIColor.systemGroupedBackground
        tableView.separatorInset = UIEdgeInsets(top: 0, left: 16, bottom: 0, right: 0)
        tableView.register(ProfileHeaderCell.self, forCellReuseIdentifier: "ProfileHeaderCell")
        tableView.register(UITableViewCell.self, forCellReuseIdentifier: "SettingsCell")
        tableView.register(UITableViewCell.self, forCellReuseIdentifier: "SignOutCell")
    }

    // MARK: - Load Data

    private func loadProfileData() {
        // 1. Try local cache first (instant)
        if let profileData = Datafunctions.shared.getCurrentUserProfile() {
            userProfile = (
                fullName: profileData.fullName,
                phone: profileData.phoneNumber,
                email: profileData.email,
                profileImageUrl: profileData.profileImageUrl
            )
            tableView.reloadData()
            return
        }

        // 2. Fallback: local cache is empty — fetch from Supabase
        guard !AuthService.shared.isGuestUser else { return }
        self.isSkeletonLoading = true
        self.tableView.reloadData()
        
        Task {
            do {
                let authUser = try await AuthService.shared.getCurrentUser()
                let user = try await DataService.shared.fetchUserProfile(userId: authUser.id)
                await MainActor.run {
                    Datafunctions.shared.setCurrentUser(user)
                    self.userProfile = (
                        fullName: "\(user.firstName) \(user.lastName)".trimmingCharacters(in: .whitespaces),
                        phone: user.phoneNumber,
                        email: user.email,
                        profileImageUrl: user.profileImageUrl
                    )
                    self.isSkeletonLoading = false
                    self.tableView.reloadData()
                }
            } catch {
                print("DEBUG: [ProfileTableViewController] Failed to fetch profile from Supabase: \(error)")
                await MainActor.run {
                    self.isSkeletonLoading = false
                    self.tableView.reloadData()
                }
            }
        }
    }

    // MARK: - Sections

    override func numberOfSections(in tableView: UITableView) -> Int {
        return sections.count
    }

    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return sections[section].rows.count
    }

    override func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
        return sections[section].header
    }

    // MARK: - Cells

    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let row = sections[indexPath.section].rows[indexPath.row]

        switch row {
        case .header:
            let cell = tableView.dequeueReusableCell(withIdentifier: "ProfileHeaderCell", for: indexPath) as! ProfileHeaderCell
            cell.selectionStyle = .none
            if AuthService.shared.isGuestUser {
                cell.configure(profile: nil, imageUrl: nil, isGuest: true)
            } else if let profile = userProfile {
                cell.configure(
                    profile: (fullName: profile.fullName, phone: profile.phone, email: profile.email),
                    imageUrl: profile.profileImageUrl
                )
            }
            
            if isSkeletonLoading { cell.showSkeleton() }
            else { cell.hideSkeleton() }
            
            return cell

        case .changePassword:
            return makeSettingsCell(
                identifier: "SettingsCell",
                at: indexPath,
                systemImage: "lock.rotation",
                title: "Change Password",
                tintColor: UIColor(red: 0.87, green: 0.30, blue: 0.08, alpha: 1.0)
            )

        case .deleteAccount:
            return makeSettingsCell(
                identifier: "SettingsCell",
                at: indexPath,
                systemImage: "trash",
                title: "Delete Account",
                tintColor: .systemRed
            )

        case .aboutApp:
            return makeSettingsCell(
                identifier: "SettingsCell",
                at: indexPath,
                systemImage: "info.circle.fill",
                title: "About StructuraScan",
                tintColor: UIColor.systemBlue
            )

        case .privacyPolicy:
            return makeSettingsCell(
                identifier: "SettingsCell",
                at: indexPath,
                systemImage: "hand.raised.fill",
                title: "Privacy Policy",
                tintColor: UIColor.systemIndigo
            )

        case .termsOfService:
            return makeSettingsCell(
                identifier: "SettingsCell",
                at: indexPath,
                systemImage: "doc.text.fill",
                title: "Terms of Service",
                tintColor: UIColor.systemTeal
            )

        case .contactSupport:
            return makeSettingsCell(
                identifier: "SettingsCell",
                at: indexPath,
                systemImage: "envelope.fill",
                title: "Contact Support",
                tintColor: UIColor.systemGreen
            )

        case .signOut:
            let cell = tableView.dequeueReusableCell(withIdentifier: "SignOutCell", for: indexPath)
            let isGuest = AuthService.shared.isGuestUser
            cell.textLabel?.text = isGuest ? "Sign In / Sign Up" : "Sign Out"
            cell.textLabel?.textColor = isGuest ? UIColor(red: 222/255, green: 77/255, blue: 20/255, alpha: 1) : .systemRed
            cell.textLabel?.font = UIFont.systemFont(ofSize: 17, weight: .medium)
            cell.textLabel?.textAlignment = .center
            cell.selectionStyle = .default
            
            if isSkeletonLoading { cell.showSkeleton() }
            else { cell.hideSkeleton() }
            
            return cell
        }
    }

    private func makeSettingsCell(identifier: String, at indexPath: IndexPath, systemImage: String, title: String, tintColor: UIColor) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: identifier, for: indexPath)
        cell.textLabel?.text = title
        cell.textLabel?.font = UIFont.systemFont(ofSize: 16)
        cell.textLabel?.textColor = .label
        cell.imageView?.image = UIImage(systemName: systemImage)
        cell.imageView?.tintColor = tintColor
        cell.accessoryView = nil
        cell.accessoryType = .disclosureIndicator
        cell.selectionStyle = .default
        
        if isSkeletonLoading { cell.showSkeleton() }
        else { cell.hideSkeleton() }
        
        return cell
    }

    // MARK: - Heights

    override func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat {
        let row = sections[indexPath.section].rows[indexPath.row]
        switch row {
        case .header: return 340
        default: return 52
        }
    }

    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        if let nav = segue.destination as? UINavigationController,
           let editVC = nav.topViewController as? EditProfileViewController {
            editVC.delegate = self
        }
    }

    func navigateToEditProfile() {
        let storyboard = UIStoryboard(name: "homescreen", bundle: nil)
        if let nav = storyboard.instantiateViewController(withIdentifier: "EditProfileNavController") as? UINavigationController,
           let editVC = nav.topViewController as? EditProfileViewController {
            editVC.delegate = self
            present(nav, animated: true)
        }
    }
}

// MARK: - Selection

extension ProfileTableViewController {

    override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        
        guard !isSkeletonLoading else { return }

        let row = sections[indexPath.section].rows[indexPath.row]

        switch row {
        case .changePassword:
            navigationController?.pushViewController(ChangePasswordViewController(), animated: true)

        case .deleteAccount:
            confirmDeleteAccount()

        case .aboutApp:
            if let url = URL(string: "https://structurascan.vercel.app/") {
                UIApplication.shared.open(url)
            }

        case .privacyPolicy:
            navigationController?.pushViewController(LegalContentViewController(type: .privacyPolicy), animated: true)

        case .termsOfService:
            navigationController?.pushViewController(LegalContentViewController(type: .termsOfService), animated: true)

        case .contactSupport:
            navigationController?.pushViewController(ContactSupportViewController(), animated: true)

        case .signOut:
            if AuthService.shared.isGuestUser {
                performSignOut()
            } else {
                confirmSignOut()
            }

        default:
            break
        }
    }

    private func confirmSignOut() {
        let alert = UIAlertController(title: "Sign Out", message: "Are you sure you want to sign out?", preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        alert.addAction(UIAlertAction(title: "Sign Out", style: .destructive) { [weak self] _ in
            self?.performSignOut()
        })
        present(alert, animated: true)
    }

    private func confirmDeleteAccount() {
        // Step 1: Warn user first
        let warningAlert = UIAlertController(
            title: "Delete Account",
            message: "This action is permanent and cannot be undone. All your projects, inspections, and reports will be deleted.",
            preferredStyle: .alert
        )
        warningAlert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        warningAlert.addAction(UIAlertAction(title: "Continue", style: .destructive) { [weak self] _ in
            self?.promptPasswordForDeletion()
        })
        present(warningAlert, animated: true)
    }
    
    private func promptPasswordForDeletion() {
        // Step 2: Require password confirmation
        let passwordAlert = UIAlertController(
            title: "Confirm Your Password",
            message: "Enter your password to permanently delete your account.",
            preferredStyle: .alert
        )
        passwordAlert.addTextField { textField in
            textField.placeholder = "Password"
            textField.isSecureTextEntry = true
        }
        passwordAlert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        passwordAlert.addAction(UIAlertAction(title: "Delete Forever", style: .destructive) { [weak self] _ in
            let password = passwordAlert.textFields?.first?.text ?? ""
            self?.performDeleteAccount(password: password)
        })
        present(passwordAlert, animated: true)
    }

    private func performDeleteAccount(password: String) {
        guard !password.isEmpty else {
            showAlert(message: "Password cannot be empty.")
            return
        }
        showLoader()
        Task {
            do {
                // Verify password first
                try await AuthService.shared.verifyPassword(password: password)
                
                // If verification succeeds, delete account
                try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
                    AuthService.shared.deleteUserAccount { error in
                        if let error = error {
                            continuation.resume(throwing: error)
                        } else {
                            continuation.resume()
                        }
                    }
                }
                await MainActor.run {
                    self.hideLoader()
                    _ = Datafunctions.shared.deleteAccount()
                    self.navigateToLogin()
                }
            } catch {
                await MainActor.run {
                    self.hideLoader()
                    let msg = error.localizedDescription.lowercased()
                    if msg.contains("invalid") || msg.contains("credentials") || msg.contains("password") {
                        self.showAlert(message: "Incorrect password. Please try again.")
                    } else {
                        self.showAlert(message: "Failed to delete account: \(error.localizedDescription)")
                    }
                }
            }
        }
    }

    private func performSignOut() {
        if AuthService.shared.isGuestUser {
            AuthService.shared.clearGuestMode()
            self.navigateToLogin()
            return
        }
        
        AuthService.shared.signOut { [weak self] error in
            DispatchQueue.main.async {
                if let error = error {
                    print("Sign out error: \(error)")
                }
                // Clear ALL cached data so the next user starts with a clean slate
                DataService.shared.clearAllCaches()
                _ = Datafunctions.shared.signOut()
                self?.navigateToLogin()
            }
        }
    }

    private func showAlert(message: String) {
        let alert = UIAlertController(title: "Profile", message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        present(alert, animated: true)
    }

    private func navigateToLogin() {
        if let sceneDelegate = view.window?.windowScene?.delegate as? SceneDelegate {
            sceneDelegate.switchToLogin()
        } else {
            // Fallback for older iOS or non-scene apps
            let storyboard = UIStoryboard(name: "Main", bundle: nil)
            let loginVC = storyboard.instantiateViewController(withIdentifier: "LoginViewController")
            if let window = view.window {
                window.rootViewController = loginVC
                UIView.transition(with: window, duration: 0.3, options: .transitionCrossDissolve, animations: nil, completion: nil)
            }
        }
    }
}

// MARK: - EditProfileDelegate

extension ProfileTableViewController: EditProfileDelegate {
    func profileDidUpdate() {
        loadProfileData()
        tableView.reloadData()
    }
}
