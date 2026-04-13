//
//  SignUpTableViewController.swift
//  StructuraScan
//
//  Created by AARYUSHI on 07/12/25.
//


import UIKit

class SignUpTableViewController: UITableViewController {

    override func viewDidLoad() {
        super.viewDidLoad()

//        tableView.separatorStyle = .none
        tableView.showsVerticalScrollIndicator = false

        // You can still set this, but it won't matter if heightForRowAt returns a fixed value
        tableView.estimatedRowHeight = 1000
        tableView.rowHeight = UITableView.automaticDimension
        navigationItem.hidesBackButton = true
        navigationController?.interactivePopGestureRecognizer?.isEnabled = false
    }

    override func numberOfSections(in tableView: UITableView) -> Int {
        return 1
    }

    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return 1
    }

    override func tableView(_ tableView: UITableView,
                            cellForRowAt indexPath: IndexPath) -> UITableViewCell {

        let cell = tableView.dequeueReusableCell(withIdentifier: "SignUpCell", for: indexPath) as! SignUpTableViewCell
        
        cell.onTermsTapped = { [weak self] in
            let termsText = """
            TERMS OF SERVICE
            
            1. Acceptance of Terms
            By accessing or using StructuraScan, you agree to be bound by these Terms.
            
            2. User Responsibilities
            You are responsible for maintaining the security of your account and the accuracy of the data you input.
            
            3. Data Privacy
            Your data is stored securely. We do not sell your personal information.
            
            4. Limitation of Liability
            StructuraScan is an AI-assisted tool and should not completely replace professional engineering judgment. We are not liable for decisions made solely based on the insights provided by this application.
            """
            
            let vc = PolicyViewController(title: "Terms of Service", text: termsText)
            self?.present(vc, animated: true)
        }
        
        cell.onPrivacyTapped = { [weak self] in
            let privacyText = """
            PRIVACY POLICY
            
            1. Information We Collect
            We collect information you provide directly to us: names, phone numbers, emails, and the project defect images you upload.
            
            2. How We Use Information
            We use this information to provide, maintain, and improve our services, including training our non-identifiable defect-detection models.
            
            3. Data Security
            We implement appropriate technical and organizational measures to protect your personal data against unauthorized or unlawful processing.
            """
            
            let vc = PolicyViewController(title: "Privacy Policy", text: privacyText)
            self?.present(vc, animated: true)
        }

        cell.onSignupSuccess = { [weak self] user in
            guard let self = self else { return }
            let storyboard = UIStoryboard(name: "Main", bundle: nil)
            let tabVC = storyboard.instantiateViewController(withIdentifier: "MainTabBarController")
            tabVC.modalPresentationStyle = .fullScreen
            self.present(tabVC, animated: true)
        }
        
        // Navigate back to Sign In from "already registered" alert
        cell.onNavigateToSignIn = { [weak self] in
            self?.navigationController?.popViewController(animated: true)
        }
        
        return cell
    }

    // MARK: - FIXED HEIGHT FOR THE CELL
    override func tableView(_ tableView: UITableView,
                            heightForRowAt indexPath: IndexPath) -> CGFloat {

        return 1000   // change this height as you want
    }
}
