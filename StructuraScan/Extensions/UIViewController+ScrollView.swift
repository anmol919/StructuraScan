import UIKit

extension UIViewController {
    
    /// Wraps the target view (e.g., a cardView or a plain content view) inside a dynamically created UIScrollView.
    /// This allows screens with text inputs to scroll natively when the keyboard appears.
    /// 
    /// - Parameter targetView: The view containing the main form/content that should be scrollable.
    /// - Returns: The generated UIScrollView for further configuration if needed.
    @discardableResult
    func embedInScrollView(targetView: UIView) -> UIScrollView {
        // 1. Create Scroll View
        let scrollView = UIScrollView()
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        scrollView.showsVerticalScrollIndicator = false
        scrollView.keyboardDismissMode = .interactive
        
        // 2. Create Content View
        let contentView = UIView()
        contentView.translatesAutoresizingMaskIntoConstraints = false
        
        // 3. Re-parenting
        // Remove targetView from its current superview
        targetView.removeFromSuperview()
        
        // Add ScrollView to main view
        view.addSubview(scrollView)
        
        // Add Content View to ScrollView
        scrollView.addSubview(contentView)
        
        // Add Target View to Content View
        contentView.addSubview(targetView)
        targetView.translatesAutoresizingMaskIntoConstraints = false
        
        // 4. Setup Constraints
        NSLayoutConstraint.activate([
            // ScrollView constraints (pin to safe area)
            scrollView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            scrollView.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor),
            scrollView.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor),
            
            // ContentView constraints (pin to scroll view content layout guide)
            contentView.topAnchor.constraint(equalTo: scrollView.contentLayoutGuide.topAnchor),
            contentView.bottomAnchor.constraint(equalTo: scrollView.contentLayoutGuide.bottomAnchor),
            contentView.leadingAnchor.constraint(equalTo: scrollView.contentLayoutGuide.leadingAnchor),
            contentView.trailingAnchor.constraint(equalTo: scrollView.contentLayoutGuide.trailingAnchor),
            
            // ContentView width must match ScrollView frame width to prevent horizontal scrolling
            contentView.widthAnchor.constraint(equalTo: scrollView.frameLayoutGuide.widthAnchor),
            
            // TargetView constraints (pin to ContentView edges)
            targetView.topAnchor.constraint(equalTo: contentView.topAnchor),
            targetView.bottomAnchor.constraint(equalTo: contentView.bottomAnchor),
            targetView.centerXAnchor.constraint(equalTo: contentView.centerXAnchor),
            targetView.widthAnchor.constraint(equalTo: contentView.widthAnchor)
        ])
        
        return scrollView
    }
}
