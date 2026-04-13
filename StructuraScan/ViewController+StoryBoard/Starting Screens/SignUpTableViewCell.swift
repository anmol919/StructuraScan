import UIKit
import Supabase


class SignUpTableViewCell: UITableViewCell {

    // MARK: - TextFields
    
    @IBOutlet weak var fullNameField: UITextField!
    @IBOutlet weak var emailField: UITextField!
    @IBOutlet weak var phoneField: UITextField!
    @IBOutlet weak var passwordField: UITextField!
    @IBOutlet weak var confirmPasswordField: UITextField!
    
    // MARK: - Error Labels
    
    @IBOutlet weak var nameErrorLabel: UILabel!
    @IBOutlet weak var emailErrorLabel: UILabel!
    @IBOutlet weak var phoneErrorLabel: UILabel!
    @IBOutlet weak var passwordErrorLabel: UILabel!
    @IBOutlet weak var confirmPasswordErrorLabel: UILabel!
    
    // MARK: - Buttons
    
    @IBOutlet weak var checkboxButton: UIButton!
    @IBOutlet weak var createAccountButton: UIButton!
    
    @IBOutlet weak var termsButton: UIButton!
    @IBOutlet weak var privacyButton: UIButton!
    
    var onTermsTapped: (() -> Void)?
    var onPrivacyTapped: (() -> Void)?
    
    // Navigation callbacks — parent VC handles these
    var onNavigateToSignIn: (() -> Void)?
    var onSignupSuccess: ((User) -> Void)?
    
    @IBOutlet weak var passwordEyeButton: UIButton!
    @IBOutlet weak var confirmPasswordEyeButton: UIButton!
    
    @IBOutlet weak var cardView: UIView!
    
    private var originalButtonTitle: String?
    private var originalButtonColor: UIColor?
    
    
    // MARK: - Awake
    
    override func awakeFromNib() {
        super.awakeFromNib()
        
        setupCardStyle()
        setupTextfields()
        setupCreateButton()
        setupCheckbox()
        setupErrorLabels()
        setupPasswordSecurity()
        addTextFieldTargets()
        setupPolicyButtons()
        
        fullNameField.autocapitalizationType = .words
        emailField.keyboardType = .emailAddress
        emailField.textContentType = .username
        phoneField.keyboardType = .numberPad
        phoneField.textContentType = .telephoneNumber
        phoneField.delegate = self
    }
    
    
    // MARK: - Setup UI
    
    private func setupCardStyle() {
        cardView.layer.cornerRadius = 20
        cardView.layer.shadowColor = UIColor.black.cgColor
        cardView.layer.shadowOpacity = 0.08
        cardView.layer.shadowRadius = 10
        cardView.layer.shadowOffset = CGSize(width: 0, height: 6)
    }
    
    private func setupTextfields() {
        let fields = [
            fullNameField,
            emailField,
            phoneField,
            passwordField,
            confirmPasswordField
        ]
        
        for field in fields {
            field?.layer.cornerRadius = 16
            field?.backgroundColor = .white
            field?.layer.masksToBounds = true
        }
    }
    
    private func setupCreateButton() {
        createAccountButton.layer.cornerRadius = 12
    }
    
    private func showLoading() {
        originalButtonTitle = createAccountButton.title(for: .normal)
        originalButtonColor = createAccountButton.backgroundColor
        
        createAccountButton.isEnabled = false
        createAccountButton.setTitle("Creating Account...", for: .normal)
        createAccountButton.backgroundColor = .systemGray3
        parentViewController?.showLinearLoader()
    }
    
    private func hideLoading() {
        createAccountButton.isEnabled = true
        createAccountButton.setTitle(originalButtonTitle, for: .normal)
        createAccountButton.backgroundColor = originalButtonColor
        parentViewController?.hideLinearLoader()
    }
    
    private func setupCheckbox() {
        checkboxButton.setImage(UIImage(systemName: "circle"), for: .normal)
        checkboxButton.tintColor = .gray
    }
    
    private func setupErrorLabels() {
        let labels = [
            nameErrorLabel,
            emailErrorLabel,
            phoneErrorLabel,
            passwordErrorLabel,
            confirmPasswordErrorLabel
        ]
        
        for label in labels {
//            label?.textColor = .systemRed
//            label?.font = UIFont.systemFont(ofSize: 12)
            label?.isHidden = true
        }
    }
    
    private func setupPasswordSecurity() {
        passwordField.isSecureTextEntry = true
        passwordField.textContentType = .newPassword
        confirmPasswordField.isSecureTextEntry = true
        confirmPasswordField.textContentType = .newPassword
    }
    
    private func setupPolicyButtons() {
        termsButton.addTarget(self, action: #selector(termsTapped), for: .touchUpInside)
        privacyButton.addTarget(self, action: #selector(privacyTapped), for: .touchUpInside)
    }
    
    @objc private func termsTapped() {
        onTermsTapped?()
    }
    
    @objc private func privacyTapped() {
        onPrivacyTapped?()
    }
    
    
    // MARK: - Real-Time Validation
    
    private func addTextFieldTargets() {
        fullNameField.addTarget(self, action: #selector(textFieldDidChange(_:)), for: .editingChanged)
        emailField.addTarget(self, action: #selector(textFieldDidChange(_:)), for: .editingChanged)
        phoneField.addTarget(self, action: #selector(textFieldDidChange(_:)), for: .editingChanged)
        passwordField.addTarget(self, action: #selector(textFieldDidChange(_:)), for: .editingChanged)
        confirmPasswordField.addTarget(self, action: #selector(textFieldDidChange(_:)), for: .editingChanged)
    }
    
    @objc private func textFieldDidChange(_ textField: UITextField) {
        
        switch textField {
        case fullNameField:
            validateName()
        case emailField:
            validateEmail()
        case phoneField:
            validatePhone()
        case passwordField:
            validatePassword()
        case confirmPasswordField:
            validateConfirmPassword()
        default:
            break
        }
    }
    
    
    // MARK: - Individual Validations
    
    private func validateName() {
        let name = fullNameField.text ?? ""
        
        if name.trimmingCharacters(in: .whitespaces).isEmpty {
            nameErrorLabel.text = "Full name is required"
            nameErrorLabel.isHidden = false
        } else {
            nameErrorLabel.isHidden = true
        }
    }
    
    private func validateEmail() {
        let email = emailField.text ?? ""
        
        if !isValidEmail(email) {
            emailErrorLabel.text = "Enter valid email address"
            emailErrorLabel.isHidden = false
        } else {
            emailErrorLabel.isHidden = true
        }
    }
    
    private func validatePhone() {
        let phone = phoneField.text ?? ""
        
        if phone.isEmpty {
            phoneErrorLabel.isHidden = true
            return
        }
        
        if phone.count != 10 {
            phoneErrorLabel.text = "Enter valid 10 digit number"
            phoneErrorLabel.isHidden = false
        } else {
            phoneErrorLabel.isHidden = true
        }
    }
    
    private func validatePassword() {
        let password = passwordField.text ?? ""
        
        if password.count < 6 {
            passwordErrorLabel.text = "Minimum 6 characters required"
            passwordErrorLabel.isHidden = false
        } else {
            passwordErrorLabel.isHidden = true
        }
    }
    
    private func validateConfirmPassword() {
        if confirmPasswordField.text != passwordField.text {
            confirmPasswordErrorLabel.text = "Passwords do not match"
            confirmPasswordErrorLabel.isHidden = false
        } else {
            confirmPasswordErrorLabel.isHidden = true
        }
    }
    
    
    // MARK: - Eye Button Actions
    
    @IBAction func togglePasswordVisibility(_ sender: UIButton) {
        passwordField.isSecureTextEntry.toggle()
        
        let imageName = passwordField.isSecureTextEntry ? "eye.slash" : "eye"
        passwordEyeButton.setImage(UIImage(systemName: imageName), for: .normal)
    }
    
    @IBAction func toggleConfirmPasswordVisibility(_ sender: UIButton) {
        confirmPasswordField.isSecureTextEntry.toggle()
        
        let imageName = confirmPasswordField.isSecureTextEntry ? "eye.slash" : "eye"
        confirmPasswordEyeButton.setImage(UIImage(systemName: imageName), for: .normal)
    }
    
    
    // MARK: - Final Button Validation
    
    @IBAction func createAccountTapped(_ sender: UIButton) {
        
        validateName()
        validateEmail()
        validatePhone()
        validatePassword()
        validateConfirmPassword()
        
        if !checkboxButton.isSelected {
            showError("Please accept terms & conditions")
            return
        }
        
        if nameErrorLabel.isHidden &&
            emailErrorLabel.isHidden &&
            phoneErrorLabel.isHidden &&
            passwordErrorLabel.isHidden &&
            confirmPasswordErrorLabel.isHidden {
            
            // Register the user
            let fullName = (fullNameField.text ?? "").capitalized
            let email = emailField.text ?? ""
            let phone = phoneField.text ?? ""
            let password = passwordField.text ?? ""
            
            showLoading()
            
            Task {
                do {
                    // 1. Sign up with Supabase Auth
                    let authUser = try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Auth.User, Error>) in
                        AuthService.shared.signUp(email: email, password: password) { result in
                            switch result {
                            case .success(let user):
                                continuation.resume(returning: user)
                            case .failure(let error):
                                continuation.resume(throwing: error)
                            }
                        }
                    }
                    
                    // 2. Prepare user metadata for public.users table (FLATTENED MODEL)
                    let nameParts = fullName.components(separatedBy: " ")
                    let firstName = nameParts.first ?? ""
                    let lastName = nameParts.count > 1 ? nameParts.dropFirst().joined(separator: " ") : ""
                    
                    let newUser = User(
                        id: authUser.id,
                        firstName: firstName,
                        lastName: lastName,
                        jobTitle: "User",
                        company: "Unknown",
                        email: email,
                        phoneNumber: phone,
                        location: "Unknown",
                        bio: "",
                        profileImageUrl: nil,
                        twoFactorEnabled: false
                    )
                    
                    // 3. Create the user in public.users immediately
                    _ = try await DataService.shared.createUser(user: newUser)
                    Datafunctions.shared.registerUser(user: newUser)
                    
                    await MainActor.run {
                        self.hideLoading()
                        self.onSignupSuccess?(newUser)
                    }
                    
                } catch {
                    await MainActor.run {
                        self.hideLoading()
                        let errorMessage = error.localizedDescription.lowercased()
                        if errorMessage.contains("already registered") || errorMessage.contains("already been registered") || errorMessage.contains("user already") {
                            self.handleDuplicateAuthEmail(email: email)
                        } else {
                            self.showError("Failed to create account: \(error.localizedDescription)")
                        }
                    }
                }
            }
        }
    }
    
    
    // MARK: - Helpers
    
    private func isValidEmail(_ email: String) -> Bool {
        let emailRegEx = "[A-Z0-9a-z._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,}"
        return NSPredicate(format:"SELF MATCHES %@", emailRegEx).evaluate(with: email)
    }
    
    private func showError(_ message: String) {
        guard let viewController = self.parentViewController else { return }
        
        let alert = UIAlertController(title: "Error",
                                      message: message,
                                      preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        viewController.present(alert, animated: true)
    }
       private func handleDuplicateAuthEmail(email: String) {
        let password = self.passwordField.text ?? ""
        
        Task {
            // SILENT GHOST CLEARING: If account was deleted, try to log in and nuke the leftover auth record
            AuthService.shared.signIn(email: email, password: password) { [weak self] result in
                Task {
                    switch result {
                    case .success(let authUser):
                        // Check if profile exists
                        let profileExists = await DataService.shared.userProfileExists(email: email)
                        
                        if !profileExists {
                            // Correct password provided for a "deleted" ghost account.
                            // 1. Permanently delete the leftover record
                            try? await AuthService.shared.deleteUserPermanently()
                            
                            // 2. Sign out
                            await AuthService.shared.signOut { _ in }
                            
                            // 3. RETRY SIGNUP SILENTLY
                            await MainActor.run {
                                self?.createAccountTapped(UIButton())
                            }
                            return
                        }
                    case .failure:
                        break // Fall through to standard alert
                    }
                    
                    // FALLBACK: Traditional already-registered alert
                    await MainActor.run {
                        guard let self = self, let viewController = self.parentViewController else { return }
                        let alert = UIAlertController(
                            title: "Email Registered",
                            message: "An account with \(email) already exists. Please sign in instead.",
                            preferredStyle: .alert
                        )
                        alert.addAction(UIAlertAction(title: "Sign In", style: .default) { [weak self] _ in
                            self?.onNavigateToSignIn?()
                        })
                        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
                        viewController.present(alert, animated: true)
                    }
                }
            }
        }
    }
    
    @IBAction func checkboxTapped(_ sender: UIButton) {
        sender.isSelected.toggle()
        
        if sender.isSelected {
            sender.setImage(UIImage(systemName: "checkmark.circle.fill"), for: .normal)
            sender.tintColor = .systemOrange
        } else {
            sender.setImage(UIImage(systemName: "circle"), for: .normal)
            sender.tintColor = .gray
        }
    }
}

// MARK: - UITextFieldDelegate
extension SignUpTableViewCell: UITextFieldDelegate {
    func textField(_ textField: UITextField, shouldChangeCharactersIn range: NSRange, replacementString string: String) -> Bool {
        if textField == phoneField {
            // 1. Filter out non-numeric characters (handles autofill/paste)
            let allowedCharacters = CharacterSet.decimalDigits
            let characterSet = CharacterSet(charactersIn: string)
            
            // 2. If it's a numeric change, check the length
            if allowedCharacters.isSuperset(of: characterSet) {
                let currentText = textField.text ?? ""
                guard let stringRange = Range(range, in: currentText) else { return false }
                let updatedText = currentText.replacingCharacters(in: stringRange, with: string)
                return updatedText.count <= 10
            } else {
                // 3. If it's not numeric (e.g. contains dashes/spaces from autofill), strip them and apply manually
                let filteredString = string.components(separatedBy: allowedCharacters.inverted).joined()
                if !filteredString.isEmpty {
                    let currentText = textField.text ?? ""
                    guard let stringRange = Range(range, in: currentText) else { return false }
                    let updatedText = currentText.replacingCharacters(in: stringRange, with: filteredString)
                    
                    // Limit to 10 digits
                    let truncatedText = String(updatedText.prefix(10))
                    textField.text = truncatedText
                    
                    // Manually trigger the editing changed target
                    textField.sendActions(for: .editingChanged)
                }
                return false
            }
        }
        return true
    }
}
