//
//  MainTabBarController.swift
//  StructuraScan
//

import UIKit

/// Resets every tab's navigation stack to root whenever the user switches tabs.
/// This prevents deep-navigation state (e.g. Crack History) from persisting
/// when the user leaves and returns to a tab.
class MainTabBarController: UITabBarController, UITabBarControllerDelegate {

    override func viewDidLoad() {
        super.viewDidLoad()
        self.delegate = self
    }

    func tabBarController(_ tabBarController: UITabBarController,
                          shouldSelect viewController: UIViewController) -> Bool {
        // Pop the nav stack of every nav controller to its root before switching
        for vc in tabBarController.viewControllers ?? [] {
            if let nav = vc as? UINavigationController {
                nav.popToRootViewController(animated: false)
            }
        }
        return true
    }
}
