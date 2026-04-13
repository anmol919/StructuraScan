import ARKit
import Accelerate

struct CrackMetrics {
    let length: Float
    let width: Float
    let confidence: Float
    let points3D: [simd_float3]
}

struct CrackSample2D {
    let center: CGPoint
    let edge1: CGPoint
    let edge2: CGPoint
}

struct CrackSample3D {
    let center: simd_float3
    let edge1: simd_float3
    let edge2: simd_float3
}

enum MeasurementError: Error, LocalizedError {
    case tooFar
    case unstableFrame
    
    var errorDescription: String? {
        switch self {
        case .tooFar: return "Move closer (30-50 cm) for accurate measurement."
        case .unstableFrame: return "Hold device steady. Not enough clear points found."
        }
    }
}

protocol MeasurementStrategy {
    var isSupported: Bool { get }
    func measure(samples: [CrackSample2D], frame: ARFrame, viewSize: CGSize, sceneView: ARSCNView) -> [CrackSample3D]
}

class LiDARStrategy: MeasurementStrategy {
    var isSupported: Bool { ARWorldTrackingConfiguration.supportsFrameSemantics(.sceneDepth) }
    
    func measure(samples: [CrackSample2D], frame: ARFrame, viewSize: CGSize, sceneView: ARSCNView) -> [CrackSample3D] {
        guard let depthPixelBuffer = frame.sceneDepth?.depthMap else { return [] }
        
        let depthWidth = CVPixelBufferGetWidth(depthPixelBuffer)
        let depthHeight = CVPixelBufferGetHeight(depthPixelBuffer)
        
        let intrinsics = frame.camera.intrinsics
        let fx = intrinsics[0][0]
        let fy = intrinsics[1][1]
        let cx = intrinsics[2][0]
        let cy = intrinsics[2][1]
        
        let cameraTransform = frame.camera.transform
        
        CVPixelBufferLockBaseAddress(depthPixelBuffer, .readOnly)
        defer { CVPixelBufferUnlockBaseAddress(depthPixelBuffer, .readOnly) }
        
        let floatBuffer = unsafeBitCast(CVPixelBufferGetBaseAddress(depthPixelBuffer), to: UnsafeMutablePointer<Float32>.self)
        let rowBytes = CVPixelBufferGetBytesPerRow(depthPixelBuffer)
        
        /// Helper: Get median depth from a 7x7 grid around the target pixel (not 5x5)
        /// This provides better outlier rejection for LiDAR depth noise
        /// Falls back to single-pixel depth if median also fails (e.g., crack too deep)
        func medianDepth(atPixel u: Int, _ v: Int) -> Float? {
            let windowSize = 7
            let halfWindow = windowSize / 2
            var depthValues: [Float] = []
            
            for dy in -halfWindow...halfWindow {
                for dx in -halfWindow...halfWindow {
                    let py = v + dy
                    let px = u + dx
                    
                    guard px >= 0, px < depthWidth, py >= 0, py < depthHeight else { continue }
                    
                    let offset = (py * rowBytes) + (px * 4)
                    let pointer = floatBuffer.advanced(by: offset / 4)
                    let Z = pointer.pointee
                    
                    // Only include valid depth values
                    if !Z.isNaN && Z > 0.05 && Z <= 5.0 {
                        depthValues.append(Z)
                    }
                }
            }
            
            guard !depthValues.isEmpty else { return nil }
            
            // Sort to find median
            depthValues.sort()
            return depthValues[depthValues.count / 2]
        }
        
        /// Project a 2D pixel to 3D space with median depth filtering (7x7 window)
        /// Falls back to single-pixel depth if median fails, which indicates LiDAR uncertainty.
        /// `forcedZ`: If provided, overrides the depth lookup — used to lock edge pixels
        /// to the center's depth, preventing width explosion when LiDAR hits the background.
        func project(_ pixel: CGPoint, forcedZ: Float? = nil) -> simd_float3? {
            let scaleX = Float(frame.camera.imageResolution.width / viewSize.width)
            let scaleY = Float(frame.camera.imageResolution.height / viewSize.height)
            let u = Float(pixel.x) * scaleX
            let v = Float(pixel.y) * scaleY
            
            let depthScaleX = Float(depthWidth) / Float(frame.camera.imageResolution.width)
            let depthScaleY = Float(depthHeight) / Float(frame.camera.imageResolution.height)
            let depthU = Int(u * depthScaleX)
            let depthV = Int(v * depthScaleY)
            
            guard depthU >= 0, depthU < depthWidth, depthV >= 0, depthV < depthHeight else { return nil }
            
            let Z: Float
            if let forced = forcedZ {
                // Depth-locked: use center depth to avoid edge bleeding
                Z = forced
            } else {
                // Normal path: median depth from 7x7 grid
                if let medianZ = medianDepth(atPixel: depthU, depthV) {
                    Z = medianZ
                } else {
                    // FALLBACK: single pixel
                    let offset = (depthV * rowBytes) + (depthU * 4)
                    let pointer = floatBuffer.advanced(by: offset / 4)
                    let singleZ = pointer.pointee
                    guard !singleZ.isNaN && singleZ > 0.05 && singleZ <= 5.0 else { return nil }
                    Z = singleZ
                }
            }
            
            let X = (u - cx) * Z / fx
            let Y = (v - cy) * Z / fy
            
            let localPoint = simd_float4(X, Y, -Z, 1.0)
            let worldPoint = cameraTransform * localPoint
            return simd_float3(worldPoint.x, worldPoint.y, worldPoint.z)
        }
        
        /// Get raw depth value at a 2D pixel (for depth-locking)
        func depthAt(_ pixel: CGPoint) -> Float? {
            let scaleX = Float(frame.camera.imageResolution.width / viewSize.width)
            let scaleY = Float(frame.camera.imageResolution.height / viewSize.height)
            let u = Float(pixel.x) * scaleX
            let v = Float(pixel.y) * scaleY
            
            let depthScaleX = Float(depthWidth) / Float(frame.camera.imageResolution.width)
            let depthScaleY = Float(depthHeight) / Float(frame.camera.imageResolution.height)
            let depthU = Int(u * depthScaleX)
            let depthV = Int(v * depthScaleY)
            
            guard depthU >= 0, depthU < depthWidth, depthV >= 0, depthV < depthHeight else { return nil }
            return medianDepth(atPixel: depthU, depthV)
        }
        
        var points3D: [CrackSample3D] = []
        for sample in samples {
            // 1. Get the center depth first
            guard let centerZ = depthAt(sample.center),
                  let c3D = project(sample.center) else { continue }
            
            // 2. Get edge depths — if they differ from center by > 2cm,
            //    force them to use center depth (depth-locking)
            let e1Z = depthAt(sample.edge1)
            let e2Z = depthAt(sample.edge2)
            let depthThreshold: Float = 0.02 // 2 cm
            
            let lockE1 = (e1Z == nil) || abs(e1Z! - centerZ) > depthThreshold
            let lockE2 = (e2Z == nil) || abs(e2Z! - centerZ) > depthThreshold
            
            guard let e1_3D = project(sample.edge1, forcedZ: lockE1 ? centerZ : nil),
                  let e2_3D = project(sample.edge2, forcedZ: lockE2 ? centerZ : nil) else { continue }
            
            points3D.append(CrackSample3D(center: c3D, edge1: e1_3D, edge2: e2_3D))
        }
        
        return points3D
    }
}

class RaycastStrategy: MeasurementStrategy {
    var isSupported: Bool { true }
    
    func measure(samples: [CrackSample2D], frame: ARFrame, viewSize: CGSize, sceneView: ARSCNView) -> [CrackSample3D] {
        var points3D: [CrackSample3D] = []
        
        func project(_ pixel: CGPoint) -> simd_float3? {
            if let query = sceneView.raycastQuery(from: pixel, allowing: .estimatedPlane, alignment: .any),
               let result = sceneView.session.raycast(query).first {
                return simd_float3(result.worldTransform.columns.3.x, result.worldTransform.columns.3.y, result.worldTransform.columns.3.z)
            }
            if let result = sceneView.hitTest(pixel, types: [.featurePoint]).first {
                return simd_float3(result.worldTransform.columns.3.x, result.worldTransform.columns.3.y, result.worldTransform.columns.3.z)
            }
            return nil
        }
        
        for sample in samples {
            guard let c3D = project(sample.center),
                  let e1_3D = project(sample.edge1),
                  let e2_3D = project(sample.edge2) else { continue }
            points3D.append(CrackSample3D(center: c3D, edge1: e1_3D, edge2: e2_3D))
        }
        
        return points3D
    }
}

class CrackMeasurementEngine {
    
    func analyze(maskImage: UIImage, frame: ARFrame, viewSize: CGSize, sceneView: ARSCNView) throws -> CrackMetrics {
        // IMPROVEMENT: Apply minimal erosion to remove blurry edges without destroying thin cracks
        // YOLOv8n-seg produces naturally thin masks; aggressive erosion (radius 2) removes the crack entirely
        let erodedMask = erodeMask(maskImage, erosionRadius: 1)
        
        // 1. Generate 2D samples across the structural backbone of the mask
        let samples2D = extractSkeletonSamples(mask: erodedMask, viewSize: viewSize)
        guard samples2D.count >= 5 else { throw MeasurementError.unstableFrame }
        
        // 2. Select Strategy
        let strategy: MeasurementStrategy = LiDARStrategy().isSupported ? LiDARStrategy() : RaycastStrategy()
        
        // 3. Obtain 3D samples (Center line + Perpendicular Width line)
        let samples3D = strategy.measure(samples: samples2D, frame: frame, viewSize: viewSize, sceneView: sceneView)
        guard samples3D.count >= 5 else { throw MeasurementError.unstableFrame }
        
        // 4. Trace the curve and calculate 3D structural metrics
        return try calculateMetrics(from: samples3D, isLidar: strategy is LiDARStrategy, cameraPosition: frame.camera.transform)
    }
    
    /// Erodes the mask by removing outer pixels
    /// This removes the "blurry" edges of the AI prediction, leaving only solid crack core
    private func erodeMask(_ maskImage: UIImage, erosionRadius: Int = 2) -> UIImage {
        guard let cgImage = maskImage.cgImage else { return maskImage }
        
        let width = cgImage.width
        let height = cgImage.height
        let colorSpace = CGColorSpaceCreateDeviceGray()
        
        // Read original mask
        var originalData = [UInt8](repeating: 0, count: width * height)
        guard let readContext = CGContext(data: &originalData, width: width, height: height,
                                         bitsPerComponent: 8, bytesPerRow: width,
                                         space: colorSpace, bitmapInfo: CGImageAlphaInfo.none.rawValue) else {
            return maskImage
        }
        readContext.draw(cgImage, in: CGRect(x: 0, y: 0, width: width, height: height))
        
        // Apply erosion: a pixel is "kept" only if all neighbors within radius are also "on"
        var erodedData = [UInt8](repeating: 0, count: width * height)
        
        for y in 0..<height {
            for x in 0..<width {
                var isKept = true
                
                // Check if all neighbors within erosion radius are above threshold
                for dy in -erosionRadius...erosionRadius {
                    for dx in -erosionRadius...erosionRadius {
                        let ny = y + dy
                        let nx = x + dx
                        
                        if nx < 0 || nx >= width || ny < 0 || ny >= height {
                            isKept = false
                            break
                        }
                        
                        if originalData[ny * width + nx] <= 50 {
                            isKept = false
                            break
                        }
                    }
                    if !isKept { break }
                }
                
                erodedData[y * width + x] = isKept ? originalData[y * width + x] : 0
            }
        }
        
        // Create eroded image
        guard let erodedContext = CGContext(data: &erodedData, width: width, height: height,
                                           bitsPerComponent: 8, bytesPerRow: width,
                                           space: colorSpace, bitmapInfo: CGImageAlphaInfo.none.rawValue) else {
            return maskImage
        }
        guard let erodedCGImage = erodedContext.makeImage() else { return maskImage }
        
        return UIImage(cgImage: erodedCGImage)
    }
    
    private func extractSkeletonSamples(mask: UIImage, viewSize: CGSize) -> [CrackSample2D] {
        guard let cgImage = mask.cgImage else { return [] }
        let width = cgImage.width
        let height = cgImage.height
        
        let colorSpace = CGColorSpaceCreateDeviceGray()
        var rawData = [UInt8](repeating: 0, count: width * height)
        guard let context = CGContext(data: &rawData, width: width, height: height,
                                bitsPerComponent: 8, bytesPerRow: width,
                                space: colorSpace, bitmapInfo: CGImageAlphaInfo.none.rawValue) else { return [] }
        
        context.draw(cgImage, in: CGRect(x: 0, y: 0, width: width, height: height))
        
        let imageAspect = CGFloat(width) / CGFloat(height)
        let viewAspect = viewSize.width / viewSize.height
        
        var scale: CGFloat
        var xOffset: CGFloat = 0
        var yOffset: CGFloat = 0
        
        if imageAspect > viewAspect {
            scale = viewSize.height / CGFloat(height)
            let scaledWidth = CGFloat(width) * scale
            xOffset = (scaledWidth - viewSize.width) / 2
        } else {
            scale = viewSize.width / CGFloat(width)
            let scaledHeight = CGFloat(height) * scale
            yOffset = (scaledHeight - viewSize.height) / 2
        }
        
        func mapToView(_ px: Int, _ py: Int) -> CGPoint {
            return CGPoint(x: CGFloat(px) * scale - xOffset, y: CGFloat(py) * scale - yOffset)
        }
        
        var minX = width, maxX = 0, minY = height, maxY = 0
        var whitePixels: [Int: [Int]] = [:] // key: Y, value: array of Xs 
        var whitePixelsX: [Int: [Int]] = [:] // key: X, value: array of Ys 
        
        for y in 0..<height {
            for x in 0..<width {
                if rawData[y * width + x] > 50 { // Threshold for mask
                    minX = min(minX, x)
                    maxX = max(maxX, x)
                    minY = min(minY, y)
                    maxY = max(maxY, y)
                    
                    whitePixels[y, default: []].append(x)
                    whitePixelsX[x, default: []].append(y)
                }
            }
        }
        
        var samples: [CrackSample2D] = []
        let isVertical = (maxY - minY) >= (maxX - minX)
        let step = isVertical ? max(1, (maxY - minY) / 30) : max(1, (maxX - minX) / 30)
        
        if isVertical {
            for y in stride(from: minY, through: maxY, by: step) {
                guard let xs = whitePixels[y], !xs.isEmpty else { continue }
                let left = xs.min()!
                let right = xs.max()!
                let midX = (left + right) / 2
                
                samples.append(CrackSample2D(
                    center: mapToView(midX, y),
                    edge1: mapToView(left, y),
                    edge2: mapToView(right, y)
                ))
            }
        } else {
            for x in stride(from: minX, through: maxX, by: step) {
                guard let ys = whitePixelsX[x], !ys.isEmpty else { continue }
                let top = ys.min()!
                let bottom = ys.max()!
                let midY = (top + bottom) / 2
                
                samples.append(CrackSample2D(
                    center: mapToView(x, midY),
                    edge1: mapToView(x, top),
                    edge2: mapToView(x, bottom)
                ))
            }
        }
        return samples
    }
    
    private func calculateMetrics(from samples: [CrackSample3D], isLidar: Bool, cameraPosition: simd_float4x4) throws -> CrackMetrics {
        guard samples.count >= 5 else { throw MeasurementError.unstableFrame }
        
        // ── 1. Estimate the Surface Normal of the wall ──
        // Use 3 well-spaced center points to fit a plane via cross product.
        // This lets us project all measurements *onto* the wall surface,
        // eliminating perspective distortion from angled scans.
        let p0 = samples[0].center
        let p1 = samples[samples.count / 2].center
        let p2 = samples[samples.count - 1].center
        
        let v1 = p1 - p0
        let v2 = p2 - p0
        var surfaceNormal = simd_cross(v1, v2)
        
        // If the crack is nearly straight (cross product ≈ zero), fall back
        // to camera forward direction as the surface normal
        let normalLen = simd_length(surfaceNormal)
        if normalLen < 1e-6 {
            // Use camera's -Z axis (forward) as approximate wall normal
            let camForward = simd_float3(
                -cameraPosition.columns.2.x,
                -cameraPosition.columns.2.y,
                -cameraPosition.columns.2.z
            )
            surfaceNormal = simd_normalize(camForward)
        } else {
            surfaceNormal = simd_normalize(surfaceNormal)
        }
        
        let cameraCoords = simd_float3(
            cameraPosition.columns.3.x,
            cameraPosition.columns.3.y,
            cameraPosition.columns.3.z
        )
        
        var totalLength: Float = 0
        var widths: [Float] = []
        var smoothedCenters: [simd_float3] = [samples[0].center]
        
        for i in 1..<samples.count {
            let current = samples[i]
            let prev = samples[i - 1]
            
            // Reject points > 1.5m from camera
            let distToCam = simd_distance(cameraCoords, current.center)
            if distToCam > 1.5 {
                throw MeasurementError.tooFar
            }
            
            // ── 2. Normalize Length: project segment onto the wall plane ──
            let segment = current.center - prev.center
            let flatSegment = segment - (simd_dot(segment, surfaceNormal) * surfaceNormal)
            let segmentLength = simd_length(flatSegment)
            
            // Ignore erratic > 20cm jumps between adjacent samples
            if segmentLength < 0.2 {
                totalLength += segmentLength
                
                // ── 3. Normalize Width: project edge vector onto the wall plane ──
                let wVector = current.edge1 - current.edge2
                let flatWidth = wVector - (simd_dot(wVector, surfaceNormal) * surfaceNormal)
                widths.append(simd_length(flatWidth))
                
                smoothedCenters.append(current.center)
            }
        }
        
        guard smoothedCenters.count >= 5 else { throw MeasurementError.unstableFrame }
        
        // ── 4. Statistical Cleaning: Median width ──
        // Median ignores outlier "blips" from mask edge noise,
        // giving a far more stable reading than average.
        widths.sort()
        let medianWidth: Float
        if widths.isEmpty {
            medianWidth = 0.001
        } else {
            medianWidth = max(widths[widths.count / 2], 0.001)
        }
        
        // Confidence: LiDAR is inherently more precise than raycast
        let baseConf: Float = isLidar ? 0.98 : 0.70
        let noisePenalty = Float(samples.count - smoothedCenters.count) * 0.03
        let confidence = max(0.1, baseConf - noisePenalty)
        
        print(" Metrics — L: \(Int(totalLength * 1000))mm, W(median): \(Int(medianWidth * 1000))mm, conf: \(String(format: "%.0f", confidence * 100))%, normal: \(surfaceNormal)")
        
        return CrackMetrics(
            length: totalLength,
            width: medianWidth,
            confidence: confidence,
            points3D: smoothedCenters
        )
    }
}
