import UIKit

class GuestAccessManager {
    
    static let shared = GuestAccessManager()
    
    private init() {}
    
    /// Shows an alert informing the user that an account is required for this action.
    /// Provides options to Log In or Sign Up.
    func showGuestAccessAlert(on viewController: UIViewController) {
        let alert = UIAlertController(
            title: "Account Required",
            message: "Please sign in or sign up to perform this action. Guest Mode allows you to explore projects and reports, but creation and scanning require an account.",
            preferredStyle: .alert
        )
        
        alert.addAction(UIAlertAction(title: "Sign In", style: .default, handler: { _ in
            self.redirectToLogin(from: viewController)
        }))
        
        alert.addAction(UIAlertAction(title: "Sign Up", style: .default, handler: { _ in
            self.redirectToSignUp(from: viewController)
        }))
        
        alert.addAction(UIAlertAction(title: "Dismiss", style: .cancel))
        
        viewController.present(alert, animated: true)
    }
    
    private func redirectToLogin(from viewController: UIViewController) {
        // Exit guest mode state
        AuthService.shared.clearGuestMode()
        
        // Return to login screen
        if let window = viewController.view.window {
            window.rootViewController?.dismiss(animated: true, completion: nil)
        }
    }
    
    private func redirectToSignUp(from viewController: UIViewController) {
        // Exit guest mode state
        AuthService.shared.clearGuestMode()
        
        // Return to login first, then we'll tell it to show signup
        if let window = viewController.view.window {
            let root = window.rootViewController
            root?.dismiss(animated: true) {
                // After dismiss, if the root is LoginViewController, trigger signup
                if let loginVC = (root as? UINavigationController)?.viewControllers.first as? LoginViewController {
                    loginVC.signUpTapped(UIButton())
                } else if let loginVC = root as? LoginViewController {
                    loginVC.signUpTapped(UIButton())
                }
            }
        }
    }
}
