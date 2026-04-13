import UIKit

class ResetPasswordViewController: UIViewController {

    @IBOutlet weak var cardView: UIView!
    @IBOutlet weak var newPasswordTextField: UITextField!
    @IBOutlet weak var confirmPasswordTextField: UITextField!
    @IBOutlet weak var resetButton: UIButton!
    
    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        setupKeyboardDismiss()
    }
    
    
    private func setupUI() {
        cardView.layer.cornerRadius = 20
        cardView.layer.shadowColor = UIColor.black.cgColor
        cardView.layer.shadowOpacity = 0.08
        cardView.layer.shadowRadius = 12
        cardView.layer.shadowOffset = CGSize(width: 0, height: 6)
        
        newPasswordTextField.layer.cornerRadius = 15
        newPasswordTextField.layer.masksToBounds = true
        confirmPasswordTextField.layer.cornerRadius = 15
        confirmPasswordTextField.layer.masksToBounds = true
        resetButton.layer.cornerRadius = 10
        
        newPasswordTextField.isSecureTextEntry = true
        confirmPasswordTextField.isSecureTextEntry = true
    }
    
    @IBAction func resetTapped(_ sender: UIButton) {
        guard let newPassword = newPasswordTextField.text, !newPassword.isEmpty,
              let confirmPassword = confirmPasswordTextField.text, !confirmPassword.isEmpty else {
            showAlert("Please fill in both password fields")
            return
        }
        
        guard newPassword == confirmPassword else {
            showAlert("Passwords do not match")
            return
        }
        
        AuthService.shared.updatePassword(newPassword: newPassword) { [weak self] error in
            DispatchQueue.main.async {
                if let error = error {
                    self?.showAlert("Error: \(error.localizedDescription)")
                } else {
                    let alert = UIAlertController(title: "Success", message: "Your password has been reset. Please login with your new password.", preferredStyle: .alert)
                    alert.addAction(UIAlertAction(title: "Login", style: .default) { _ in
                        self?.view.window?.rootViewController?.dismiss(animated: true)
                    })
                    self?.present(alert, animated: true)
                }
            }
        }
    }
    
    private func showAlert(_ message: String) {
        let alert = UIAlertController(title: "Reset Password", message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        present(alert, animated: true)
    }
    
    private func setupKeyboardDismiss() {
        let tap = UITapGestureRecognizer(target: view, action: #selector(UIView.endEditing))
        tap.cancelsTouchesInView = false
        view.addGestureRecognizer(tap)
    }
}
