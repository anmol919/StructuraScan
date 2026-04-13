//
//  ARCrackScannerViewController.swift
//  StructuraScan
//
//  Created by Vasu_SKH on 13/02/26.
//  
//

import UIKit
import ARKit
import Vision
import CoreML
import Accelerate

// MARK: - Scan Result Model (Codable for persistence)
struct ARScanResult: Codable {
    let imageData: Data
    let length: Double      // in meters
    let width: Double
    let depth: Double
    let transform: simd_float4x4   // 3D position + orientation
    /// Temporary UUID linking this result to a saved CrackAnchor / ARWorldMap.
    /// Callers should reassociate to the real inspection UUID once created.
    let anchorID: UUID?
}

// MARK: - Codable conformance for simd_float4x4
extension simd_float4x4: Codable {
    public init(from decoder: Decoder) throws {
        var container = try decoder.unkeyedContainer()
        let cols = try container.decode([SIMD4<Float>].self)
        self.init(cols[0], cols[1], cols[2], cols[3])
    }
    public func encode(to encoder: Encoder) throws {
        var container = encoder.unkeyedContainer()
        try container.encode([columns.0, columns.1, columns.2, columns.3])
    }
}

// MARK: - Main View Controller
class ARCrackScannerViewController: UIViewController, ARSCNViewDelegate {

    // UI Elements
    private var sceneView = ARSCNView()
    var onScanCompleted: ((ARScanResult) -> Void)?
    private var captureButton: UIButton!
    private let boundingBoxOverlay = UIView()
    private let boundingBoxLayer = CAShapeLayer()
    private let dimensionLabel = UILabel()
    private var nearbyInfoButton: UIButton?

    // Frame skipping for performance
    private var frameCounter = 0
    private let processEveryNFrames = 3

    // Model & Vision
    private var visionModel: VNCoreMLModel?
    private var isProcessing = false

    // Bounding box smoothing
    private var lastBoundingBox: CGRect?
    private let smoothingFactor: CGFloat = 0.3
    private let maskThreshold: Float = 0.03
    private let minConfidence: Float = 0.05
    private let minDetectedPixels = 30

    // 3D points of the current crack (for PCA & transform)
    private var currentCrackPoints: [SIMD3<Float>] = []
    private var currentBackgroundPoints: [SIMD3<Float>] = []

    // Temporal point history (kept small to avoid memory spikes)
    private var crackPointHistory: [[SIMD3<Float>]] = []
    private var backgroundPointHistory: [[SIMD3<Float>]] = []
    private let maxHistoryFrames = 2

    // Estimated distance to surface (for non-LiDAR fallback)
    private var estimatedDistance: Float = 0.5

    // Persistence
    private var savedCracks: [ARScanResult] = []
    private var nearbyCrack: ARScanResult?

    // Reusable CIContext (avoid re-creating per frame)
    private let ciContext = CIContext(options: [.useSoftwareRenderer: false])

    // Cached viewport size (updated on main thread only)
    private var cachedViewportSize: CGSize = .zero

    // File-based storage instead of UserDefaults (which has a ~4MB limit)
    private var cracksFileURL: URL {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
        return docs.appendingPathComponent("SavedCracks.json")
    }
    private let maxSavedCracks = 5

    // MARK: - Lifecycle
    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .black

        sceneView.translatesAutoresizingMaskIntoConstraints = false
        sceneView.delegate = self
        view.addSubview(sceneView)

        NSLayoutConstraint.activate([
            sceneView.topAnchor.constraint(equalTo: view.topAnchor),
            sceneView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            sceneView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            sceneView.trailingAnchor.constraint(equalTo: view.trailingAnchor)
        ])

        setupOverlay()
        setupCaptureButton()
        setupTopControls()
        loadModel()
        loadSavedCracks()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        let config = ARWorldTrackingConfiguration()
        if ARWorldTrackingConfiguration.supportsFrameSemantics(.sceneDepth) {
            config.frameSemantics.insert(.sceneDepth)
        }
        if ARWorldTrackingConfiguration.supportsFrameSemantics(.smoothedSceneDepth) {
            config.frameSemantics.insert(.smoothedSceneDepth)
        }
        sceneView.session.run(config)
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        sceneView.session.pause()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        boundingBoxOverlay.frame = sceneView.bounds
        boundingBoxLayer.frame = boundingBoxOverlay.bounds
        cachedViewportSize = sceneView.bounds.size
    }

    // MARK: - UI Setup
    private func setupOverlay() {
        boundingBoxOverlay.frame = sceneView.bounds
        boundingBoxOverlay.backgroundColor = .clear
        boundingBoxOverlay.isUserInteractionEnabled = false
        boundingBoxOverlay.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        sceneView.addSubview(boundingBoxOverlay)

        boundingBoxLayer.frame = boundingBoxOverlay.bounds
        boundingBoxLayer.strokeColor = UIColor.systemGreen.cgColor
        boundingBoxLayer.lineWidth = 4
        boundingBoxLayer.fillColor = UIColor.clear.cgColor
        boundingBoxLayer.lineDashPattern = [10, 5]
        boundingBoxLayer.contentsScale = UIScreen.main.scale
        boundingBoxOverlay.layer.addSublayer(boundingBoxLayer)

        dimensionLabel.font = UIFont.boldSystemFont(ofSize: 16)
        dimensionLabel.textColor = .white
        dimensionLabel.backgroundColor = UIColor.black.withAlphaComponent(0.7)
        dimensionLabel.layer.cornerRadius = 8
        dimensionLabel.clipsToBounds = true
        dimensionLabel.textAlignment = .center
        dimensionLabel.numberOfLines = 0
        dimensionLabel.isHidden = true
        boundingBoxOverlay.addSubview(dimensionLabel)
    }

    private func setupTopControls() {
        let closeButton = UIButton(type: .system)
        closeButton.translatesAutoresizingMaskIntoConstraints = false
        closeButton.setImage(UIImage(systemName: "xmark"), for: .normal)
        closeButton.tintColor = .white
        closeButton.addTarget(self, action: #selector(closeScanner), for: .touchUpInside)
        view.addSubview(closeButton)

        NSLayoutConstraint.activate([
            closeButton.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 20),
            closeButton.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 10),
            closeButton.widthAnchor.constraint(equalToConstant: 40),
            closeButton.heightAnchor.constraint(equalToConstant: 40)
        ])
    }

    @objc private func closeScanner() {
        dismiss(animated: true)
    }

    private func setupCaptureButton() {
        let outerCircle = UIView()
        outerCircle.translatesAutoresizingMaskIntoConstraints = false
        outerCircle.layer.cornerRadius = 35
        outerCircle.layer.borderWidth = 5
        outerCircle.layer.borderColor = UIColor.white.cgColor
        outerCircle.backgroundColor = .clear
        view.addSubview(outerCircle)

        NSLayoutConstraint.activate([
            outerCircle.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            outerCircle.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -30),
            outerCircle.widthAnchor.constraint(equalToConstant: 70),
            outerCircle.heightAnchor.constraint(equalToConstant: 70)
        ])

        captureButton = UIButton(type: .custom)
        captureButton.translatesAutoresizingMaskIntoConstraints = false
        captureButton.layer.cornerRadius = 30
        captureButton.backgroundColor = .white
        captureButton.addTarget(self, action: #selector(capturePressed), for: .touchUpInside)
        outerCircle.addSubview(captureButton)

        NSLayoutConstraint.activate([
            captureButton.centerXAnchor.constraint(equalTo: outerCircle.centerXAnchor),
            captureButton.centerYAnchor.constraint(equalTo: outerCircle.centerYAnchor),
            captureButton.widthAnchor.constraint(equalToConstant: 60),
            captureButton.heightAnchor.constraint(equalToConstant: 60)
        ])
    }

    // MARK: - Model Loading
    private func loadModel() {
        do {
            let model = try YOLOv8_crack_seg(configuration: MLModelConfiguration())
            visionModel = try VNCoreMLModel(for: model.model)
        } catch {
            print("Model load failed: \(error)")
        }
    }

    // MARK: - Persistence (file-based, NOT UserDefaults)
    private func loadSavedCracks() {
        // Clear corrupted UserDefaults data if it exists
        if UserDefaults.standard.data(forKey: "SavedCracks") != nil {
            UserDefaults.standard.removeObject(forKey: "SavedCracks")
            print("Cleared corrupted SavedCracks from UserDefaults")
        }

        guard FileManager.default.fileExists(atPath: cracksFileURL.path),
              let data = try? Data(contentsOf: cracksFileURL),
              let cracks = try? JSONDecoder().decode([ARScanResult].self, from: data) else {
            savedCracks = []
            return
        }
        // Keep only the most recent cracks
        savedCracks = Array(cracks.suffix(maxSavedCracks))
    }

    private func saveScanResult(_ result: ARScanResult) {
        savedCracks.append(result)
        // Keep only the most recent N cracks to prevent unbounded growth
        if savedCracks.count > maxSavedCracks {
            savedCracks = Array(savedCracks.suffix(maxSavedCracks))
        }
        if let data = try? JSONEncoder().encode(savedCracks) {
            try? data.write(to: cracksFileURL, options: .atomic)
        }
    }

    // MARK: - AR Frame Processing
    func renderer(_ renderer: SCNSceneRenderer, updateAtTime time: TimeInterval) {
        frameCounter += 1
        guard frameCounter % processEveryNFrames == 0 else { return }

        guard let frame = sceneView.session.currentFrame,
              !isProcessing,
              let model = visionModel else { return }

        isProcessing = true

        let fpDist = estimateDistanceFromFeaturePoints(frame: frame)
        if fpDist > 0 { estimatedDistance = fpDist }

        let pixelBuffer = frame.capturedImage

        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            autoreleasepool {
                self?.processFrame(pixelBuffer: pixelBuffer, frame: frame, model: model)
            }
        }

        checkNearbyCracks(frame: frame)
    }

    private func processFrame(pixelBuffer: CVPixelBuffer, frame: ARFrame, model: VNCoreMLModel) {
        let request = VNCoreMLRequest(model: model) { [weak self] request, error in
            autoreleasepool {
                defer { self?.isProcessing = false }
                guard let self = self else { return }

                if let error = error {
                    print("Vision error: \(error)")
                    return
                }

                guard let observation = request.results?.first as? VNCoreMLFeatureValueObservation,
                      let multiArray = observation.featureValue.multiArrayValue,
                      multiArray.dataType == .float32 else {
                    return
                }

                self.processMask(multiArray, frame: frame)
            }
        }

        request.imageCropAndScaleOption = .scaleFill
        let handler = VNImageRequestHandler(cvPixelBuffer: pixelBuffer,
                                            orientation: .up,
                                            options: [:])
        do {
            try handler.perform([request])
        } catch {
            print("Handler error: \(error)")
            isProcessing = false
        }
    }

    // MARK: - Mask Processing
    private func processMask(_ mask: MLMultiArray, frame: ARFrame) {
        let height = mask.shape[2].intValue
        let width = mask.shape[3].intValue
        let ptr = mask.dataPointer.bindMemory(to: Float32.self, capacity: height * width)

        var minX = width, minY = height, maxX = 0, maxY = 0
        var detectedCount = 0
        var maxValue: Float = 0

        for y in 0..<height {
            for x in 0..<width {
                let value = ptr[y * width + x]
                maxValue = max(maxValue, value)
                if value > maskThreshold {
                    detectedCount += 1
                    minX = min(minX, x); minY = min(minY, y)
                    maxX = max(maxX, x); maxY = max(maxY, y)
                }
            }
        }

        let totalPixels = height * width
        print("Mask stats — pixels: \(detectedCount), max: \(maxValue), ratio: \(String(format: "%.3f", Float(detectedCount) / Float(totalPixels)))")
        let detectedRatio = Float(detectedCount) / Float(totalPixels)

        // Reject: too few pixels, low confidence, or too many pixels (noise)
        guard detectedCount > minDetectedPixels,
              maxValue >= minConfidence,
              detectedRatio < 0.4 else {
            DispatchQueue.main.async {
                self.boundingBoxLayer.path = nil
                self.lastBoundingBox = nil
                self.dimensionLabel.isHidden = true
                self.currentCrackPoints = []
                self.currentBackgroundPoints = []
            }
            return
        }

        // Aspect ratio check: real cracks are elongated, not square blobs
        let bbWidth = CGFloat(maxX - minX)
        let bbHeight = CGFloat(maxY - minY)
        let aspectRatio = max(bbWidth, bbHeight) / max(1, min(bbWidth, bbHeight))
        guard aspectRatio > 1.2 else {
            DispatchQueue.main.async {
                self.boundingBoxLayer.path = nil
                self.lastBoundingBox = nil
                self.dimensionLabel.isHidden = true
            }
            return
        }

        var normRect = CGRect(
            x: CGFloat(minX) / CGFloat(width),
            y: CGFloat(minY) / CGFloat(height),
            width: CGFloat(maxX - minX) / CGFloat(width),
            height: CGFloat(maxY - minY) / CGFloat(height)
        )

        let padding: CGFloat = 0.02
        normRect = normRect.insetBy(dx: normRect.width * padding,
                                    dy: normRect.height * padding)

        // Sample 3D points (crack + background ring) with reduced count
        let (crackPoints, backgroundPoints) = samplePointsInMask(
            mask, threshold: maskThreshold, frame: frame,
            maxPoints: 60, backgroundRingWidth: 8
        )

        // Screen-space estimation as fallback
        let screenSpaceDims = screenSpaceEstimation(normRect: normRect, frame: frame)

        DispatchQueue.main.async {
            self.updatePointHistory(crack: crackPoints, background: backgroundPoints)
            self.currentCrackPoints = self.averagedCrackPoints()
            self.currentBackgroundPoints = self.averagedBackgroundPoints()

            let viewportSize = self.sceneView.bounds.size
            var viewRect = CGRect(
                x: normRect.origin.x * viewportSize.width,
                y: (1 - normRect.origin.y - normRect.height) * viewportSize.height,
                width: normRect.width * viewportSize.width,
                height: normRect.height * viewportSize.height
            )

            if let last = self.lastBoundingBox {
                let s = self.smoothingFactor
                viewRect = CGRect(
                    x: last.origin.x * (1 - s) + viewRect.origin.x * s,
                    y: last.origin.y * (1 - s) + viewRect.origin.y * s,
                    width: last.width * (1 - s) + viewRect.width * s,
                    height: last.height * (1 - s) + viewRect.height * s
                )
            }

            self.lastBoundingBox = viewRect
            self.boundingBoxLayer.path = UIBezierPath(rect: viewRect).cgPath

            // Use PCA on averaged points if available; otherwise screen-space
            if !self.currentCrackPoints.isEmpty,
               let pcaDims = self.dimensionsFromPCA(points: self.currentCrackPoints) {
                self.updateDimensionLabel(
                    length: pcaDims.length, width: pcaDims.width,
                    confidence: maxValue, screenRect: viewRect
                )
            } else {
                self.updateDimensionLabel(
                    length: screenSpaceDims.length, width: screenSpaceDims.width,
                    confidence: maxValue, screenRect: viewRect, estimated: true
                )
            }
        }
    }

    // MARK: - Temporal Point Averaging
    private func updatePointHistory(crack: [SIMD3<Float>], background: [SIMD3<Float>]) {
        crackPointHistory.append(crack)
        if crackPointHistory.count > maxHistoryFrames { crackPointHistory.removeFirst() }
        backgroundPointHistory.append(background)
        if backgroundPointHistory.count > maxHistoryFrames { backgroundPointHistory.removeFirst() }
    }

    private func averagedCrackPoints() -> [SIMD3<Float>] {
        return crackPointHistory.flatMap { $0 }
    }

    private func averagedBackgroundPoints() -> [SIMD3<Float>] {
        return backgroundPointHistory.flatMap { $0 }
    }

    // MARK: - 3D Point Sampling (Crack + Background Ring)
    private func samplePointsInMask(_ mask: MLMultiArray,
                                    threshold: Float,
                                    frame: ARFrame,
                                    maxPoints: Int = 60,
                                    backgroundRingWidth: Int = 8) -> (crack: [SIMD3<Float>], background: [SIMD3<Float>]) {
        let height = mask.shape[2].intValue
        let width = mask.shape[3].intValue
        let ptr = mask.dataPointer.bindMemory(to: Float32.self, capacity: height * width)

        // Compute crack bounding box
        var cMinX = width, cMinY = height, cMaxX = 0, cMaxY = 0
        for y in 0..<height {
            for x in 0..<width {
                if ptr[y * width + x] > threshold {
                    cMinX = min(cMinX, x); cMinY = min(cMinY, y)
                    cMaxX = max(cMaxX, x); cMaxY = max(cMaxY, y)
                }
            }
        }

        let bgMinX = max(0, cMinX - backgroundRingWidth)
        let bgMaxX = min(width - 1, cMaxX + backgroundRingWidth)
        let bgMinY = max(0, cMinY - backgroundRingWidth)
        let bgMaxY = min(height - 1, cMaxY + backgroundRingWidth)

        var crackIndices = [(Int, Int)]()
        var bgIndices = [(Int, Int)]()

        for y in bgMinY...bgMaxY {
            for x in bgMinX...bgMaxX {
                if ptr[y * width + x] > threshold {
                    crackIndices.append((x, y))
                } else {
                    bgIndices.append((x, y))
                }
            }
        }

        // Subsample to limit memory
        if crackIndices.count > maxPoints {
            crackIndices.shuffle()
            crackIndices = Array(crackIndices.prefix(maxPoints))
        }
        let bgMax = maxPoints / 2 // fewer background points needed
        if bgIndices.count > bgMax {
            bgIndices.shuffle()
            bgIndices = Array(bgIndices.prefix(bgMax))
        }

        let viewportSize = cachedViewportSize
        let camera = frame.camera
        let intrinsics = camera.intrinsics
        let imageRes = camera.imageResolution
        let camTransform = camera.transform
        let camPos = SIMD3<Float>(camTransform.columns.3.x,
                                   camTransform.columns.3.y,
                                   camTransform.columns.3.z)

        if frame.sceneDepth?.depthMap == nil {
            let fpDist = estimateDistanceFromFeaturePoints(frame: frame)
            if fpDist > 0 { estimatedDistance = fpDist }
        }

        func unproject(_ indices: [(Int, Int)]) -> [SIMD3<Float>] {
            var pts = [SIMD3<Float>]()
            pts.reserveCapacity(indices.count)
            for (mx, my) in indices {
                let normX = CGFloat(mx) / CGFloat(width)
                let normY = CGFloat(my) / CGFloat(height)
                let screenPt = CGPoint(x: normX * viewportSize.width,
                                       y: (1.0 - normY) * viewportSize.height)

                let depth: Float
                if let dm = frame.sceneDepth?.depthMap {
                    let d = depthAt(screenPoint: screenPt, depthMap: dm)
                    depth = d > 0 ? d : estimatedDistance
                } else {
                    depth = estimatedDistance
                }
                guard depth > 0 else { continue }

                let imgX = Float(screenPt.x / viewportSize.width) * Float(imageRes.width)
                let imgY = Float(screenPt.y / viewportSize.height) * Float(imageRes.height)
                let xCam = (imgX - intrinsics[2][0]) / intrinsics[0][0]
                let yCam = (imgY - intrinsics[2][1]) / intrinsics[1][1]
                let ray = simd_normalize(camTransform.rotation * SIMD3<Float>(xCam, yCam, 1.0))
                pts.append(camPos + ray * depth)
            }
            return pts
        }

        return (unproject(crackIndices), unproject(bgIndices))
    }

    // MARK: - Feature-Point Distance Estimation
    private func estimateDistanceFromFeaturePoints(frame: ARFrame) -> Float {
        guard let rawPoints = frame.rawFeaturePoints?.points, !rawPoints.isEmpty else { return 0 }
        let camPos = SIMD3<Float>(frame.camera.transform.columns.3.x,
                                   frame.camera.transform.columns.3.y,
                                   frame.camera.transform.columns.3.z)
        let distances = rawPoints.map { simd_distance(camPos, $0) }.sorted()
        let halfCount = max(1, distances.count / 2)
        return distances[min(halfCount / 2, distances.count - 1)]
    }

    // MARK: - Screen-Space Estimation (fallback)
    private func screenSpaceEstimation(normRect: CGRect, frame: ARFrame) -> (length: Float, width: Float) {
        let camera = frame.camera
        let intrinsics = camera.intrinsics
        let imageRes = camera.imageResolution
        let dist = estimatedDistance > 0 ? estimatedDistance : 0.5

        let pixelW = Float(normRect.width) * Float(imageRes.width)
        let pixelH = Float(normRect.height) * Float(imageRes.height)
        let realW = (pixelW / intrinsics[0][0]) * dist
        let realH = (pixelH / intrinsics[1][1]) * dist

        return (max(realW, realH), min(realW, realH))
    }

    private func depthAt(screenPoint: CGPoint, depthMap: CVPixelBuffer) -> Float {
        CVPixelBufferLockBaseAddress(depthMap, .readOnly)
        defer { CVPixelBufferUnlockBaseAddress(depthMap, .readOnly) }

        let w = CVPixelBufferGetWidth(depthMap)
        let h = CVPixelBufferGetHeight(depthMap)
        let vpSize = cachedViewportSize
        let dx = Int((screenPoint.x / vpSize.width) * CGFloat(w))
        let dy = Int((screenPoint.y / vpSize.height) * CGFloat(h))

        guard dx >= 0, dx < w, dy >= 0, dy < h else { return 0 }

        let row = CVPixelBufferGetBaseAddress(depthMap)!
            .advanced(by: dy * CVPixelBufferGetBytesPerRow(depthMap))
        return row.assumingMemoryBound(to: Float32.self)[dx]
    }

    // MARK: - PCA for Crack Dimensions
    private func dimensionsFromPCA(points: [SIMD3<Float>]) -> (length: Float, width: Float)? {
        guard points.count >= 3 else { return nil }

        let mean = points.reduce(SIMD3<Float>(0,0,0), +) / Float(points.count)
        var cov = [[Float]](repeating: [Float](repeating: 0, count: 3), count: 3)
        for p in points {
            let d = p - mean
            cov[0][0] += d.x * d.x; cov[0][1] += d.x * d.y; cov[0][2] += d.x * d.z
            cov[1][0] += d.y * d.x; cov[1][1] += d.y * d.y; cov[1][2] += d.y * d.z
            cov[2][0] += d.z * d.x; cov[2][1] += d.z * d.y; cov[2][2] += d.z * d.z
        }
        let n = Float(points.count)
        cov = cov.map { $0.map { $0 / n } }

        let (eigenvalues, eigenvectors) = eigenDecompositionSymmetric3x3(cov)
        guard eigenvalues.count == 3 else { return nil }

        let axis1 = SIMD3<Float>(eigenvectors[0][0], eigenvectors[0][1], eigenvectors[0][2])
        let axis2 = SIMD3<Float>(eigenvectors[1][0], eigenvectors[1][1], eigenvectors[1][2])

        var proj1 = points.map { dot($0 - mean, axis1) }.sorted()
        var proj2 = points.map { dot($0 - mean, axis2) }.sorted()

        let p10 = Int(Float(proj1.count) * 0.1)
        let p90 = Int(Float(proj1.count) * 0.9)

        let length = proj1[p90] - proj1[p10]

        let p10w = Int(Float(proj2.count) * 0.1)
        let p90w = Int(Float(proj2.count) * 0.9)

        let width = proj2[p90w] - proj2[p10w]

        return (length, width)
    }

    /// Eigen decomposition for a 3×3 symmetric matrix using LAPACK ssyev_
    private func eigenDecompositionSymmetric3x3(_ matrix: [[Float]]) -> (values: [Float], vectors: [[Float]]) {
        var A: [Float] = [
            matrix[0][0], matrix[1][0], matrix[2][0],
            matrix[0][1], matrix[1][1], matrix[2][1],
            matrix[0][2], matrix[1][2], matrix[2][2]
        ]
        var N = Int32(3)
        var lda = N
        var W = [Float](repeating: 0, count: 3)
        var WORK = [Float](repeating: 0, count: 12)
        var LWORK = Int32(12)
        var INFO = Int32(0)
        var jobz: [CChar] = [86, 0] // 'V'
        var uplo: [CChar] = [85, 0] // 'U'

        A.withUnsafeMutableBufferPointer { aPtr in
            W.withUnsafeMutableBufferPointer { wPtr in
                WORK.withUnsafeMutableBufferPointer { workPtr in
                    ssyev_(&jobz, &uplo, &N, aPtr.baseAddress, &lda, wPtr.baseAddress,
                           workPtr.baseAddress, &LWORK, &INFO)
                }
            }
        }

        guard INFO == 0 else { return ([], []) }

        var vectors = [[Float]](repeating: [Float](repeating: 0, count: 3), count: 3)
        for i in 0..<3 {
            for j in 0..<3 {
                vectors[i][j] = A[j * 3 + i]
            }
        }
        return (W, vectors)
    }

    // MARK: - Plane Fitting for Depth
    private func fitPlane(points: [SIMD3<Float>]) -> (normal: SIMD3<Float>, centroid: SIMD3<Float>)? {
        guard points.count >= 3 else { return nil }
        let centroid = points.reduce(SIMD3<Float>(0,0,0), +) / Float(points.count)
        var cov = [[Float]](repeating: [Float](repeating: 0, count: 3), count: 3)
        for p in points {
            let d = p - centroid
            cov[0][0] += d.x * d.x; cov[0][1] += d.x * d.y; cov[0][2] += d.x * d.z
            cov[1][0] += d.y * d.x; cov[1][1] += d.y * d.y; cov[1][2] += d.y * d.z
            cov[2][0] += d.z * d.x; cov[2][1] += d.z * d.y; cov[2][2] += d.z * d.z
        }
        let n = Float(points.count)
        cov = cov.map { $0.map { $0 / n } }

        let (values, vectors) = eigenDecompositionSymmetric3x3(cov)
        guard values.count == 3 else { return nil }
        let minIdx = values.enumerated().min(by: { $0.element < $1.element })?.offset ?? 0
        let normal = SIMD3<Float>(vectors[minIdx][0], vectors[minIdx][1], vectors[minIdx][2])
        return (normal, centroid)
    }

    private func estimateDepth(crackPoints: [SIMD3<Float>], backgroundPoints: [SIMD3<Float>]) -> Float? {
        guard let (normal, centroid) = fitPlane(points: backgroundPoints) else { return nil }
        let distances = crackPoints.map { abs(dot($0 - centroid, normal)) }
        return distances.max()
    }

    // MARK: - Dimension Label
    private func updateDimensionLabel(length: Float, width: Float, confidence: Float,
                                      screenRect: CGRect, estimated: Bool = false) {
        let prefix = estimated ? "≈ " : ""
        let lengthM = String(format: "%@%.3f m", prefix, length)
        let widthM  = String(format: "%@%.3f m", prefix, width)
        let confStr = String(format: "%.2f", confidence)
        dimensionLabel.text = "L: \(lengthM)\nW: \(widthM)\nConf: \(confStr)"
        dimensionLabel.isHidden = false

        let labelSize = dimensionLabel.sizeThatFits(CGSize(width: 200, height: 100))
        let safeY = max(8, screenRect.minY - labelSize.height - 8)
        dimensionLabel.frame = CGRect(x: screenRect.minX, y: safeY,
                                      width: labelSize.width + 16,
                                      height: labelSize.height + 8)
    }

    // MARK: - Capture & Persistence
    @objc private func capturePressed() {
        guard let frame = sceneView.session.currentFrame,
              let boundingBox = lastBoundingBox else {
            let alert = UIAlertController(title: "No Crack Detected",
                                          message: "Please point the camera at a visible crack.",
                                          preferredStyle: .alert)
            alert.addAction(UIAlertAction(title: "OK", style: .default))
            present(alert, animated: true)
            return
        }

        // Downscale camera image to max 1200px wide to save memory
        let pixelBuffer = frame.capturedImage
        let ciImage = CIImage(cvPixelBuffer: pixelBuffer)
        guard let cgImage = ciContext.createCGImage(ciImage, from: ciImage.extent) else { return }
        let fullImage = UIImage(cgImage: cgImage, scale: 1.0, orientation: .right)

        let maxDim: CGFloat = 1200
        let scale = min(maxDim / fullImage.size.width, maxDim / fullImage.size.height, 1.0)
        let targetSize = CGSize(width: fullImage.size.width * scale,
                                height: fullImage.size.height * scale)

        let renderer = UIGraphicsImageRenderer(size: targetSize)
        let snapshot = renderer.image { ctx in
            fullImage.draw(in: CGRect(origin: .zero, size: targetSize))

            // Convert screen bounding box to camera image coordinates
            // using ARKit's display transform for correct rotation mapping
            let vpSize = self.cachedViewportSize
            guard vpSize.width > 0, vpSize.height > 0 else { return }

            let displayTransform = frame.displayTransform(
                for: .portrait, viewportSize: vpSize
            ).inverted()

            // Convert bounding box corners from viewport to normalized image UV
            let topLeft = CGPoint(
                x: boundingBox.minX / vpSize.width,
                y: boundingBox.minY / vpSize.height
            )
            let bottomRight = CGPoint(
                x: boundingBox.maxX / vpSize.width,
                y: boundingBox.maxY / vpSize.height
            )

            let imgTL = topLeft.applying(displayTransform)
            let imgBR = bottomRight.applying(displayTransform)

            let minX = min(imgTL.x, imgBR.x)
            let minY = min(imgTL.y, imgBR.y)
            let maxX = max(imgTL.x, imgBR.x)
            let maxY = max(imgTL.y, imgBR.y)

            let imgRect = CGRect(
                x: minX * targetSize.width,
                y: minY * targetSize.height,
                width: (maxX - minX) * targetSize.width,
                height: (maxY - minY) * targetSize.height
            )

            ctx.cgContext.setStrokeColor(UIColor.systemGreen.cgColor)
            ctx.cgContext.setLineWidth(4)
            ctx.cgContext.stroke(imgRect)
        }

        // Use JPEG instead of PNG — ~10x smaller
        guard let imageData = snapshot.jpegData(compressionQuality: 0.7) else { return }

        // Measurements from averaged 3D points
        let avgCrack = averagedCrackPoints()
        let avgBg = averagedBackgroundPoints()

        var length: Float = 0, width: Float = 0, depth: Float = 0
        var transform = frame.camera.transform

        if !avgCrack.isEmpty {
            if let dims = dimensionsFromPCA(points: avgCrack) {
                length = dims.length; width = dims.width
            }
            if let d = estimateDepth(crackPoints: avgCrack, backgroundPoints: avgBg) {
                depth = d
            }
            if let t = transformFromPoints(avgCrack) {
                transform = t
            }
        } else {
            let vpSize = cachedViewportSize
            let normRect = CGRect(
                x: boundingBox.origin.x / vpSize.width,
                y: 1.0 - (boundingBox.origin.y + boundingBox.height) / vpSize.height,
                width: boundingBox.width / vpSize.width,
                height: boundingBox.height / vpSize.height
            )
            let dims = screenSpaceEstimation(normRect: normRect, frame: frame)
            length = dims.length; width = dims.width
        }

        let result = ARScanResult(
            imageData: imageData,
            length: Double(length),
            width: Double(width),
            depth: Double(depth),
            transform: transform,
            anchorID: nil
        )

        saveScanResult(result)

        // Clear history to free memory before dismissing
        crackPointHistory.removeAll()
        backgroundPointHistory.removeAll()
        currentCrackPoints.removeAll()
        currentBackgroundPoints.removeAll()

        // Capture the ARWorldMap so the crack can be relocated later
        sceneView.session.getCurrentWorldMap { [weak self] worldMap, _ in
            if let worldMap = worldMap,
               let mapData = try? NSKeyedArchiver.archivedData(withRootObject: worldMap,
                                                               requiringSecureCoding: true) {
                AnchorStore.savePendingWorldMap(mapData)
            }
            DispatchQueue.main.async {
                self?.dismiss(animated: true) {
                    self?.onScanCompleted?(result)
                }
            }
        }
    }

    private func transformFromPoints(_ points: [SIMD3<Float>]) -> simd_float4x4? {
        guard points.count >= 3 else { return nil }
        let centroid = points.reduce(SIMD3<Float>(0,0,0), +) / Float(points.count)

        var cov = [[Float]](repeating: [Float](repeating: 0, count: 3), count: 3)
        for p in points {
            let d = p - centroid
            cov[0][0] += d.x * d.x; cov[0][1] += d.x * d.y; cov[0][2] += d.x * d.z
            cov[1][0] += d.y * d.x; cov[1][1] += d.y * d.y; cov[1][2] += d.y * d.z
            cov[2][0] += d.z * d.x; cov[2][1] += d.z * d.y; cov[2][2] += d.z * d.z
        }
        let n = Float(points.count)
        cov = cov.map { $0.map { $0 / n } }

        let (_, eigenvectors) = eigenDecompositionSymmetric3x3(cov)
        guard eigenvectors.count == 3 else { return nil }

        let a1 = SIMD3<Float>(eigenvectors[0][0], eigenvectors[0][1], eigenvectors[0][2])
        let a2 = SIMD3<Float>(eigenvectors[1][0], eigenvectors[1][1], eigenvectors[1][2])
        let a3 = SIMD3<Float>(eigenvectors[2][0], eigenvectors[2][1], eigenvectors[2][2])

        return simd_float4x4(
            SIMD4<Float>(a1.x, a2.x, a3.x, 0),
            SIMD4<Float>(a1.y, a2.y, a3.y, 0),
            SIMD4<Float>(a1.z, a2.z, a3.z, 0),
            SIMD4<Float>(centroid.x, centroid.y, centroid.z, 1)
        )
    }

    // MARK: - Proximity Detection for Saved Cracks
    private func checkNearbyCracks(frame: ARFrame) {
        let camPos = SIMD3<Float>(frame.camera.transform.columns.3.x,
                                   frame.camera.transform.columns.3.y,
                                   frame.camera.transform.columns.3.z)

        var closest: (dist: Float, crack: ARScanResult)? = nil
        for crack in savedCracks {
            let pos = SIMD3<Float>(crack.transform.columns.3.x,
                                   crack.transform.columns.3.y,
                                   crack.transform.columns.3.z)
            let d = simd_distance(camPos, pos)
            if d < 0.5, d < (closest?.dist ?? .greatestFiniteMagnitude) {
                closest = (d, crack)
            }
        }

        DispatchQueue.main.async {
            if let c = closest {
                self.showNearbyCrackInfo(c.crack)
            } else {
                self.hideNearbyCrackInfo()
            }
        }
    }

    private func showNearbyCrackInfo(_ crack: ARScanResult) {
        if nearbyInfoButton == nil {
            let button = UIButton(type: .system)
            button.setTitle(" View Crack Info", for: .normal)
            button.backgroundColor = .white
            button.setTitleColor(.systemBlue, for: .normal)
            button.layer.cornerRadius = 20
            button.frame = CGRect(x: 20, y: 100, width: 200, height: 40)
            button.addTarget(self, action: #selector(showCrackDetail), for: .touchUpInside)
            view.addSubview(button)
            nearbyInfoButton = button
        }
        nearbyCrack = crack
    }

    private func hideNearbyCrackInfo() {
        nearbyInfoButton?.removeFromSuperview()
        nearbyInfoButton = nil
        nearbyCrack = nil
    }

    @objc private func showCrackDetail() {
        guard let crack = nearbyCrack else { return }
        let detailVC = CrackDetailViewController()
        detailVC.crackResult = crack
        present(detailVC, animated: true)
    }
}

// MARK: - Helper Extensions
extension simd_float4x4 {
    var rotation: simd_float3x3 {
        return simd_float3x3(columns.0.xyz, columns.1.xyz, columns.2.xyz)
    }
}

extension SIMD4 where Scalar == Float {
    var xyz: SIMD3<Float> { return SIMD3<Float>(x, y, z) }
}

// MARK: - CrackDetailViewController
class CrackDetailViewController: UIViewController {
    var crackResult: ARScanResult?

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .white

        let imageView = UIImageView(frame: CGRect(x: 20, y: 100, width: view.bounds.width - 40, height: 300))
        imageView.contentMode = .scaleAspectFit
        if let data = crackResult?.imageData {
            imageView.image = UIImage(data: data)
        }
        view.addSubview(imageView)

        let label = UILabel(frame: CGRect(x: 20, y: 420, width: view.bounds.width - 40, height: 100))
        label.numberOfLines = 0
        label.textAlignment = .center
        if let crack = crackResult {
            label.text = String(format: "Length: %.3f m\nWidth: %.3f m\nDepth: %.3f m",
                                crack.length, crack.width, crack.depth)
        }
        view.addSubview(label)
    }
}
