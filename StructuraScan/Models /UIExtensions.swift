import UIKit
import ImageIO

// MARK: - Image Cache Manager
actor ImageLoader {
    static let shared = ImageLoader()
    
    // RAM Cache isolated within Actor for thread safety
    private let memoryCache: NSCache<NSString, UIImage> = {
        let cache = NSCache<NSString, UIImage>()
        cache.countLimit = 150 // Keep max 150 thumbnails in memory
        return cache
    }()
    
    private func getCacheDirectory() -> URL {
        let urls = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)
        let dir = urls[0].appendingPathComponent("ImageCache")
        if !FileManager.default.fileExists(atPath: dir.path) {
            try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true, attributes: nil)
        }
        return dir
    }

    private func diskCacheURL(forKey key: String) -> URL {
        guard let data = key.data(using: .utf8) else { return getCacheDirectory().appendingPathComponent(UUID().uuidString) }
        // Simple base64 encoding to neutralize weird URL characters
        let safeName = data.base64EncodedString().replacingOccurrences(of: "/", with: "_").replacingOccurrences(of: "+", with: "-")
        return getCacheDirectory().appendingPathComponent(safeName)
    }
    
    func loadImage(from urlString: String, targetSize: CGSize) async -> UIImage? {
        let maxDim = max(targetSize.width, targetSize.height) * UIScreen.main.scale
        let finalDim = maxDim > 0 ? Int(maxDim) : 300 // Fallback size for unlaid views
        
        let cacheKey = "\(urlString)-\(finalDim)" as NSString
        let fileURL = diskCacheURL(forKey: cacheKey as String)
        
        // 1. Instant Cache Return (RAM)
        if let cached = memoryCache.object(forKey: cacheKey) {
            return cached
        }
        
        // 1.5. Faster Cache Return (Disk)
        if let diskData = try? Data(contentsOf: fileURL), let diskImage = UIImage(data: diskData) {
            memoryCache.setObject(diskImage, forKey: cacheKey)
            return diskImage
        }
        
        // Handle URL types safely
        let url: URL
        if urlString.hasPrefix("file://") {
            url = URL(string: urlString)!
        } else if urlString.hasPrefix("/") {
            url = URL(fileURLWithPath: urlString)
        } else {
            guard let remoteURL = URL(string: urlString) else { return nil }
            url = remoteURL
        }
        
        // 2. Background Thread Downsampling (Detached Task)
        let image = await Task.detached(priority: .userInitiated) { () -> UIImage? in
            let options = [kCGImageSourceShouldCache: false] as CFDictionary
            guard let source = CGImageSourceCreateWithURL(url as CFURL, options) else { return nil }
            
            let downsampleOptions = [
                kCGImageSourceCreateThumbnailFromImageAlways: true,
                kCGImageSourceShouldCacheImmediately: true, // Forces immediate decode
                kCGImageSourceCreateThumbnailWithTransform: true,
                kCGImageSourceThumbnailMaxPixelSize: finalDim
            ] as CFDictionary
            
            guard let cgImage = CGImageSourceCreateThumbnailAtIndex(source, 0, downsampleOptions) else { return nil }
            return UIImage(cgImage: cgImage)
        }.value
        
        // 3. Cache the downsampled result
        if let image = image {
            memoryCache.setObject(image, forKey: cacheKey)
            
            // Background save to disk
            Task.detached {
                if let data = image.jpegData(compressionQuality: 0.8) {
                    try? data.write(to: fileURL)
                }
            }
        }
        
        return image
    }
}

// MARK: - UIImageView Extension
extension UIImageView {
    
    func loadImage(from urlString: String?, placeholder: UIImage? = nil) {
        // Cancel in-flight load immediately (for cell prepareForReuse)
        cancelImageLoad()
        
        let localPlaceholder = placeholder ?? UIImage(systemName: "photo")?.withTintColor(.systemGray3, renderingMode: .alwaysOriginal)
        
        // Set placeholder state
        self.backgroundColor = .systemGray6
        self.contentMode = .center
        self.image = localPlaceholder
        
        guard let urlString = urlString, !urlString.isEmpty else { return }
        
        let targetSize = self.bounds.size
        
        // Start background load task
        let task = Task { @MainActor [weak self] in
            guard let self = self else { return }
            
            if let img = await ImageLoader.shared.loadImage(from: urlString, targetSize: targetSize) {
                // Ignore if cell was reused while loading
                guard !Task.isCancelled else { return }
                
                // Cross dissolve for smooth popping (Instagram-style)
                UIView.transition(with: self, duration: 0.2, options: .transitionCrossDissolve, animations: {
                    self.backgroundColor = .clear
                    self.contentMode = .scaleAspectFill
                    self.image = img
                })
            }
        }
        
        // Save task reference for cancellation
        objc_setAssociatedObject(self, &AssociatedKeys.imageTask, task, .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
    }
    
    func cancelImageLoad() {
        if let task = objc_getAssociatedObject(self, &AssociatedKeys.imageTask) as? Task<Void, Never> {
            task.cancel()
        }
    }
}

private enum AssociatedKeys {
    static var imageTask = "imageTask"
}
