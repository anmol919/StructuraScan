//
//  LoginViewController.swift
//  StructuraScan
//
//  Created by Aaryushi on 17/11/25.
//

import UIKit
import Supabase


class LoginViewController: UIViewController, UIGestureRecognizerDelegate {

    // MARK: - Outlets
    @IBOutlet weak var cardView: UIView!
    @IBOutlet weak var logoImageView: UIImageView!
    @IBOutlet weak var titleLabel: UILabel!
    @IBOutlet weak var subtitleLabel: UILabel!

    @IBOutlet weak var emailTextField: UITextField!
    @IBOutlet weak var passwordTextField: UITextField!

    @IBOutlet weak var loginButton: UIButton!
    @IBOutlet weak var eyeButton: UIButton!

    private var scrollView: UIScrollView?

    // MARK: - Lifecycle
    override func viewDidLoad() {
        super.viewDidLoad()
        
        setupCenteredScrollView()
        setupTextFields()
        setupKeyboardDismiss()
        setupCardView()
        setupKeyboardObservers()
        passwordTextField.isSecureTextEntry = true
        
        setupInitialAnimationState()
        
        loginButton.addTapAnimation()
        loginButton.setTitle("Sign In", for: .normal)
        guestButton.addTapAnimation()
    }
    
    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        performEntryAnimations()
    }
    
    private func setupInitialAnimationState() {
        logoImageView.alpha = 0
        logoImageView.transform = CGAffineTransform(scaleX: 0.8, y: 0.8)
        
        titleLabel.alpha = 0
        titleLabel.transform = CGAffineTransform(translationX: 0, y: 20)
        
        subtitleLabel.alpha = 0
        subtitleLabel.transform = CGAffineTransform(translationX: 0, y: 20)
        
        cardView.alpha = 0
        cardView.transform = CGAffineTransform(translationX: 0, y: 40)
        
        guestButton.alpha = 0
    }
    
    private func performEntryAnimations() {
        UIView.animate(withDuration: 0.6, delay: 0, options: .curveEaseOut) {
            self.logoImageView.alpha = 1
            self.logoImageView.transform = .identity
        }
        
        UIView.animate(withDuration: 0.6, delay: 0.1, options: .curveEaseOut) {
            self.titleLabel.alpha = 1
            self.titleLabel.transform = .identity
        }
        
        UIView.animate(withDuration: 0.6, delay: 0.2, options: .curveEaseOut) {
            self.subtitleLabel.alpha = 1
            self.subtitleLabel.transform = .identity
        }
        
        UIView.animate(withDuration: 0.8, delay: 0.3, usingSpringWithDamping: 0.8, initialSpringVelocity: 0.5, options: .curveEaseOut) {
            self.cardView.alpha = 1
            self.cardView.transform = .identity
        }
        
        UIView.animate(withDuration: 0.6, delay: 0.6, options: .curveEaseOut) {
            self.guestButton.alpha = 1
        }
    }

    private func setupCenteredScrollView() {
        let scrollView = UIScrollView()
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        scrollView.keyboardDismissMode = .onDrag
        scrollView.showsVerticalScrollIndicator = false
        scrollView.delaysContentTouches = false 
        scrollView.canCancelContentTouches = true
        self.scrollView = scrollView
        
        let contentView = UIView()
        contentView.translatesAutoresizingMaskIntoConstraints = false
        
        let mainStackView = UIStackView()
        mainStackView.axis = .vertical
        mainStackView.alignment = .center
        mainStackView.spacing = 0 
        mainStackView.translatesAutoresizingMaskIntoConstraints = false
        
        logoImageView.removeFromSuperview()
        titleLabel.removeFromSuperview()
        subtitleLabel.removeFromSuperview()
        cardView.removeFromSuperview()
        
        view.addSubview(scrollView)
        scrollView.addSubview(contentView)
        contentView.addSubview(mainStackView)
        
        mainStackView.addArrangedSubview(logoImageView)
        mainStackView.setCustomSpacing(6, after: logoImageView)
        
        mainStackView.addArrangedSubview(titleLabel)
        mainStackView.setCustomSpacing(4, after: titleLabel)
        
        mainStackView.addArrangedSubview(subtitleLabel)
        mainStackView.setCustomSpacing(25, after: subtitleLabel)
        
        mainStackView.addArrangedSubview(cardView)
        mainStackView.setCustomSpacing(20, after: cardView)
        
        mainStackView.addArrangedSubview(guestButton)
        
        NSLayoutConstraint.activate([
            scrollView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            scrollView.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor),
            scrollView.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor),
            
            contentView.topAnchor.constraint(equalTo: scrollView.contentLayoutGuide.topAnchor),
            contentView.leadingAnchor.constraint(equalTo: scrollView.contentLayoutGuide.leadingAnchor),
            contentView.trailingAnchor.constraint(equalTo: scrollView.contentLayoutGuide.trailingAnchor),
            contentView.bottomAnchor.constraint(equalTo: scrollView.contentLayoutGuide.bottomAnchor),
            
            contentView.widthAnchor.constraint(equalTo: scrollView.frameLayoutGuide.widthAnchor),
            contentView.heightAnchor.constraint(greaterThanOrEqualTo: scrollView.frameLayoutGuide.heightAnchor),
            
            mainStackView.centerYAnchor.constraint(equalTo: contentView.centerYAnchor),
            mainStackView.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
            mainStackView.trailingAnchor.constraint(equalTo: contentView.trailingAnchor),
            mainStackView.topAnchor.constraint(greaterThanOrEqualTo: contentView.topAnchor, constant: 40),
            mainStackView.bottomAnchor.constraint(lessThanOrEqualTo: contentView.bottomAnchor, constant: -40),
            
            logoImageView.widthAnchor.constraint(equalToConstant: 90),
            logoImageView.heightAnchor.constraint(equalToConstant: 90),
            
            cardView.leadingAnchor.constraint(equalTo: mainStackView.leadingAnchor, constant: 20),
            cardView.trailingAnchor.constraint(equalTo: mainStackView.trailingAnchor, constant: -20),
            cardView.heightAnchor.constraint(equalToConstant: 400),
            
            guestButton.heightAnchor.constraint(equalToConstant: 50)
        ])
    }
    
    private lazy var guestButton: UIButton = {
        let button = UIButton(type: .system)
        button.setTitle("Continue as Guest", for: .normal)
        button.titleLabel?.font = .systemFont(ofSize: 16, weight: .semibold)
        let appOrange = UIColor(red: 245/255, green: 130/255, blue: 32/255, alpha: 1.0)
        button.setTitleColor(appOrange, for: .normal)
        button.translatesAutoresizingMaskIntoConstraints = false
        button.addTarget(self, action: #selector(continueAsGuestTapped), for: .touchUpInside)
        return button
    }()
    
    @objc private func continueAsGuestTapped() {
        AuthService.shared.enterGuestMode()
        let storyboard = UIStoryboard(name: "Main", bundle: nil)
        let tabBarVC = storyboard.instantiateViewController(withIdentifier: "MainTabBarController") as? UITabBarController
        
        tabBarVC?.modalPresentationStyle = .fullScreen
        if let vc = tabBarVC {
            self.present(vc, animated: true)
        }
    }
    
    @IBAction func togglePasswordVisibility(_ sender: UIButton) {
        passwordTextField.isSecureTextEntry.toggle()
        let imageName = passwordTextField.isSecureTextEntry ? "eye.slash" : "eye"
        eyeButton.setImage(UIImage(systemName: imageName), for: .normal)
    }
    
    @IBAction func signUpTapped(_ sender: UIButton) {
        let storyboard = UIStoryboard(name: "Main", bundle: nil)
        let signUpVC = storyboard.instantiateViewController(withIdentifier: "SignUpPage")
        signUpVC.modalPresentationStyle = .fullScreen
        present(signUpVC, animated: true)
    }

    @IBAction func loginTapped(_ sender: UIButton) {
        view.endEditing(true)
        
        let email = emailTextField.text ?? ""
        let password = passwordTextField.text ?? ""

        guard !email.isEmpty, !password.isEmpty else {
            showAlert(message: "Please enter both email and password")
            return
        }
        
        sender.isEnabled = false
        let originalTitle = sender.title(for: .normal)
        sender.setTitle("Signing in...", for: .normal)
        self.showLinearLoader()

        AuthService.shared.signIn(email: email, password: password) { [weak self] result in
            DispatchQueue.main.async {
                switch result {
                case .success(let authUser):
                    Task {
                        do {
                            async let profileFetch = DataService.shared.fetchUserProfile(userId: authUser.id)
                            async let projectsClaim = DataService.shared.claimOrphanedProjects(for: authUser.id)
                            
                            let user = try await profileFetch
                            _ = try? await projectsClaim
                            
                            await MainActor.run {
                                self?.hideLinearLoader()
                                Datafunctions.shared.setCurrentUser(user)
                                DataService.shared.clearAllCaches()
                                
                                let storyboard = UIStoryboard(name: "Main", bundle: nil)
                                let tabBarVC = storyboard.instantiateViewController(withIdentifier: "MainTabBarController")
                                tabBarVC.modalPresentationStyle = .fullScreen
                                self?.present(tabBarVC, animated: true)
                            }
                        } catch {
                            await MainActor.run {
                                self?.hideLinearLoader()
                                sender.isEnabled = true
                                sender.setTitle(originalTitle, for: .normal)
                                
                                // Specific handling for deleted accounts (Auth OK, but no public.users profile)
                                let nsError = error as NSError
                                if nsError.domain == "DataService" && nsError.code == 404 {
                                    // 1. SILENT GHOST CLEARING: Use the active (but profile-less) session to nuke the auth record
                                    Task {
                                        try? await AuthService.shared.deleteUserPermanently()
                                        
                                        await AuthService.shared.signOut { _ in }
                                        
                                        await MainActor.run {
                                            let alert = UIAlertController(
                                                title: "Account Not Found",
                                                message: "No account found with this email. Would you like to create a new one?",
                                                preferredStyle: .alert
                                            )
                                            alert.addAction(UIAlertAction(title: "Create Account", style: .default) { [weak self] _ in
                                                self?.signUpTapped(UIButton())
                                            })
                                            alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
                                            self?.present(alert, animated: true)
                                        }
                                    }
                                } else {
                                    self?.showAlert(message: "Failed to load user profile: \(error.localizedDescription)")
                                }
                            }
                        }
                    }
                case .failure(let error):
                    self?.hideLinearLoader()
                    sender.isEnabled = true
                    sender.setTitle(originalTitle, for: .normal)
                    
                    let errorMessage = error.localizedDescription
                    if errorMessage.contains("Invalid login credentials") || errorMessage.contains("not found") {
                        Task {
                            let exists = await DataService.shared.userProfileExists(email: email)
                            await MainActor.run {
                                if exists {
                                    // Account exists, so it must be a wrong password
                                    self?.showAlert(message: "Incorrect password. Please try again or reset your password.")
                                } else {
                                    // Account truly doesn't exist
                                    let alert = UIAlertController(
                                        title: "Account Not Found",
                                        message: "We couldn't find an account with that email. Would you like to create a new one?",
                                        preferredStyle: .alert
                                    )
                                    alert.addAction(UIAlertAction(title: "Create Account", style: .default) { [weak self] _ in
                                        self?.signUpTapped(UIButton())
                                    })
                                    alert.addAction(UIAlertAction(title: "Try Again", style: .cancel))
                                    self?.present(alert, animated: true)
                                }
                            }
                        }
                    } else {
                        self?.showAlert(message: "Sign In failed: \(errorMessage)")
                    }
                }
            }
        }
    }

    private func showAlert(message: String) {
        let alert = UIAlertController(title: "Alert", message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        present(alert, animated: true)
    }

    private func setupCardView() {
        cardView.layer.shadowColor = UIColor.black.cgColor
        cardView.layer.shadowOpacity = 0.08
        cardView.layer.shadowRadius = 12
        cardView.layer.shadowOffset = CGSize(width: 0, height: 6)
    }

    private func setupTextFields() {
        let fields = [emailTextField, passwordTextField]
        for field in fields {
            field?.layer.cornerRadius = 15
            field?.layer.masksToBounds = true
        }
        emailTextField.keyboardType = .emailAddress
        emailTextField.autocapitalizationType = .none
        emailTextField.autocorrectionType = .no
        emailTextField.textContentType = .username
        passwordTextField.textContentType = .password
    }
    
    @IBAction func unwindToLogin(_ segue: UIStoryboardSegue) {}

    private func setupKeyboardDismiss() {
        let tapGesture = UITapGestureRecognizer(target: self, action: #selector(dismissKeyboard))
        tapGesture.cancelsTouchesInView = false
        tapGesture.delegate = self
        view.addGestureRecognizer(tapGesture)
    }

    private func setupKeyboardObservers() {
        NotificationCenter.default.addObserver(self, selector: #selector(keyboardWillShow), name: UIResponder.keyboardWillShowNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(keyboardWillHide), name: UIResponder.keyboardWillHideNotification, object: nil)
    }

    @objc private func keyboardWillShow(notification: NSNotification) {
        guard let userInfo = notification.userInfo,
              let keyboardFrame = userInfo[UIResponder.keyboardFrameEndUserInfoKey] as? NSValue,
              let scrollView = scrollView else { return }
        let keyboardHeight = keyboardFrame.cgRectValue.height
        let contentInset = UIEdgeInsets(top: 0, left: 0, bottom: keyboardHeight, right: 0)
        scrollView.contentInset = contentInset
        scrollView.scrollIndicatorInsets = contentInset
        let buttonRect = cardView.convert(loginButton.frame, to: scrollView)
        scrollView.scrollRectToVisible(buttonRect.insetBy(dx: 0, dy: -20), animated: true)
    }

    @objc private func keyboardWillHide(notification: NSNotification) {
        scrollView?.contentInset = .zero
        scrollView?.scrollIndicatorInsets = .zero
        scrollView?.setContentOffset(.zero, animated: true)
    }

    @objc private func dismissKeyboard() {
        view.endEditing(true)
    }

    func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
        // Traverse up the view hierarchy to see if we're touching a button or its subviews
        var currentView = touch.view
        while currentView != nil {
            if currentView is UIButton {
                return false // Don't let the dismiss-keyboard gesture intercept button taps
            }
            currentView = currentView?.superview
        }
        return true
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
    }
}
