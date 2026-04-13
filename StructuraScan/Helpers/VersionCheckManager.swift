import UIKit

class VersionCheckManager {
    
    static let shared = VersionCheckManager()
    
    private init() {}
    
    /// Main entry point to check for updates
    func checkForUpdates() {
        guard let currentVersion = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String,
              let bundleId = Bundle.main.bundleIdentifier else { return }
        
        let urlString = "https://itunes.apple.com/lookup?bundleId=\(bundleId)"
        guard let url = URL(string: urlString) else { return }
        
        let task = URLSession.shared.dataTask(with: url) { [weak self] data, response, error in
            guard let self = self, let data = data, error == nil else { return }
            
            do {
                if let json = try JSONSerialization.jsonObject(with: data, options: [.allowFragments]) as? [String: Any],
                   let results = json["results"] as? [[String: Any]],
                   let appStoreVersion = results.first?["version"] as? String,
                   let trackViewUrl = results.first?["trackViewUrl"] as? String {
                    
                    if self.isVersion(currentVersion, olderThan: appStoreVersion) {
                        DispatchQueue.main.async {
                            self.showUpdateAlert(appStoreURL: trackViewUrl)
                        }
                    }
                }
            } catch {
                print("Failed to parse App Store data: \(error)")
            }
        }
        task.resume()
    }
    
    private func isVersion(_ version1: String, olderThan version2: String) -> Bool {
        return version1.compare(version2, options: .numeric) == .orderedAscending
    }
    
    private func showUpdateAlert(appStoreURL: String) {
        // Find topmost view controller to present the alert
        guard let topVC = getTopViewController() else { return }
        
        // Prevent multiple alerts
        if topVC is UIAlertController { return }
        
        let alert = UIAlertController(
            title: "Update Required",
            message: "A new version of StructuraScan is available. Please update to the latest version to continue using the app.",
            preferredStyle: .alert
        )
        
        let updateAction = UIAlertAction(title: "Update Now", style: .default) { _ in
            if let url = URL(string: appStoreURL) {
                UIApplication.shared.open(url)
            }
            // Keep the alert visible until they leave the app or update
            self.showUpdateAlert(appStoreURL: appStoreURL)
        }
        
        alert.addAction(updateAction)
        
        // Non-dismissible: hide the ability to cancel
        topVC.present(alert, animated: true)
    }
    
    private func getTopViewController() -> UIViewController? {
        guard let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
              let window = windowScene.windows.first(where: { $0.isKeyWindow }) else {
            return nil
        }
        
        var topController = window.rootViewController
        while let presented = topController?.presentedViewController {
            topController = presented
        }
        return topController
    }
}
