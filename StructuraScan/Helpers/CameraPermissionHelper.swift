import UIKit
import AVFoundation

final class CameraPermissionHelper {
    
    static func checkCameraPermission(from presenter: UIViewController, completion: @escaping (Bool) -> Void) {
        let status = AVCaptureDevice.authorizationStatus(for: .video)
        
        switch status {
        case .authorized:
            completion(true)
        case .notDetermined:
            // Let the system show the prompt when we try to use the camera
            completion(true)
        case .denied, .restricted:
            showCameraPermissionAlert(from: presenter)
            completion(false)
        @unknown default:
            completion(false)
        }
    }
    
    private static func showCameraPermissionAlert(from presenter: UIViewController) {
        let alert = UIAlertController(
            title: "Camera Access Required",
            message: "StructuraScan needs camera access to perform AR-based crack detection. Please enable it in Settings.",
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        alert.addAction(UIAlertAction(title: "Settings", style: .default) { _ in
            if let url = URL(string: UIApplication.openSettingsURLString) {
                UIApplication.shared.open(url)
            }
        })
        presenter.present(alert, animated: true)
    }
}
