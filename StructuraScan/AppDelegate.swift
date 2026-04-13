//
//  AppDelegate.swift
//  StructuraScan
//
//  Created by Vasu_SKH on 17/11/25.
//

import UIKit

@main
class AppDelegate: UIResponder, UIApplicationDelegate {



    func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        // Override point for customization after application launch.
        KeyboardManager.shared.enable()
        return true
    }

    // MARK: UISceneSession Lifecycle

    func application(_ application: UIApplication, configurationForConnecting connectingSceneSession: UISceneSession, options: UIScene.ConnectionOptions) -> UISceneConfiguration {
        // Called when a new scene session is being created.
        // Use this method to select a configuration to create the new scene with.
        return UISceneConfiguration(name: "Default Configuration", sessionRole: connectingSceneSession.role)
    }

    func application(_ application: UIApplication, didDiscardSceneSessions sceneSessions: Set<UISceneSession>) {
        // Called when the user discards a scene session.
        // If any sessions were discarded while the application was not running, this will be called shortly after application:didFinishLaunchingWithOptions.
        // Use this method to release any resources that were specific to the discarded scenes, as they will not return.
    }


}

// MARK: - Global Keyboard Manager
class KeyboardManager: NSObject {
    static let shared = KeyboardManager()
    private var isEnabled = false
    private var tapGesture: UITapGestureRecognizer?
    private var originalTransforms: [UIView: CGAffineTransform] = [:]

    func enable() {
        guard !isEnabled else { return }
        isEnabled = true
        
        NotificationCenter.default.addObserver(self, selector: #selector(keyboardWillShow), name: UIResponder.keyboardWillShowNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(keyboardWillHide), name: UIResponder.keyboardWillHideNotification, object: nil)
        
        let tp = UITapGestureRecognizer(target: self, action: #selector(dismissKeyboard))
        tp.cancelsTouchesInView = false
        tp.delegate = self
        self.tapGesture = tp
        
        DispatchQueue.main.async {
            UIApplication.shared.windows.first(where: { $0.isKeyWindow })?.addGestureRecognizer(tp)
        }
    }
    
    @objc private func keyboardWillShow(notification: NSNotification) {
        guard let keyboardSize = (notification.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? NSValue)?.cgRectValue else { return }
        guard let window = UIApplication.shared.windows.first(where: { $0.isKeyWindow }) else { return }
        guard let firstResponder = window.findFirstResponder() as? UIView else { return }
        
        let bottomOfTextField = firstResponder.convert(firstResponder.bounds, to: window).maxY
        let topOfKeyboard = window.frame.height - keyboardSize.height
        
        if bottomOfTextField > topOfKeyboard {
            let offset = bottomOfTextField - topOfKeyboard + 40 // Padding so the field isn't completely flush with keyboard
            
            var topController = window.rootViewController
            while let presented = topController?.presentedViewController {
                topController = presented
            }
            if let nav = topController as? UINavigationController {
                topController = nav.topViewController
            }
            if let tab = topController as? UITabBarController {
                topController = tab.selectedViewController
            }
            
            if let targetView = topController?.view {
                if originalTransforms[targetView] == nil {
                    originalTransforms[targetView] = targetView.transform
                }
                let duration = (notification.userInfo?[UIResponder.keyboardAnimationDurationUserInfoKey] as? Double) ?? 0.3
                UIView.animate(withDuration: duration) {
                    targetView.transform = CGAffineTransform(translationX: 0, y: -offset)
                }
            }
        }
    }
    
    @objc private func keyboardWillHide(notification: NSNotification) {
        let duration = (notification.userInfo?[UIResponder.keyboardAnimationDurationUserInfoKey] as? Double) ?? 0.3
        
        UIView.animate(withDuration: duration) {
            for (view, transform) in self.originalTransforms {
                view.transform = transform
            }
        }
        originalTransforms.removeAll()
    }
    
    @objc private func dismissKeyboard() {
        UIApplication.shared.windows.first(where: { $0.isKeyWindow })?.endEditing(true)
    }
}

extension KeyboardManager: UIGestureRecognizerDelegate {
    func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith otherGestureRecognizer: UIGestureRecognizer) -> Bool {
        // Let touches pass through to underlying views (buttons, etc.)
        return false
    }
}

extension UIView {
    func findFirstResponder() -> UIResponder? {
        if isFirstResponder { return self }
        for subview in subviews {
            if let responder = subview.findFirstResponder() {
                return responder
            }
        }
        return nil
    }
}

