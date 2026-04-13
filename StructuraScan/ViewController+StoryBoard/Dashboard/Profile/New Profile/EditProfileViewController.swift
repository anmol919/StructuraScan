//
//  EditProfileViewController.swift
//  StructuraScan
//
//  Created by Anmol Mehta on 18/02/26.
//

import UIKit

extension UITextField {
    func setLeftPaddingPoints(_ amount: CGFloat) {
        let paddingView = UIView(frame: CGRect(
            x: 0,
            y: 0,
            width: amount,
            height: self.frame.size.height
        ))
        self.leftView = paddingView
        self.leftViewMode = .always
    }
}
protocol EditProfileDelegate: AnyObject {
    func profileDidUpdate()
}

class EditProfileViewController: UIViewController,
                                   UIImagePickerControllerDelegate,
                                   UINavigationControllerDelegate,
                                   UITextFieldDelegate {

    // MARK: - IBOutlets
    
    @IBOutlet weak var profileImageView: UIImageView!
    @IBOutlet weak var changeImageButton: UIButton!
    @IBOutlet weak var fullNameTextField: UITextField!
    @IBOutlet weak var phoneNumberTextField: UITextField!
    @IBOutlet weak var emailTextField: UITextField!

    // MARK: - Properties
    
    weak var delegate: EditProfileDelegate?
    
    private var profileImage: UIImage?

    // Location fields removed for UI update
    
    // MARK: - Lifecycle
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        setupNavigationBar()
        setupUI()
        setupKeyboardDismissal()
        loadUserData()
    }

    private lazy var contentWrapperView: UIView = {
        let view = UIView()
        view.translatesAutoresizingMaskIntoConstraints = false
        return view
    }()

    private let nameTitleLabel: UILabel = {
        let lbl = UILabel()
        lbl.text = "Full Name"
        lbl.font = UIFont.systemFont(ofSize: 14, weight: .medium)
        lbl.textColor = .secondaryLabel
        lbl.translatesAutoresizingMaskIntoConstraints = false
        return lbl
    }()

    private let phoneTitleLabel: UILabel = {
        let lbl = UILabel()
        lbl.text = "Phone Number"
        lbl.font = UIFont.systemFont(ofSize: 14, weight: .medium)
        lbl.textColor = .secondaryLabel
        lbl.translatesAutoresizingMaskIntoConstraints = false
        return lbl
    }()

    private let emailTitleLabel: UILabel = {
        let lbl = UILabel()
        lbl.text = "Email"
        lbl.font = UIFont.systemFont(ofSize: 14, weight: .medium)
        lbl.textColor = .secondaryLabel
        lbl.translatesAutoresizingMaskIntoConstraints = false
        return lbl
    }()
    
    // MARK: - Setup UI
    
    private func setupUI() {
        view.backgroundColor = .systemBackground
        
        // 1. Clear ALL existing storyboard subviews to prevent overlaps
        view.subviews.forEach { $0.removeFromSuperview() }
        
        // 2. Move all storyboard elements into the programmatic wrapper
        view.addSubview(contentWrapperView)
        NSLayoutConstraint.activate([
            contentWrapperView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            contentWrapperView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            contentWrapperView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            contentWrapperView.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])
        
        // Reparent from storyboard view to our wrapper
        [profileImageView, changeImageButton, fullNameTextField, phoneNumberTextField, emailTextField].forEach {
            $0?.removeFromSuperview()
        }
        
        // 2. Configure Individual Styles
        profileImageView.layer.cornerRadius = 75 // Half of 150
        profileImageView.clipsToBounds = true
        profileImageView.contentMode = .scaleAspectFill
        profileImageView.layer.borderWidth = 2
        profileImageView.layer.borderColor = UIColor.systemGray5.cgColor
        
        let fields = [fullNameTextField, phoneNumberTextField, emailTextField]
        fields.forEach {
            $0?.borderStyle = .none
            $0?.layer.cornerRadius = 12
            $0?.layer.borderWidth = 1
            $0?.layer.borderColor = UIColor.systemGray4.cgColor
            $0?.backgroundColor = .secondarySystemBackground
            $0?.setLeftPaddingPoints(16)
        }
        
        fullNameTextField.autocapitalizationType = .words
        phoneNumberTextField.keyboardType = .phonePad
        
        emailTextField.isUserInteractionEnabled = false
        emailTextField.textColor = .secondaryLabel
        emailTextField.backgroundColor = UIColor.systemGray6
        
        // 3. Construct the Layout using Stacks
        profileImageView.isUserInteractionEnabled = true
        let imageTap = UITapGestureRecognizer(target: self, action: #selector(changeImageTapped(_:)))
        profileImageView.addGestureRecognizer(imageTap)
        
        // Add overlay to image if desired
        setupImageOverlay()
        let formStack = UIStackView()
        formStack.axis = .vertical
        formStack.spacing = 20
        formStack.translatesAutoresizingMaskIntoConstraints = false
        
        // Add sections (Label + TextField)
        let sections: [(UILabel, UITextField?)] = [
            (nameTitleLabel, fullNameTextField),
            (phoneTitleLabel, phoneNumberTextField),
            (emailTitleLabel, emailTextField)
        ]
        
        sections.forEach { (label, textField) in
            let stack = UIStackView(arrangedSubviews: [label])
            stack.axis = .vertical
            stack.spacing = 8
            if let tf = textField { stack.addArrangedSubview(tf) }
            formStack.addArrangedSubview(stack)
            
            // Set explicit height for text fields
            textField?.heightAnchor.constraint(equalToConstant: 50).isActive = true
        }
        
        let mainStack = UIStackView(arrangedSubviews: [profileImageView, formStack])
        mainStack.axis = .vertical
        mainStack.spacing = 30
        mainStack.alignment = .center
        mainStack.translatesAutoresizingMaskIntoConstraints = false
        
        changeImageButton?.isHidden = true // Hide button in favor of image interaction
        
        contentWrapperView.addSubview(mainStack)
        
        // 4. Final Constraints
        NSLayoutConstraint.activate([
            mainStack.topAnchor.constraint(equalTo: contentWrapperView.topAnchor, constant: 40),
            mainStack.leadingAnchor.constraint(equalTo: contentWrapperView.leadingAnchor, constant: 24),
            mainStack.trailingAnchor.constraint(equalTo: contentWrapperView.trailingAnchor, constant: -24),
            mainStack.bottomAnchor.constraint(lessThanOrEqualTo: contentWrapperView.bottomAnchor, constant: -40),
            
            profileImageView.widthAnchor.constraint(equalToConstant: 150),
            profileImageView.heightAnchor.constraint(equalToConstant: 150),
            
            formStack.widthAnchor.constraint(equalTo: mainStack.widthAnchor)
        ])
    }

    private func setupImageOverlay() {
        let overlay = UIView()
        overlay.backgroundColor = UIColor.black.withAlphaComponent(0.4)
        overlay.translatesAutoresizingMaskIntoConstraints = false
        
        // Ensure overlay is clipped to the circle
        overlay.clipsToBounds = true
        
        let label = UILabel()
        label.text = "Edit"
        label.textColor = .white
        label.font = .systemFont(ofSize: 12, weight: .bold)
        label.translatesAutoresizingMaskIntoConstraints = false
        
        overlay.addSubview(label)
        profileImageView.addSubview(overlay)
        
        NSLayoutConstraint.activate([
            overlay.leadingAnchor.constraint(equalTo: profileImageView.leadingAnchor),
            overlay.trailingAnchor.constraint(equalTo: profileImageView.trailingAnchor),
            overlay.bottomAnchor.constraint(equalTo: profileImageView.bottomAnchor),
            overlay.heightAnchor.constraint(equalToConstant: 35),
            
            label.centerXAnchor.constraint(equalTo: overlay.centerXAnchor),
            label.centerYAnchor.constraint(equalTo: overlay.centerYAnchor)
        ])
    }
    
    private func setupKeyboardDismissal() {
        // Set delegates
        fullNameTextField.delegate = self
        phoneNumberTextField.delegate = self
        emailTextField.delegate = self
        
        // Tap gesture to dismiss
        let tap = UITapGestureRecognizer(target: self, action: #selector(dismissKeyboard))
        view.addGestureRecognizer(tap)
    }
    
    @objc private func dismissKeyboard() {
        view.endEditing(true)
    }
    
    // MARK: - UITextFieldDelegate
    
    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        textField.resignFirstResponder()
        return true
    }

    // MARK: - Navigation Bar
    
    private func setupNavigationBar() {
        
        title = "Edit Profile"
        
        navigationItem.leftBarButtonItem = UIBarButtonItem(
            image: UIImage(systemName: "xmark"),
            style: .plain,
            target: self,
            action: #selector(closeTapped)
        )
        
        let saveBtn = UIBarButtonItem(
            title: "Save",
            style: .done,
            target: self,
            action: #selector(saveTapped)
        )
        saveBtn.tintColor = UIColor(red: 0.87, green: 0.30, blue: 0.08, alpha: 1.0)
        saveBtn.setTitleTextAttributes([.font: UIFont.boldSystemFont(ofSize: 17)], for: .normal)
        saveBtn.setTitleTextAttributes([.font: UIFont.boldSystemFont(ofSize: 17)], for: .highlighted)
        navigationItem.rightBarButtonItem = saveBtn
    }
    
    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        if contentWrapperView.superview == self.view {
            embedInScrollView(targetView: contentWrapperView)
        }
    }

    // MARK: - Load Data
    
    private func loadUserData() {
        
        guard let profile = Datafunctions.shared.getCurrentUserProfile() else {
            return
        }
        
        fullNameTextField.text = profile.fullName
        phoneNumberTextField.text = profile.phoneNumber
        emailTextField.text = profile.email
        
        if let url = profile.profileImageUrl {
            profileImageView.loadImage(from: url, placeholder: UIImage(systemName: "person.circle.fill"))
            profileImageView.tintColor = .systemGray
        } else {
            profileImageView.image = UIImage(systemName: "person.circle.fill")
            profileImageView.tintColor = .systemGray
        }
    }

    // MARK: - Button Actions
    
    @objc private func closeTapped() {
        dismiss(animated: true)
    }

    @objc private func saveTapped() {
        
        let fullName = fullNameTextField.text ?? ""
        let phone = phoneNumberTextField.text ?? ""
        let email = emailTextField.text ?? ""
        
        let profile = Datafunctions.shared.getCurrentUserProfile()
        let currentUrl = profile?.profileImageUrl
        
        // Show loading state
        navigationItem.rightBarButtonItem?.isEnabled = false
        navigationItem.leftBarButtonItem?.isEnabled = false
        self.isModalInPresentation = true
        changeImageButton?.isEnabled = false
        self.showLinearLoader()
        
        Task {
            do {
                let success = try await Datafunctions.shared.updateUserProfileAsync(
                    fullName: fullName,
                    jobTitle: profile?.jobTitle ?? "",
                    company: profile?.company ?? "",
                    email: email,
                    phoneNumber: phone,
                    location: profile?.location ?? "Unknown",
                    bio: profile?.bio,
                    profileImage: self.profileImage,
                    currentImageUrl: currentUrl
                )
                
                await MainActor.run {
                    self.hideLinearLoader()
                    self.isModalInPresentation = false
                    self.navigationItem.rightBarButtonItem?.isEnabled = true
                    self.navigationItem.leftBarButtonItem?.isEnabled = true
                    self.changeImageButton?.isEnabled = true
                    
                    if success {
                        self.delegate?.profileDidUpdate()
                        self.dismiss(animated: true)
                    } else {
                        self.showAlert("Failed to save profile. Please try again.")
                    }
                }
            } catch {
                await MainActor.run {
                    self.hideLinearLoader()
                    self.isModalInPresentation = false
                    self.navigationItem.rightBarButtonItem?.isEnabled = true
                    self.navigationItem.leftBarButtonItem?.isEnabled = true
                    self.changeImageButton?.isEnabled = true
                    self.showAlert("Error saving profile: \(error.localizedDescription)")
                }
            }
        }
    }

    // MARK: - Change Image
    
    @objc @IBAction func changeImageTapped(_ sender: Any) {
        showImagePicker()
    }

    private func showImagePicker() {
        
        let alert = UIAlertController(
            title: "Select Image",
            message: nil,
            preferredStyle: .actionSheet
        )
        
        alert.addAction(UIAlertAction(title: "Camera", style: .default) { _ in
            self.openCamera()
        })
        
        alert.addAction(UIAlertAction(title: "Photo Library", style: .default) { _ in
            self.openGallery()
        })
        
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        
        present(alert, animated: true)
    }

    private func openCamera() {
        
        guard UIImagePickerController.isSourceTypeAvailable(.camera) else {
            showAlert("Camera not available")
            return
        }
        
        let picker = UIImagePickerController()
        picker.delegate = self
        picker.sourceType = .camera
        picker.allowsEditing = true
        present(picker, animated: true)
    }

    private func openGallery() {
        
        let picker = UIImagePickerController()
        picker.delegate = self
        picker.sourceType = .photoLibrary
        picker.allowsEditing = true
        present(picker, animated: true)
    }

    private func showAlert(_ message: String) {
        let alert = UIAlertController(
            title: nil,
            message: message,
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        present(alert, animated: true)
    }

    // MARK: - Image Picker Delegate
    
    func imagePickerController(_ picker: UIImagePickerController,
                               didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey : Any]) {
        
        if let editedImage = info[.editedImage] as? UIImage {
            profileImage = editedImage
        } else if let originalImage = info[.originalImage] as? UIImage {
            profileImage = originalImage
        }
        
        profileImageView.image = profileImage
        picker.dismiss(animated: true)
    }

    func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
        picker.dismiss(animated: true)
    }
}
