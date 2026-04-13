import UIKit

class LoadingOverlayView: UIView {

    private static let tagID = 999_111

    private let loader = LinearProgressLoaderView()

    override init(frame: CGRect) {
        super.init(frame: frame)
        tag = LoadingOverlayView.tagID
        setupViews()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        tag = LoadingOverlayView.tagID
        setupViews()
    }

    private func setupViews() {
        translatesAutoresizingMaskIntoConstraints = false
        // Very subtle dim to indicate blocking state, making the top orange loader pop
        backgroundColor = UIColor.black.withAlphaComponent(0.15)
        
        loader.translatesAutoresizingMaskIntoConstraints = false
        addSubview(loader)

        NSLayoutConstraint.activate([
            loader.leadingAnchor.constraint(equalTo: leadingAnchor),
            loader.trailingAnchor.constraint(equalTo: trailingAnchor),
            // Position it at the top of the safe area so it's directly under the nav bar
            loader.topAnchor.constraint(equalTo: safeAreaLayoutGuide.topAnchor),
            loader.heightAnchor.constraint(equalToConstant: 3)
        ])
    }
    
    override func layoutSubviews() {
        super.layoutSubviews()
        loader.startAnimating()
    }

    // MARK: - Public API

    static func show(on view: UIView) {
        if view.viewWithTag(tagID) != nil { return }

        let overlay = LoadingOverlayView()
        overlay.alpha = 0
        view.addSubview(overlay)

        NSLayoutConstraint.activate([
            overlay.topAnchor.constraint(equalTo: view.topAnchor),
            overlay.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            overlay.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            overlay.trailingAnchor.constraint(equalTo: view.trailingAnchor)
        ])

        UIView.animate(withDuration: 0.25) {
            overlay.alpha = 1
        }
    }

    static func hide(from view: UIView) {
        guard let overlay = view.viewWithTag(tagID) else { return }
        UIView.animate(withDuration: 0.25, animations: {
            overlay.alpha = 0
        }, completion: { _ in
            overlay.removeFromSuperview()
        })
    }
}

extension UIViewController {
    
    /// Presents a simple blur loading overlay over the entire application window for absolute coverage.
    func showLoader() {
        DispatchQueue.main.async {
            let windowScene = UIApplication.shared.connectedScenes.first(where: { $0.activationState == .foregroundActive }) as? UIWindowScene
            let window = windowScene?.windows.first(where: { $0.isKeyWindow }) ?? UIApplication.shared.windows.first(where: { $0.isKeyWindow })
            
            if let targetView = window ?? self.navigationController?.view ?? self.view {
                LoadingOverlayView.show(on: targetView)
            }
        }
    }
    
    /// Dismisses the loading overlay from the application window.
    func hideLoader() {
        DispatchQueue.main.async {
            let windowScene = UIApplication.shared.connectedScenes.first(where: { $0.activationState == .foregroundActive }) as? UIWindowScene
            let window = windowScene?.windows.first(where: { $0.isKeyWindow }) ?? UIApplication.shared.windows.first(where: { $0.isKeyWindow })
            
            if let targetView = window ?? self.navigationController?.view ?? self.view {
                LoadingOverlayView.hide(from: targetView)
            }
        }
    }
    
    // MARK: - Linear Loader API
    
    func showLinearLoader() {
        DispatchQueue.main.async {
            // First try to attach to the navigation controller's view just below the navigation bar
            if let navView = self.navigationController?.view, let navBar = self.navigationController?.navigationBar {
                if navView.viewWithTag(LinearProgressLoaderView.loaderTag) != nil { return }
                
                let loader = LinearProgressLoaderView()
                loader.translatesAutoresizingMaskIntoConstraints = false
                navView.addSubview(loader)
                
                NSLayoutConstraint.activate([
                    loader.leadingAnchor.constraint(equalTo: navView.leadingAnchor),
                    loader.trailingAnchor.constraint(equalTo: navView.trailingAnchor),
                    loader.topAnchor.constraint(equalTo: navBar.bottomAnchor),
                    loader.heightAnchor.constraint(equalToConstant: 3)
                ])
                loader.startAnimating()
            } else if let targetView = self.view {
                if targetView.viewWithTag(LinearProgressLoaderView.loaderTag) != nil { return }
                
                let loader = LinearProgressLoaderView()
                loader.translatesAutoresizingMaskIntoConstraints = false
                targetView.addSubview(loader)
                
                NSLayoutConstraint.activate([
                    loader.leadingAnchor.constraint(equalTo: targetView.leadingAnchor),
                    loader.trailingAnchor.constraint(equalTo: targetView.trailingAnchor),
                    loader.topAnchor.constraint(equalTo: targetView.safeAreaLayoutGuide.topAnchor),
                    loader.heightAnchor.constraint(equalToConstant: 3)
                ])
                loader.startAnimating()
            }
        }
    }
    
    func hideLinearLoader() {
        DispatchQueue.main.async {
            let targets = [self.navigationController?.view, self.view].compactMap { $0 }
            for target in targets {
                if let loader = target.viewWithTag(LinearProgressLoaderView.loaderTag) {
                    UIView.animate(withDuration: 0.3, animations: {
                        loader.alpha = 0
                    }, completion: { _ in
                        loader.removeFromSuperview()
                    })
                }
            }
        }
    }
}

class LinearProgressLoaderView: UIView {
    static let loaderTag = 888_222
    private let progressLayer = CALayer()

    override init(frame: CGRect) {
        super.init(frame: frame)
        setupView()
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupView()
    }
    
    private func setupView() {
        self.tag = LinearProgressLoaderView.loaderTag
        // Light orange background
        self.backgroundColor = UIColor(red: 1.0, green: 0.55, blue: 0.15, alpha: 0.2)
        
        // Deep orange running line
        progressLayer.backgroundColor = UIColor(red: 1.0, green: 0.55, blue: 0.15, alpha: 1.0).cgColor
        layer.addSublayer(progressLayer)
        
        self.clipsToBounds = true
    }
    
    func startAnimating() {
        let barWidth = UIScreen.main.bounds.width * 0.4
        progressLayer.frame = CGRect(x: -barWidth, y: 0, width: barWidth, height: 3)
        
        let initialAnimation = CABasicAnimation(keyPath: "position.x")
        initialAnimation.fromValue = -barWidth / 2
        initialAnimation.toValue = UIScreen.main.bounds.width + (barWidth / 2)
        initialAnimation.duration = 1.0
        initialAnimation.repeatCount = .infinity
        initialAnimation.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
        
        progressLayer.add(initialAnimation, forKey: "runningLine")
    }
    
    override func layoutSubviews() {
        super.layoutSubviews()
        if progressLayer.animation(forKey: "runningLine") == nil {
            startAnimating()
        }
    }
}
