//
//  ViewController.swift
//  OnBoardingScreens
//
//  Created by AARYUSHI on 23/11/25.
//

import UIKit

class ScanOnBoardingViewController: UIViewController {
    
    @IBOutlet weak var imageView: UIImageView!
    @IBOutlet weak var titleLabel: UILabel!
    @IBOutlet weak var descriptionLabel: UILabel!
    @IBOutlet weak var nextButton: UIButton!
    
    var pageIndex: Int = 0
    private var dotsStackView: UIStackView!
    private var isTransitioning = false
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        isTransitioning = false
    }
    
    @IBAction func nextTapped(_ sender: Any) {
        guard !isTransitioning else { return }
        isTransitioning = true
        
        UserDefaults.standard.set(true, forKey: "hasSeenOnboarding")
        
        let storyboard = UIStoryboard(name: "Main", bundle: nil)
        
        if let loginVC = storyboard.instantiateViewController(
            withIdentifier: "LoginViewController"
        ) as? LoginViewController {
            
            navigationController?.pushViewController(loginVC, animated: true)
        } else {
            isTransitioning = false
        }
    }
    
    override func shouldPerformSegue(withIdentifier identifier: String, sender: Any?) -> Bool {
        if isTransitioning {
            return false
        }
        return true
    }
    
    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        if let destination = segue.destination as? ScanOnBoardingViewController {
            destination.pageIndex = pageIndex + 1
        }
    }
    override func viewDidLoad() {
        super.viewDidLoad()
        navigationItem.hidesBackButton = true
        navigationController?.interactivePopGestureRecognizer?.isEnabled = false
        
        setupTopNavigation()
        setupDots()
        setupSwipeGestures()
        setupSwipeHint()
        hideNextButton()
        prepareForAnimation()
    }
    
    private let swipeHintLabel: UILabel = {
        let label = UILabel()
        label.text = "Swipe to navigate"
        label.font = .systemFont(ofSize: 14, weight: .medium)
        label.textColor = .secondaryLabel
        label.alpha = 0
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()
    
    private func setupSwipeHint() {
        view.addSubview(swipeHintLabel)
        NSLayoutConstraint.activate([
            swipeHintLabel.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            swipeHintLabel.bottomAnchor.constraint(equalTo: dotsStackView.topAnchor, constant: -16)
        ])
    }
    
    private func hideNextButton() {
        nextButton.isHidden = true
        // If there are specific constraints to deactivate, do it here
    }
    
    private func setupSwipeGestures() {
        let swipeLeft = UISwipeGestureRecognizer(target: self, action: #selector(handleSwipe(_:)))
        swipeLeft.direction = .left
        view.addGestureRecognizer(swipeLeft)
        
        let swipeRight = UISwipeGestureRecognizer(target: self, action: #selector(handleSwipe(_:)))
        swipeRight.direction = .right
        view.addGestureRecognizer(swipeRight)
    }
    
    @objc private func handleSwipe(_ gesture: UISwipeGestureRecognizer) {
        guard !isTransitioning else { return }
        
        if gesture.direction == .left {
            if pageIndex < 2 {
                // Navigate forward
                navigateToPage(pageIndex + 1)
            } else {
                // Last page, go to login
                nextTapped(UIButton())
            }
        } else if gesture.direction == .right {
            if pageIndex > 0 {
                // Navigate back
                navigationController?.popViewController(animated: true)
            }
        }
    }
    
    private func navigateToPage(_ index: Int) {
        isTransitioning = true
        let storyboard = UIStoryboard(name: "Main", bundle: nil)
        let identifier = "Onboarding\(index + 1)"
        if let nextVC = storyboard.instantiateViewController(withIdentifier: identifier) as? ScanOnBoardingViewController {
            nextVC.pageIndex = index
            navigationController?.pushViewController(nextVC, animated: true)
        } else {
            isTransitioning = false
        }
    }
    
    private func setupTopNavigation() {
        // Top navigation removed as per guest request
    }
    
    @objc private func backTapped() {
        // Back tapped logic removed
    }
    
    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        animateElements()
    }
    
    private func setupDots() {
        dotsStackView = UIStackView()
        dotsStackView.axis = .horizontal
        dotsStackView.spacing = 8
        dotsStackView.alignment = .center
        dotsStackView.distribution = .equalSpacing
        dotsStackView.translatesAutoresizingMaskIntoConstraints = false
        
        view.addSubview(dotsStackView)
        
        // Position dots near the bottom of the screen
        NSLayoutConstraint.activate([
            dotsStackView.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            dotsStackView.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -40)
        ])
        
        for i in 0..<3 {
            let dotView = UIView()
            dotView.translatesAutoresizingMaskIntoConstraints = false
            dotView.widthAnchor.constraint(equalToConstant: 12).isActive = true
            dotView.heightAnchor.constraint(equalToConstant: 12).isActive = true
            dotView.layer.cornerRadius = 6
            dotView.backgroundColor = (i == pageIndex) ? UIColor(red: 0.87, green: 0.30, blue: 0.08, alpha: 1.0) : .systemGray4
            
            dotsStackView.addArrangedSubview(dotView)
        }
    }
    
    private func prepareForAnimation() {
        imageView?.alpha = 0
        imageView?.transform = CGAffineTransform(translationX: 0, y: 30)
        
        titleLabel?.alpha = 0
        titleLabel?.transform = CGAffineTransform(translationX: 0, y: 20)
        
        descriptionLabel?.alpha = 0
        descriptionLabel?.transform = CGAffineTransform(translationX: 0, y: 20)
        
        dotsStackView?.alpha = 0
        dotsStackView?.transform = CGAffineTransform(translationX: 0, y: 20)
        swipeHintLabel.alpha = 0
        swipeHintLabel.transform = CGAffineTransform(translationX: 0, y: 10)
    }
    
    private func animateElements() {
        UIView.animate(withDuration: 0.8, delay: 0, usingSpringWithDamping: 0.8, initialSpringVelocity: 0.5, options: .curveEaseOut, animations: {
            self.imageView?.alpha = 1
            self.imageView?.transform = .identity
        })
        
        UIView.animate(withDuration: 0.6, delay: 0.2, options: .curveEaseOut, animations: {
            self.titleLabel?.alpha = 1
            self.titleLabel?.transform = .identity
            self.dotsStackView?.alpha = 1
            self.dotsStackView?.transform = .identity
            self.swipeHintLabel.alpha = 1
            self.swipeHintLabel.transform = .identity
        })
        
        UIView.animate(withDuration: 0.6, delay: 0.4, options: .curveEaseOut, animations: {
            self.descriptionLabel?.alpha = 1
            self.descriptionLabel?.transform = .identity
        })
    }
        
        
    }
