import UIKit

extension UIView {
    private static let skeletonViewTag = 9876543
    
    func showSkeleton(recursive: Bool = true) {
        hideSkeleton()
        
        let viewsToSkeletonize = recursive ? findSubviewsToSkeletonize(in: self) : [self]
        
        for view in viewsToSkeletonize {
            let skeletonView = UIView()
            skeletonView.tag = UIView.skeletonViewTag
            skeletonView.backgroundColor = UIColor.systemGray5
            skeletonView.frame = view.bounds
            skeletonView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
            
            var radius = view.layer.cornerRadius
            if radius == 0 {
                if view is UILabel || view is UIProgressView {
                    radius = min(view.bounds.height / 2, 6)
                } else if view is UIImageView {
                    radius = 8
                } else {
                    radius = 12
                }
            }
            skeletonView.layer.cornerRadius = radius
            skeletonView.layer.masksToBounds = true
            
            view.addSubview(skeletonView)
            
            let gradientLayer = CAGradientLayer()
            gradientLayer.colors = [
                UIColor.clear.cgColor,
                UIColor.white.withAlphaComponent(0.4).cgColor,
                UIColor.clear.cgColor
            ]
            gradientLayer.startPoint = CGPoint(x: 0, y: 0.5)
            gradientLayer.endPoint = CGPoint(x: 1, y: 0.5)
            gradientLayer.frame = CGRect(x: -view.bounds.width, y: 0, width: view.bounds.width * 3, height: max(view.bounds.height, 100))
            
            let animation = CABasicAnimation(keyPath: "transform.translation.x")
            animation.fromValue = -view.bounds.width
            animation.toValue = view.bounds.width
            animation.duration = 1.2
            animation.repeatCount = .infinity
            gradientLayer.add(animation, forKey: "shimmer")
            
            skeletonView.layer.addSublayer(gradientLayer)
            
            // Note: UIView already covers label text via z-index
        }
    }

    func hideSkeleton() {
        removeSkeletonViews(from: self)
    }

    private func findSubviewsToSkeletonize(in view: UIView) -> [UIView] {
        var results: [UIView] = []
        
        if view is UILabel || view is UIImageView || view is UIButton || view is UIProgressView {
            results.append(view)
        }
        
        for subview in view.subviews {
            if subview.tag != UIView.skeletonViewTag {
                results.append(contentsOf: findSubviewsToSkeletonize(in: subview))
            }
        }
        
        return results
    }

    private func removeSkeletonViews(from view: UIView) {
        if let skeletonView = view.viewWithTag(UIView.skeletonViewTag) {
            skeletonView.removeFromSuperview()
        }
        
        for subview in view.subviews {
            removeSkeletonViews(from: subview)
        }
    }
}
