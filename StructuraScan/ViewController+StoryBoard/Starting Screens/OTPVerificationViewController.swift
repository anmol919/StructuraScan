import UIKit
import Supabase

class OTPVerificationViewController: UIViewController, UITextFieldDelegate {
    
    @IBOutlet weak var cardView: UIView!
    @IBOutlet weak var otpTextField: UITextField!
    @IBOutlet weak var verifyButton: UIButton!
    @IBOutlet weak var emailLabel: UILabel!
    
    enum OTPMode {
        case signup
        case recovery
        case reregistration  // For accounts deleted client-side (auth user still in Supabase)
    }
    
    private var resendButton: UIButton?
    
    var email: String?
    var mode: OTPMode = .recovery
    
    // For signup mode
    var registrationData: User?
    var password: String?
    
    private var resendTimer: Timer?
    private var countdownSeconds = 30
    
    private lazy var timerLabel: UILabel = {
        let label = UILabel()
        label.font = .systemFont(ofSize: 14, weight: .medium)
        label.textColor = UIColor(red: 255/255, green: 111/255, blue: 0/255, alpha: 1.0)
        label.translatesAutoresizingMaskIntoConstraints = false
        label.isHidden = true
        return label
    }()
    
    private lazy var backButton: UIButton = {
        let btn = UIButton(type: .system)
        let config = UIImage.SymbolConfiguration(pointSize: 20, weight: .semibold)
        btn.setImage(UIImage(systemName: "chevron.left", withConfiguration: config), for: .normal)
        btn.tintColor = .black
        btn.backgroundColor = .white
        btn.layer.cornerRadius = 20
        btn.layer.shadowColor = UIColor.black.cgColor
        btn.layer.shadowOpacity = 0.1
        btn.layer.shadowRadius = 4
        btn.layer.shadowOffset = CGSize(width: 0, height: 2)
        btn.translatesAutoresizingMaskIntoConstraints = false
        btn.addTarget(self, action: #selector(backButtonAction), for: .touchUpInside)
        return btn
    }()

    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        setupKeyboardDismiss()
        if let email = email {
            emailLabel.text = "Enter the code sent to \(email)"
        }
        
        // Find resend button and start initial countdown
        DispatchQueue.main.async {
            if let button = self.findResendButton() {
                self.resendButton = button
                self.startCountdown(for: button, seconds: 30)
            }
        }
    }
    
    private func findResendButton() -> UIButton? {
        return cardView.subviews.compactMap { $0 as? UIButton }.first { $0 != verifyButton }
    }
    
    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        resendTimer?.invalidate()
    }
    
    private func setupUI() {
        cardView.layer.cornerRadius = 20
        cardView.layer.shadowColor = UIColor.black.cgColor
        cardView.layer.shadowOpacity = 0.08
        cardView.layer.shadowRadius = 12
        cardView.layer.shadowOffset = CGSize(width: 0, height: 6)
        
        otpTextField.layer.cornerRadius = 15
        otpTextField.layer.masksToBounds = true
        otpTextField.placeholder = "Enter 6-digit OTP"
        otpTextField.keyboardType = .numberPad
        otpTextField.delegate = self
        
        verifyButton.layer.cornerRadius = 10
        
        view.addSubview(backButton)
        NSLayoutConstraint.activate([
            backButton.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 16),
            backButton.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            backButton.widthAnchor.constraint(equalToConstant: 40),
            backButton.heightAnchor.constraint(equalToConstant: 40)
        ])
    }
    
    @IBAction func verifyTapped(_ sender: UIButton) {
        guard let otp = otpTextField.text, otp.count == 6 else {
            showAlert("Please enter exactly 6 digits")
            return
        }
        
        guard let email = email else { return }
        
        let type: EmailOTPType
        switch mode {
        case .signup:          type = .signup
        case .recovery:        type = .recovery
        case .reregistration:  type = .magiclink
        }
        
        AuthService.shared.verifyOTP(email: email, token: otp, type: type) { [weak self] error in
            DispatchQueue.main.async {
                if let error = error {
                    self?.showAlert("Invalid Code: \(error.localizedDescription)")
                } else {
                    if self?.mode == .signup || self?.mode == .reregistration {
                        self?.completeSignup()
                    } else {
                        self?.performSegue(withIdentifier: "toResetPassword", sender: nil)
                    }
                }
            }
        }
    }
    
    private func completeSignup() {
        guard var newUser = registrationData else { return }
        
        verifyButton.isEnabled = false
        
        Task {
            do {
                if mode == .reregistration {
                    let authUser = try await AuthService.shared.getCurrentUser()
                    
                    // SYNC PASSWORD: Since we couldn't signUp (email existed), and we logged in via OTP,
                    // we must now update the password to what the user typed in the Signup form.
                    if let intendedPassword = self.password {
                        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
                            AuthService.shared.updatePassword(newPassword: intendedPassword) { error in
                                if let error = error { continuation.resume(throwing: error) }
                                else { continuation.resume() }
                            }
                        }
                    }
                    
                    newUser = User(
                        id: authUser.id,
                        firstName: newUser.firstName,
                        lastName: newUser.lastName,
                        jobTitle: newUser.jobTitle,
                        company: newUser.company,
                        email: newUser.email,
                        phoneNumber: newUser.phoneNumber,
                        location: newUser.location,
                        bio: newUser.bio,
                        profileImageUrl: newUser.profileImageUrl,
                        twoFactorEnabled: newUser.twoFactorEnabled
                    )
                }
                
                _ = try await DataService.shared.createUser(user: newUser)
                Datafunctions.shared.registerUser(user: newUser)
                
                await MainActor.run {
                    self.verifyButton.isEnabled = true
                    let storyboard = UIStoryboard(name: "Main", bundle: nil)
                    let tabVC = storyboard.instantiateViewController(withIdentifier: "MainTabBarController")
                    tabVC.modalPresentationStyle = .fullScreen
                    self.present(tabVC, animated: true)
                }
            } catch {
                await MainActor.run {
                    self.verifyButton.isEnabled = true
                    self.showAlert("Failed to finalize account: \(error.localizedDescription)")
                }
            }
        }
    }
    
    @IBAction func resendOTPTapped(_ sender: UIButton) {
        guard let email = email else { return }
        self.resendButton = sender
        
        sender.isEnabled = false
        sender.setTitle("Sending...", for: .normal)
        
        let handleResponse: (Error?) -> Void = { [weak self] error in
            DispatchQueue.main.async {
                if let error = error {
                    let message = error.localizedDescription.lowercased()
                    if message.contains("seconds") || message.contains("rate limit") {
                        self?.showAlert("Too many requests. Please wait a moment before trying again.")
                        if let seconds = self?.extractSeconds(from: message) {
                            self?.startCountdown(for: sender, seconds: seconds)
                        } else {
                            self?.startCountdown(for: sender, seconds: 30)
                        }
                    } else {
                        sender.isEnabled = true
                        sender.setTitle("Resend Code", for: .normal)
                        self?.showAlert("Error resending code: \(error.localizedDescription)")
                    }
                } else {
                    self?.showAlert("Verification code requested successfully! Check your inbox.")
                    self?.startCountdown(for: sender, seconds: 30)
                }
            }
        }
        
        if mode == .signup {
            AuthService.shared.resendSignupOTP(email: email, completion: handleResponse)
        } else if mode == .reregistration {
            AuthService.shared.sendReRegistrationOTP(email: email, completion: handleResponse)
        } else {
            // .recovery mode
            AuthService.shared.resetPassword(email: email, completion: handleResponse)
        }
    }
    
    private func extractSeconds(from message: String) -> Int? {
        let pattern = #"\d+"#
        if let range = message.range(of: pattern, options: .regularExpression) {
            return Int(message[range])
        }
        return nil
    }
    
    private func startCountdown(for button: UIButton, seconds: Int) {
        countdownSeconds = seconds
        button.isEnabled = false
        button.setTitle("Resend Code (\(countdownSeconds)s)", for: .disabled)
        button.setTitle("Resend Code (\(countdownSeconds)s)", for: .normal)
        
        resendTimer?.invalidate()
        resendTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] timer in
            guard let self = self else { return }
            self.countdownSeconds -= 1
            if self.countdownSeconds <= 0 {
                timer.invalidate()
                button.isEnabled = true
                button.setTitle("Resend Code", for: .normal)
            } else {
                button.setTitle("Resend Code (\(self.countdownSeconds)s)", for: .disabled)
                button.setTitle("Resend Code (\(self.countdownSeconds)s)", for: .normal)
            }
        }
    }
    
    private func showAlert(_ message: String) {
        let alert = UIAlertController(title: "Verification", message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        present(alert, animated: true)
    }
    
    private func setupKeyboardDismiss() {
        let tap = UITapGestureRecognizer(target: view, action: #selector(UIView.endEditing))
        tap.cancelsTouchesInView = false
        view.addGestureRecognizer(tap)
    }
    
    @objc private func backButtonAction() {
        if let nav = navigationController {
            if nav.viewControllers.count > 1 {
                nav.popViewController(animated: true)
            } else {
                nav.dismiss(animated: true, completion: nil)
            }
        } else {
            dismiss(animated: true, completion: nil)
        }
    }
    
    @IBAction func backTapped(_ sender: UIButton) {
        backButtonAction()
    }
    
    // MARK: - UITextFieldDelegate
    func textField(_ textField: UITextField, shouldChangeCharactersIn range: NSRange, replacementString string: String) -> Bool {
        let currentText = textField.text ?? ""
        guard let stringRange = Range(range, in: currentText) else { return false }
        let updatedText = currentText.replacingCharacters(in: stringRange, with: string)
        return updatedText.count <= 6
    }
}
