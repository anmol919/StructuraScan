//
//  SceneDelegate.swift
//  StructuraScan
//
//  Created by Vasu_SKH on 17/11/25.
//

import UIKit
import Supabase

class SceneDelegate: UIResponder, UIWindowSceneDelegate {

    var window: UIWindow?

    func scene(_ scene: UIScene, willConnectTo session: UISceneSession, options connectionOptions: UIScene.ConnectionOptions) {

        guard let windowScene = (scene as? UIWindowScene) else { return }

        let window = UIWindow(windowScene: windowScene)
        window.overrideUserInterfaceStyle = .light

        // 1. Show the splash screen immediately
        let splashVC = SplashViewController()
        window.rootViewController = splashVC
        self.window = window
        window.makeKeyAndVisible()

        let hasSeenOnboarding = UserDefaults.standard.bool(forKey: "hasSeenOnboarding")

        // 2. Track both the splash animation and the session restore concurrently
        var sessionResult: (() -> Void)?    // stores what to navigate to
        var splashDone = false              // true when animation finishes
        var sessionDone = false             // true when session restore finishes

        // Navigate only when BOTH are ready
        func proceedIfReady() {
            guard splashDone, sessionDone, let navigate = sessionResult else { return }
            navigate()
        }

        // 3. Splash animation completion
        splashVC.onAnimationComplete = {
            splashDone = true
            proceedIfReady()
        }

        // 4. Session restore (runs in background while splash plays)
        Task {
            if !hasSeenOnboarding {
                try? await AuthService.shared.signOut { _ in }
                let nav: () -> Void = { self.switchToOnboarding() }
                await MainActor.run {
                    sessionResult = nav
                    sessionDone = true
                    proceedIfReady()
                }
                return
            }

            do {
                let session = try await AuthService.shared.restoreSession()
                let userId = session.user.id
                let user = try await DataService.shared.fetchUserProfile(userId: userId)

                await MainActor.run {
                    Datafunctions.shared.setCurrentUser(user)
                    sessionResult = { self.switchToMainTabBar() }
                    sessionDone = true
                    proceedIfReady()
                }
            } catch {
                print("Persistence: No active session found.")
                await MainActor.run {
                    let hasOnboarding = UserDefaults.standard.bool(forKey: "hasSeenOnboarding")
                    sessionResult = hasOnboarding ? { self.switchToLogin() } : { self.switchToOnboarding() }
                    sessionDone = true
                    proceedIfReady()
                }
            }
        }
    }

    func switchToMainTabBar() {
        let storyboard = UIStoryboard(name: "Main", bundle: nil)

        let tabBarVC = storyboard.instantiateViewController(withIdentifier: "MainTabBarController") as? UITabBarController

        if AuthService.shared.isGuestUser, let tabBar = tabBarVC {
            var viewControllers = tabBar.viewControllers ?? []
            if viewControllers.count > 3 {
                viewControllers.remove(at: 3)
                tabBar.viewControllers = viewControllers
            }
        }

        guard let window = self.window else { return }

        window.rootViewController = tabBarVC

        UIView.transition(with: window,
                          duration: 0.35,
                          options: .transitionCrossDissolve,
                          animations: nil,
                          completion: nil)
    }

    func switchToOnboarding() {
        let storyboard = UIStoryboard(name: "Main", bundle: nil)

        guard let initialVC = storyboard.instantiateInitialViewController() else { return }
        guard let window = self.window else { return }

        window.rootViewController = initialVC

        UIView.transition(with: window,
                          duration: 0.35,
                          options: .transitionCrossDissolve,
                          animations: nil,
                          completion: nil)
    }

    func switchToLogin() {
        let storyboard = UIStoryboard(name: "Main", bundle: nil)

        let loginVC = storyboard.instantiateViewController(withIdentifier: "LoginViewController")

        guard let window = self.window else { return }

        window.rootViewController = loginVC

        UIView.transition(with: window,
                          duration: 0.35,
                          options: .transitionCrossDissolve,
                          animations: nil,
                          completion: nil)
    }

    func sceneDidDisconnect(_ scene: UIScene) {}
    func sceneDidBecomeActive(_ scene: UIScene) {
        VersionCheckManager.shared.checkForUpdates()
    }
    func sceneWillResignActive(_ scene: UIScene) {}
    func sceneWillEnterForeground(_ scene: UIScene) {}
    func sceneDidEnterBackground(_ scene: UIScene) {}
}
