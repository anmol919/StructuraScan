import UIKit

class ForgotPasswordViewController: UIViewController {

    @IBOutlet weak var cardView: UIView!
    @IBOutlet weak var emailTextField: UITextField!
    @IBOutlet weak var sendOTPButton: UIButton!
    
    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        setupKeyboardDismiss()
    }
    
    
    private func setupUI() {
        // Match Login styling
        cardView.layer.cornerRadius = 20
        cardView.layer.shadowColor = UIColor.black.cgColor
        cardView.layer.shadowOpacity = 0.08
        cardView.layer.shadowRadius = 12
        cardView.layer.shadowOffset = CGSize(width: 0, height: 6)
        
        emailTextField.layer.cornerRadius = 15
        emailTextField.layer.masksToBounds = true
        sendOTPButton.layer.cornerRadius = 10
    }
    
    @IBAction func sendOTPTapped(_ sender: UIButton) {
        guard let email = emailTextField.text, !email.isEmpty else {
            showAlert("Please enter your email address")
            return
        }
        
        sender.isEnabled = false
        Task {
            // Check if user profile actually exists in public.users
            let profileExists = await DataService.shared.userProfileExists(email: email)
            
            await MainActor.run {
                if !profileExists {
                    sender.isEnabled = true
                    // UX Improvement: If no profile, treat as non-existent account for "No Recovery"
                    self.showAlert("Account Not Found: This email address is not registered in our database. Please create a new account.")
                    return
                }
                
                AuthService.shared.resetPassword(email: email) { [weak self] error in
                    DispatchQueue.main.async {
                        sender.isEnabled = true
                        if let error = error {
                            self?.showAlert("Error: \(error.localizedDescription)")
                        } else {
                            self?.performSegue(withIdentifier: "toOTPVerification", sender: email)
                        }
                    }
                }
            }
        }
    }
    
    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        if segue.identifier == "toOTPVerification",
           let otpVC = segue.destination as? OTPVerificationViewController,
           let email = sender as? String {
            otpVC.email = email
        }
    }
    
    private func showAlert(_ message: String) {
        let alert = UIAlertController(title: "Forgot Password", message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        present(alert, animated: true)
    }
    
    private func setupKeyboardDismiss() {
        let tap = UITapGestureRecognizer(target: view, action: #selector(UIView.endEditing))
        tap.cancelsTouchesInView = false
        view.addGestureRecognizer(tap)
    }
    
    @IBAction func backTapped(_ sender: UIButton) {
        dismiss(animated: true)
    }
}
