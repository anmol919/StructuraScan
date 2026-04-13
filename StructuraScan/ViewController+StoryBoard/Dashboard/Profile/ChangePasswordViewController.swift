//
//  ChangePasswordViewController.swift
//  StructuraScan
//
//  Created on 10/03/26.
//

import UIKit
import Auth
import Supabase

class ChangePasswordViewController: UIViewController {

    // MARK: - UI Elements

    private let oldPasswordTextField: UITextField = {
        let tf = UITextField()
        tf.placeholder = "Old Password"
        tf.isSecureTextEntry = true
        tf.layer.cornerRadius = 12
        tf.layer.borderWidth = 1
        tf.layer.borderColor = UIColor.systemGray4.cgColor
        tf.backgroundColor = .secondarySystemBackground
        tf.font = UIFont.systemFont(ofSize: 16)
        tf.autocapitalizationType = .none
        tf.translatesAutoresizingMaskIntoConstraints = false
        let paddingView = UIView(frame: CGRect(x: 0, y: 0, width: 16, height: 44))
        tf.leftView = paddingView
        tf.leftViewMode = .always
        return tf
    }()

    private let newPasswordTextField: UITextField = {
        let tf = UITextField()
        tf.placeholder = "New Password"
        tf.isSecureTextEntry = true
        tf.layer.cornerRadius = 12
        tf.layer.borderWidth = 1
        tf.layer.borderColor = UIColor.systemGray4.cgColor
        tf.backgroundColor = .secondarySystemBackground
        tf.font = UIFont.systemFont(ofSize: 16)
        tf.autocapitalizationType = .none
        tf.translatesAutoresizingMaskIntoConstraints = false
        // Add left padding
        let paddingView = UIView(frame: CGRect(x: 0, y: 0, width: 16, height: 44))
        tf.leftView = paddingView
        tf.leftViewMode = .always
        return tf
    }()

    private let confirmPasswordTextField: UITextField = {
        let tf = UITextField()
        tf.placeholder = "Confirm New Password"
        tf.isSecureTextEntry = true
        tf.layer.cornerRadius = 12
        tf.layer.borderWidth = 1
        tf.layer.borderColor = UIColor.systemGray4.cgColor
        tf.backgroundColor = .secondarySystemBackground
        tf.font = UIFont.systemFont(ofSize: 16)
        tf.autocapitalizationType = .none
        tf.translatesAutoresizingMaskIntoConstraints = false
        let paddingView = UIView(frame: CGRect(x: 0, y: 0, width: 16, height: 44))
        tf.leftView = paddingView
        tf.leftViewMode = .always
        return tf
    }()

    private let updateButton: UIButton = {
        let btn = UIButton(type: .system)
        btn.setTitle("Update Password", for: .normal)
        btn.setTitleColor(.white, for: .normal)
        btn.titleLabel?.font = UIFont.boldSystemFont(ofSize: 17)
        btn.backgroundColor = UIColor(red: 0.87, green: 0.30, blue: 0.08, alpha: 1.0)
        btn.layer.cornerRadius = 14
        btn.clipsToBounds = true
        btn.translatesAutoresizingMaskIntoConstraints = false
        return btn
    }()

    // Removed round activity indicator as per skeleton loading refactor


    private let lockIconView: UIImageView = {
        let iv = UIImageView()
        iv.image = UIImage(systemName: "lock.shield.fill")
        iv.tintColor = UIColor(red: 0.87, green: 0.30, blue: 0.08, alpha: 1.0)
        iv.contentMode = .scaleAspectFit
        iv.translatesAutoresizingMaskIntoConstraints = false
        return iv
    }()

    private let headerLabel: UILabel = {
        let lbl = UILabel()
        lbl.text = "Create a new password"
        lbl.font = UIFont.boldSystemFont(ofSize: 22)
        lbl.textAlignment = .center
        lbl.translatesAutoresizingMaskIntoConstraints = false
        return lbl
    }()

    private let subtitleLabel: UILabel = {
        let lbl = UILabel()
        lbl.text = "Your new password must be at least 6 characters long."
        lbl.font = UIFont.systemFont(ofSize: 14)
        lbl.textColor = .secondaryLabel
        lbl.textAlignment = .center
        lbl.numberOfLines = 0
        lbl.translatesAutoresizingMaskIntoConstraints = false
        return lbl
    }()

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        addPasswordToggle(to: oldPasswordTextField, tag: 0)
        addPasswordToggle(to: newPasswordTextField, tag: 1)
        addPasswordToggle(to: confirmPasswordTextField, tag: 2)
    }

    private lazy var contentWrapperView: UIView = {
        let view = UIView()
        view.translatesAutoresizingMaskIntoConstraints = false
        return view
    }()

    // MARK: - Setup

    private func setupUI() {
        title = "Change Password"
        view.backgroundColor = .systemBackground

        // Wrap elements into contentWrapperView
        view.addSubview(contentWrapperView)
        NSLayoutConstraint.activate([
            contentWrapperView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            contentWrapperView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            contentWrapperView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            contentWrapperView.trailingAnchor.constraint(equalTo: view.trailingAnchor)
        ])

        contentWrapperView.addSubview(lockIconView)
        contentWrapperView.addSubview(headerLabel)
        contentWrapperView.addSubview(subtitleLabel)
        contentWrapperView.addSubview(oldPasswordTextField)
        contentWrapperView.addSubview(newPasswordTextField)
        contentWrapperView.addSubview(confirmPasswordTextField)
        contentWrapperView.addSubview(updateButton)

        NSLayoutConstraint.activate([
            // Lock icon
            lockIconView.topAnchor.constraint(equalTo: contentWrapperView.topAnchor, constant: 60),
            lockIconView.centerXAnchor.constraint(equalTo: contentWrapperView.centerXAnchor),
            lockIconView.widthAnchor.constraint(equalToConstant: 70),
            lockIconView.heightAnchor.constraint(equalToConstant: 70),

            // Header
            headerLabel.topAnchor.constraint(equalTo: lockIconView.bottomAnchor, constant: 24),
            headerLabel.leadingAnchor.constraint(equalTo: contentWrapperView.leadingAnchor, constant: 20),
            headerLabel.trailingAnchor.constraint(equalTo: contentWrapperView.trailingAnchor, constant: -20),

            // Subtitle
            subtitleLabel.topAnchor.constraint(equalTo: headerLabel.bottomAnchor, constant: 12),
            subtitleLabel.leadingAnchor.constraint(equalTo: contentWrapperView.leadingAnchor, constant: 40),
            subtitleLabel.trailingAnchor.constraint(equalTo: contentWrapperView.trailingAnchor, constant: -40),

            // Old password
            oldPasswordTextField.topAnchor.constraint(equalTo: subtitleLabel.bottomAnchor, constant: 40),
            oldPasswordTextField.leadingAnchor.constraint(equalTo: contentWrapperView.leadingAnchor, constant: 20),
            oldPasswordTextField.trailingAnchor.constraint(equalTo: contentWrapperView.trailingAnchor, constant: -20),
            oldPasswordTextField.heightAnchor.constraint(equalToConstant: 50),

            // New password
            newPasswordTextField.topAnchor.constraint(equalTo: oldPasswordTextField.bottomAnchor, constant: 20),
            newPasswordTextField.leadingAnchor.constraint(equalTo: contentWrapperView.leadingAnchor, constant: 20),
            newPasswordTextField.trailingAnchor.constraint(equalTo: contentWrapperView.trailingAnchor, constant: -20),
            newPasswordTextField.heightAnchor.constraint(equalToConstant: 50),

            // Confirm password
            confirmPasswordTextField.topAnchor.constraint(equalTo: newPasswordTextField.bottomAnchor, constant: 20),
            confirmPasswordTextField.leadingAnchor.constraint(equalTo: contentWrapperView.leadingAnchor, constant: 20),
            confirmPasswordTextField.trailingAnchor.constraint(equalTo: contentWrapperView.trailingAnchor, constant: -20),
            confirmPasswordTextField.heightAnchor.constraint(equalToConstant: 50),

            // Update button
            updateButton.topAnchor.constraint(equalTo: confirmPasswordTextField.bottomAnchor, constant: 40),
            updateButton.leadingAnchor.constraint(equalTo: contentWrapperView.leadingAnchor, constant: 20),
            updateButton.trailingAnchor.constraint(equalTo: contentWrapperView.trailingAnchor, constant: -20),
            updateButton.heightAnchor.constraint(equalToConstant: 50),
            updateButton.bottomAnchor.constraint(equalTo: contentWrapperView.bottomAnchor, constant: -40)
        ])

        updateButton.addTarget(self, action: #selector(updateButtonTapped), for: .touchUpInside)

        // Dismiss keyboard on tap
        let tap = UITapGestureRecognizer(target: self, action: #selector(dismissKeyboard))
        tap.cancelsTouchesInView = false
        view.addGestureRecognizer(tap)
    }
    
    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        if contentWrapperView.superview == self.view {
            embedInScrollView(targetView: contentWrapperView)
        }
    }

    // MARK: - Show/Hide Password Toggle

    private func addPasswordToggle(to textField: UITextField, tag: Int) {
        let button = UIButton(type: .custom)
        button.tag = tag
        let config = UIImage.SymbolConfiguration(pointSize: 17, weight: .regular)
        button.setImage(UIImage(systemName: "eye.slash.fill", withConfiguration: config), for: .normal)
        button.setImage(UIImage(systemName: "eye.fill", withConfiguration: config), for: .selected)
        button.tintColor = .systemGray2
        button.frame = CGRect(x: 0, y: 0, width: 44, height: 44)
        button.addTarget(self, action: #selector(togglePasswordVisibility(_:)), for: .touchUpInside)

        let containerView = UIView(frame: CGRect(x: 0, y: 0, width: 52, height: 50))
        button.center = CGPoint(x: 22, y: 25)
        containerView.addSubview(button)

        textField.rightView = containerView
        textField.rightViewMode = .always
    }

    @objc private func togglePasswordVisibility(_ sender: UIButton) {
        let textField: UITextField
        switch sender.tag {
        case 0: textField = oldPasswordTextField
        case 1: textField = newPasswordTextField
        default: textField = confirmPasswordTextField
        }
        textField.isSecureTextEntry.toggle()
        sender.isSelected = !textField.isSecureTextEntry
    }

    @objc private func dismissKeyboard() {
        view.endEditing(true)
    }

    // MARK: - Actions

    @objc private func updateButtonTapped() {
        guard let oldPassword = oldPasswordTextField.text, !oldPassword.isEmpty,
              let newPassword = newPasswordTextField.text, !newPassword.isEmpty,
              let confirmPassword = confirmPasswordTextField.text, !confirmPassword.isEmpty else {
            showAlert(title: "Error", message: "Please fill in all fields.")
            return
        }

        if newPassword != confirmPassword {
            showAlert(title: "Error", message: "Passwords do not match.")
            return
        }

        if newPassword.count < 6 {
            showAlert(title: "Error", message: "Password must be at least 6 characters long.")
            return
        }

        performPasswordUpdate(oldPassword: oldPassword, newPassword: newPassword)
    }

    // MARK: - Password Update

    private func performPasswordUpdate(oldPassword: String, newPassword: String) {
        setLoading(true)

        Task {
            do {
                let currentUser = try await AuthService.shared.getCurrentUser()
                guard let email = currentUser.email else {
                    await MainActor.run {
                        self.setLoading(false)
                        self.showAlert(title: "Error", message: "Could not find current user email.")
                    }
                    return
                }

                // Verify old password
                AuthService.shared.signIn(email: email, password: oldPassword) { [weak self] result in
                    switch result {
                    case .success(_):
                        // Old password is correct, update to new password
                        AuthService.shared.updatePassword(newPassword: newPassword) { updateError in
                            DispatchQueue.main.async {
                                self?.setLoading(false)
                                if let updateError = updateError {
                                    self?.showAlert(title: "Update Failed", message: updateError.localizedDescription)
                                } else {
                                    self?.showAlert(title: "Success", message: "Your password has been updated successfully.") {
                                        self?.navigationController?.popViewController(animated: true)
                                    }
                                }
                            }
                        }
                    case .failure(let error):
                        DispatchQueue.main.async {
                            self?.setLoading(false)
                            self?.showAlert(title: "Verification Failed", message: "Incorrect old password. \(error.localizedDescription)")
                        }
                    }
                }
            } catch {
                await MainActor.run {
                    self.setLoading(false)
                    self.showAlert(title: "Error", message: "Failed to retrieve user session: \(error.localizedDescription)")
                }
            }
        }
    }

    private func setLoading(_ loading: Bool) {
        updateButton.isEnabled = !loading
        if loading {
            updateButton.setTitle("Processing...", for: .normal)
            updateButton.alpha = 0.7
            // Simple pulsing animation for button text during loading
            let pulse = CABasicAnimation(keyPath: "opacity")
            pulse.duration = 0.8
            pulse.fromValue = 1.0
            pulse.toValue = 0.4
            pulse.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
            pulse.autoreverses = true
            pulse.repeatCount = .infinity
            updateButton.titleLabel?.layer.add(pulse, forKey: "pulse")
        } else {
            updateButton.setTitle("Update Password", for: .normal)
            updateButton.alpha = 1.0
            updateButton.titleLabel?.layer.removeAnimation(forKey: "pulse")
        }
    }

    private func showAlert(title: String, message: String, completion: (() -> Void)? = nil) {
        let alert = UIAlertController(title: title, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default) { _ in
            completion?()
        })
        present(alert, animated: true)
    }
}
