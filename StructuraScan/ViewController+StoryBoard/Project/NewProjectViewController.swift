//  NewProjectViewController.swift
//  StructuraScan
//
//  Created by Anmol Mehta on 03/12/25.
//

import UIKit
import Supabase

class NewProjectViewController: UIViewController,
                                UIImagePickerControllerDelegate,
                                UINavigationControllerDelegate,
                                UITextViewDelegate,
                                UITextFieldDelegate {
    @IBOutlet var projectTextField: UITextField!
    @IBOutlet var locationTextField: UITextField!
    @IBOutlet var descriptionTextView: UITextView!
    
    @IBOutlet weak var projectImageView: UIImageView!
    
    // Two states
    @IBOutlet weak var installedView: UIView!
    @IBOutlet weak var uninstalledView: UIView!
    // MARK: - Properties
    private var selectedImageData: Data?
    private let imagePicker = UIImagePickerController()
    
    // MARK: - Lifecycle
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        
        if AuthService.shared.isGuestUser {
            DispatchQueue.main.async { [weak self] in
                self?.dismiss(animated: false)
                if let pvc = self?.presentingViewController {
                    GuestAccessManager.shared.showGuestAccessAlert(on: pvc)
                }
            }
            return
        }
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        
        imagePicker.delegate = self
        descriptionTextView.delegate = self
        projectTextField.delegate = self
        locationTextField.delegate = self
        
        setupUI()
        setupPlaceholder()
        setupKeyboardDismiss()
        setupButtonAnimations(in: view)
    }
    
    // MARK: - UI Setup
    private func setupUI() {
        
        [projectTextField, locationTextField].forEach {
            $0?.layer.cornerRadius = 12
            $0?.layer.borderWidth = 1
            $0?.layer.borderColor = UIColor.systemGray5.cgColor
            $0?.backgroundColor = .systemBackground
            $0?.autocapitalizationType = .words // Capitalize first letter of each word
            
            // Add left padding
            let paddingView = UIView(frame: CGRect(x: 0, y: 0, width: 12, height: 45))
            $0?.leftView = paddingView
            $0?.leftViewMode = .always
        }

        descriptionTextView.layer.cornerRadius = 12
        descriptionTextView.layer.borderWidth = 1
        descriptionTextView.layer.borderColor = UIColor.systemGray5.cgColor
        descriptionTextView.backgroundColor = .systemBackground
        descriptionTextView.textContainerInset = UIEdgeInsets(top: 12, left: 8, bottom: 12, right: 8)
        
        projectImageView.layer.cornerRadius = 16
        projectImageView.clipsToBounds = true
        projectImageView.contentMode = .scaleAspectFill
        
        // Style uninstalledView border
        uninstalledView.layer.borderColor = UIColor.systemGray4.cgColor
        uninstalledView.layer.borderWidth = 1
        uninstalledView.layer.cornerRadius = 16
    }
    
    private func setupPlaceholder() {
        descriptionTextView.text = "Brief description of the project..."
        descriptionTextView.textColor = .lightGray
    }
    
    // MARK: - View Toggle
    private func showInstalledView() {
        installedView.isHidden = false
        uninstalledView.isHidden = true
    }
    
    private func showUninstalledView() {
        installedView.isHidden = true
        uninstalledView.isHidden = false
    }
    
    // MARK: - Actions
    @IBAction func cameraTapped(_ sender: UIButton) {
        guard UIImagePickerController.isSourceTypeAvailable(.camera) else {
            showAlert("Camera not available")
            return
        }
        imagePicker.sourceType = .camera
        present(imagePicker, animated: true)
        
    }

    @IBAction func uploadTapped(_ sender: UIButton) {
        imagePicker.sourceType = .photoLibrary
        present(imagePicker, animated: true)
    }
    
    @IBAction func cancelTapped(_ sender: UIButton) {
        view.endEditing(true)

            // If presented modally
            if presentingViewController != nil {
                dismiss(animated: true)
            }
            // If pushed in navigation stack
            else if navigationController != nil {
                navigationController?.popViewController(animated: true)
            }
    }
    
    @IBAction func saveTapped(_ sender: UIButton) {
        // Guest Mode Restriction
        if AuthService.shared.isGuestUser {
            GuestAccessManager.shared.showGuestAccessAlert(on: self)
            return
        }
        
        let name = projectTextField.text ?? ""
        let location = locationTextField.text ?? ""
        let description = descriptionTextView.textColor == .lightGray ? "" : (descriptionTextView.text ?? "")

        // Validation
        let validation = Datafunctions.shared.validateProjectData(
            name: name,
            location: location
        )

        guard validation.isValid else {
            showAlert(validation.errorMessage ?? "Invalid input")
            return
        }

        // Disable buttons to prevent multiple taps and dismissal
        sender.isEnabled = false
        self.navigationItem.leftBarButtonItem?.isEnabled = false
        self.isModalInPresentation = true
        self.showLinearLoader()
        
        Task {
            do {
                // 1. Get current user ID from Supabase
                guard let userID = try? await AuthService.shared.getCurrentUser().id else {
                    await MainActor.run {
                        self.hideLinearLoader()
                        self.isModalInPresentation = false
                        self.showAlert("User not authenticated")
                        sender.isEnabled = true
                        self.navigationItem.leftBarButtonItem?.isEnabled = true
                    }
                    return
                }

                // 2. Upload image if selected
                var finalImageUrl: String? = nil
                if let imageData = selectedImageData {
                    finalImageUrl = try await StorageService.shared.uploadImage(imageData, bucket: "images")
                }

                // 3. Create Project object
                let newProject = Project(
                    userID: userID,
                    name: name,
                    location: location,
                    description: description,
                    status: .active,
                    imageUrl: finalImageUrl,
                    startDate: Date(),
                    expectedCompletionDate: Calendar.current.date(byAdding: .month, value: 6, to: Date()) ?? Date(),
                    projectManager: Datafunctions.shared.currentUser?.firstName ?? "User"
                )

                // 4. Save to Supabase
                _ = try await DataService.shared.createProject(project: newProject)

                // 5. Update stats and trigger UI reload
                await Datafunctions.shared.updateUserStatistics()
                
                await MainActor.run {
                    self.hideLinearLoader()
                    self.isModalInPresentation = false
                    // Trigger real-time reload on other tabs
                    NotificationCenter.default.post(name: NSNotification.Name("DataDidChange"), object: nil)
                    
                    self.dismiss(animated: true)
                }
            } catch {
                print("DEBUG: [CreateProject] Error: \(error)")
                await MainActor.run {
                    self.hideLinearLoader()
                    self.isModalInPresentation = false
                    self.showAlert("Failed to save project:\n\(String(describing: error))")
                    sender.isEnabled = true
                    self.navigationItem.leftBarButtonItem?.isEnabled = true
                }
            }
        }
    }
    
   

    // MARK: - Helper
    private func showAlert(_ message: String) {
        let alert = UIAlertController(title: "Error",
                                      message: message,
                                      preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        present(alert, animated: true)
    }
    
    private func setupKeyboardDismiss() {
        let tapGesture = UITapGestureRecognizer(
            target: self,
            action: #selector(dismissKeyboard)
        )
        tapGesture.cancelsTouchesInView = false
        view.addGestureRecognizer(tapGesture)
    }

    @objc private func dismissKeyboard() {
        view.endEditing(true)
    }
    
    
}

extension NewProjectViewController {

    func imagePickerController(_ picker: UIImagePickerController,
                               didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey : Any]) {

        if let image = info[.originalImage] as? UIImage {

            // Show image
            projectImageView.image = image

            // Convert to Data (for saving)
            selectedImageData = image.jpegData(compressionQuality: 0.8)

            // Toggle views
            showInstalledView()
        }

        picker.dismiss(animated: true)
    }

    func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
        picker.dismiss(animated: true)
    }
    
    // MARK: - UITextViewDelegate
    func textViewDidBeginEditing(_ textView: UITextView) {
        if textView.textColor == .lightGray {
            textView.text = nil
            textView.textColor = .label
        }
        animateFocus(view: textView, isFocused: true)
    }
    
    func textViewDidEndEditing(_ textView: UITextView) {
        if textView.text.isEmpty {
            setupPlaceholder()
        }
        animateFocus(view: textView, isFocused: false)
    }
    
    // MARK: - UITextFieldDelegate
    func textFieldDidBeginEditing(_ textField: UITextField) {
        animateFocus(view: textField, isFocused: true)
    }
    
    func textFieldDidEndEditing(_ textField: UITextField) {
        animateFocus(view: textField, isFocused: false)
    }
    
    // MARK: - Interactive Animations
    private func animateFocus(view: UIView, isFocused: Bool) {
        UIView.animate(withDuration: 0.3, delay: 0, options: .curveEaseInOut) {
            if isFocused {
                view.layer.borderColor = UIColor.systemOrange.cgColor
                view.layer.borderWidth = 1.5
                view.layer.shadowColor = UIColor.systemOrange.cgColor
                view.layer.shadowRadius = 4
                view.layer.shadowOpacity = 0.2
                view.layer.shadowOffset = CGSize(width: 0, height: 2)
            } else {
                view.layer.borderColor = UIColor.systemGray5.cgColor
                view.layer.borderWidth = 1.0
                view.layer.shadowOpacity = 0
            }
        }
    }
    
    private func setupButtonAnimations(in targetView: UIView) {
        for subview in targetView.subviews {
            if let button = subview as? UIButton {
                button.addTarget(self, action: #selector(buttonTouchDown(_:)), for: [.touchDown, .touchDragEnter])
                button.addTarget(self, action: #selector(buttonTouchUp(_:)), for: [.touchUpInside, .touchDragExit, .touchCancel])
            } else {
                setupButtonAnimations(in: subview)
            }
        }
    }
    
    @objc private func buttonTouchDown(_ sender: UIButton) {
        UIView.animate(withDuration: 0.1, delay: 0, options: .curveEaseOut, animations: {
            sender.transform = CGAffineTransform(scaleX: 0.95, y: 0.95)
            sender.alpha = 0.8
        })
    }
    
    @objc private func buttonTouchUp(_ sender: UIButton) {
        UIView.animate(withDuration: 0.4, delay: 0, usingSpringWithDamping: 0.5, initialSpringVelocity: 3, options: .curveEaseInOut, animations: {
            sender.transform = .identity
            sender.alpha = 1.0
        })
    }
}
