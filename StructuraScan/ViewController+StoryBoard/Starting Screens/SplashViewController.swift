//
//  SplashViewController.swift
//  StructuraScan
//

import UIKit

class SplashViewController: UIViewController {

    // MARK: - UI Elements

    // White rounded-rect badge that holds the app icon
    private let iconBadgeView: UIView = {
        let v = UIView()
        v.translatesAutoresizingMaskIntoConstraints = false
        v.backgroundColor = .white
        v.layer.cornerRadius = 28
        // Softer shadow for light background
        v.layer.shadowColor = UIColor.black.cgColor
        v.layer.shadowOpacity = 0.15
        v.layer.shadowRadius = 12
        v.layer.shadowOffset = CGSize(width: 0, height: 6)
        return v
    }()

    private let logoImageView: UIImageView = {
        let iv = UIImageView()
        iv.translatesAutoresizingMaskIntoConstraints = false
        iv.contentMode = .scaleAspectFill
        iv.layer.cornerRadius = 24   // slightly smaller than badge corner to inset
        iv.clipsToBounds = true
        // Load the app icon at runtime from the bundle
        if let icons = Bundle.main.infoDictionary?["CFBundleIcons"] as? [String: Any],
           let primary = icons["CFBundlePrimaryIcon"] as? [String: Any],
           let files = primary["CFBundleIconFiles"] as? [String],
           let name = files.last {
            iv.image = UIImage(named: name)
        } else {
            // Fallback: load directly by known asset name
            iv.image = UIImage(named: "AppIcon") ?? UIImage(named: "Icon-iOS-Default-1024x1024@1x")
        }
        return iv
    }()

    private let appNameLabel: UILabel = {
        let lbl = UILabel()
        lbl.translatesAutoresizingMaskIntoConstraints = false
        lbl.text = "StructuraScan"
        lbl.font = UIFont.systemFont(ofSize: 32, weight: .bold)
        lbl.textColor = UIColor(white: 0.15, alpha: 1.0) // Dark gray for light bg
        lbl.textAlignment = .center
        lbl.alpha = 0
        return lbl
    }()

    private let taglineLabel: UILabel = {
        let lbl = UILabel()
        lbl.translatesAutoresizingMaskIntoConstraints = false
        lbl.text = "AI-Powered Structural Inspection"
        lbl.font = UIFont.systemFont(ofSize: 14, weight: .medium)
        lbl.textColor = UIColor.gray
        lbl.textAlignment = .center
        lbl.alpha = 0
        return lbl
    }()

    private let progressBar: UIView = {
        let v = UIView()
        v.translatesAutoresizingMaskIntoConstraints = false
        v.backgroundColor = UIColor.systemGray5
        v.layer.cornerRadius = 2
        return v
    }()

    private let progressFill: UIView = {
        let v = UIView()
        v.translatesAutoresizingMaskIntoConstraints = false
        v.backgroundColor = UIColor(red: 222/255, green: 77/255, blue: 20/255, alpha: 1) // Brand orange
        v.layer.cornerRadius = 2
        return v
    }()

    private var progressFillWidthConstraint: NSLayoutConstraint?
    private var progressBarWidthConstraint: NSLayoutConstraint?

    // Completion callback when animation finishes
    var onAnimationComplete: (() -> Void)?

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        setupBackground()
        setupLayout()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        runEntranceAnimation()
    }

    // MARK: - Background

    private func setupBackground() {
        // App's signature light peach background color
        view.backgroundColor = UIColor(red: 0.97, green: 0.93, blue: 0.91, alpha: 1.0)
    }

    // MARK: - Layout

    private func setupLayout() {
        view.addSubview(iconBadgeView)
        iconBadgeView.addSubview(logoImageView)
        view.addSubview(appNameLabel)
        view.addSubview(taglineLabel)
        view.addSubview(progressBar)
        progressBar.addSubview(progressFill)

        let progressBarW = NSLayoutConstraint(item: progressBar, attribute: .width, relatedBy: .equal,
                                              toItem: view, attribute: .width, multiplier: 0.5, constant: 0)
        progressBarWidthConstraint = progressBarW

        let progressFillW = progressFill.widthAnchor.constraint(equalToConstant: 0)
        progressFillWidthConstraint = progressFillW

        NSLayoutConstraint.activate([
            // Icon badge — centered, above mid
            iconBadgeView.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            iconBadgeView.centerYAnchor.constraint(equalTo: view.centerYAnchor, constant: -70),
            iconBadgeView.widthAnchor.constraint(equalToConstant: 120),
            iconBadgeView.heightAnchor.constraint(equalToConstant: 120),

            // App icon image fills the badge
            logoImageView.topAnchor.constraint(equalTo: iconBadgeView.topAnchor),
            logoImageView.leadingAnchor.constraint(equalTo: iconBadgeView.leadingAnchor),
            logoImageView.trailingAnchor.constraint(equalTo: iconBadgeView.trailingAnchor),
            logoImageView.bottomAnchor.constraint(equalTo: iconBadgeView.bottomAnchor),

            // App name
            appNameLabel.topAnchor.constraint(equalTo: iconBadgeView.bottomAnchor, constant: 28),
            appNameLabel.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            appNameLabel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 20),
            appNameLabel.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -20),

            // Tagline
            taglineLabel.topAnchor.constraint(equalTo: appNameLabel.bottomAnchor, constant: 8),
            taglineLabel.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            taglineLabel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 20),
            taglineLabel.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -20),

            // Progress bar
            progressBarW,
            progressBar.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            progressBar.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -50),
            progressBar.heightAnchor.constraint(equalToConstant: 4),

            // Progress fill
            progressFill.leadingAnchor.constraint(equalTo: progressBar.leadingAnchor),
            progressFill.topAnchor.constraint(equalTo: progressBar.topAnchor),
            progressFill.bottomAnchor.constraint(equalTo: progressBar.bottomAnchor),
            progressFillW,
        ])

        // Start badge tiny + invisible for spring animation
        iconBadgeView.transform = CGAffineTransform(scaleX: 0.3, y: 0.3)
        iconBadgeView.alpha = 0
    }

    // MARK: - Animations

    private func runEntranceAnimation() {
        // 1. Pop icon badge in with spring
        UIView.animate(withDuration: 0.65, delay: 0.1, usingSpringWithDamping: 0.60,
                       initialSpringVelocity: 0.5, options: .curveEaseOut) {
            self.iconBadgeView.transform = .identity
            self.iconBadgeView.alpha = 1
        }

        // 3. Fade in text
        UIView.animate(withDuration: 0.5, delay: 0.5, options: .curveEaseIn) {
            self.appNameLabel.alpha = 1
        }
        UIView.animate(withDuration: 0.5, delay: 0.7, options: .curveEaseIn) {
            self.taglineLabel.alpha = 1
        }

        // 4. Animate progress bar fill over 1.6s
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
            guard let barWidth = self.progressBarWidthConstraint else { return }
            let totalWidth = self.view.bounds.width * 0.5
            self.progressFillWidthConstraint?.constant = 0
            self.view.layoutIfNeeded()

            self.progressFillWidthConstraint?.constant = totalWidth
            UIView.animate(withDuration: 1.6, delay: 0, options: .curveEaseInOut) {
                self.view.layoutIfNeeded()
            }
        }

        // 5. Dismiss after animation window
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.6) { [weak self] in
            self?.dismissWithFade()
        }
    }

    private func dismissWithFade() {
        UIView.animate(withDuration: 0.5, delay: 0, options: .curveEaseIn, animations: {
            self.view.alpha = 0
        }, completion: { _ in
            self.onAnimationComplete?()
        })
    }
}
