//
//  CrackDetectionViewController.swift
//  StructuraScan
//
//  API-based capture flow.
//  User points → Taps Capture → Freezes frame → API Call → Shows BBox/Mask + Measurements → Save/Retake
//

import UIKit
import ARKit
import AVFoundation

class CrackDetectionViewController: UIViewController, ARSCNViewDelegate, ARSessionDelegate {

    var onScanCompleted: ((ARScanResult) -> Void)?
    var targetAnchor: CrackAnchor? // Set this when re-scanning

    // Relocalization State
    private var isRelocalized = false
    private var relocalizationMarkerNode: SCNNode?

    // MARK: - UI Elements
    private var sceneView: ARSCNView!
    private let boundingBoxOverlay = UIView()
    private let dimensionLabel = UILabel()
    private var captureButton: UIButton!
    private var outerRing: UIView!
    private var saveButton: UIButton!
    private var retakeButton: UIButton!
    private var statusLabel: UILabel!
    // Removed round activity indicator as per skeleton loading refactor

    // Mask overlay
    private var maskImageView: UIImageView!
    private var boxLayers: [CAShapeLayer] = []

    // MARK: - State
    private let ciContext = CIContext(options: [.useSoftwareRenderer: false])
    private var currentViewSize: CGSize = .zero
    private let modelInputSize = CGSize(width: 640, height: 640)

    // Capture state
    private var capturedFrame: ARFrame?
    private var capturedImage: UIImage?
    private var currentLength: Float = 0
    private var currentWidth: Float = 0
    private var startAnchor: ARAnchor?
    private var endAnchor: ARAnchor?
    private var capturedTransform: simd_float4x4 = matrix_identity_float4x4
    private var sentImageSize: CGSize = .zero
    private var frozenBoundingBox: CGRect?
    private var apiBBox: [CGFloat]?
    private var frozenLabelText: String = ""
    
    // Temporal smoothing: store last 3 detections for consistency check
    private var lastDetections: [CrackDetectionResult] = []
    private var lastLetterboxMetadata: LetterboxMetadata?

    // MARK: - Lifecycle
    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .black

        sceneView = ARSCNView(frame: view.bounds)
        sceneView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        sceneView.delegate = self
        sceneView.session.delegate = self
        view.addSubview(sceneView)

        setupOverlays()
        setupControls()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        checkCameraPermissionAndStart()
    }

    private func checkCameraPermissionAndStart() {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            startARSession()
        case .notDetermined:
            // The system will prompt when session.run() is called
            startARSession()
        case .denied, .restricted:
            dismiss(animated: true)
        @unknown default:
            dismiss(animated: true)
        }
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        sceneView.session.pause()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        currentViewSize = sceneView.bounds.size
        boundingBoxOverlay.frame = sceneView.bounds
    }

    override var prefersStatusBarHidden: Bool { true }
    deinit { print(" CrackDetectionVC deinit") }

    // MARK: - UI Setup
    private func setupOverlays() {
        maskImageView = UIImageView()
        maskImageView.contentMode = .scaleAspectFill
        maskImageView.clipsToBounds = true
        maskImageView.alpha = 0.4
        maskImageView.isUserInteractionEnabled = false
        maskImageView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(maskImageView)
        NSLayoutConstraint.activate([
            maskImageView.topAnchor.constraint(equalTo: view.topAnchor),
            maskImageView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            maskImageView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            maskImageView.trailingAnchor.constraint(equalTo: view.trailingAnchor)
        ])

        boundingBoxOverlay.frame = view.bounds
        boundingBoxOverlay.backgroundColor = .clear
        boundingBoxOverlay.isUserInteractionEnabled = false
        boundingBoxOverlay.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        view.addSubview(boundingBoxOverlay)

        dimensionLabel.font = .boldSystemFont(ofSize: 15)
        dimensionLabel.textColor = .white
        dimensionLabel.backgroundColor = UIColor.black.withAlphaComponent(0.7)
        dimensionLabel.layer.cornerRadius = 8
        dimensionLabel.clipsToBounds = true
        dimensionLabel.textAlignment = .center
        dimensionLabel.numberOfLines = 0
        dimensionLabel.isHidden = true
        boundingBoxOverlay.addSubview(dimensionLabel)
    }

    private func setupControls() {
        statusLabel = UILabel()
        statusLabel.translatesAutoresizingMaskIntoConstraints = false
        statusLabel.text = "  Point at crack & tap capture  "
        statusLabel.textColor = .white
        statusLabel.font = .systemFont(ofSize: 15, weight: .medium)
        statusLabel.textAlignment = .center
        statusLabel.backgroundColor = UIColor.black.withAlphaComponent(0.5)
        statusLabel.layer.cornerRadius = 12
        statusLabel.clipsToBounds = true
        view.addSubview(statusLabel)
        NSLayoutConstraint.activate([
            statusLabel.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 10),
            statusLabel.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            statusLabel.heightAnchor.constraint(equalToConstant: 34)
        ])

        // Removed UIActivityIndicatorView setup 


        let closeBtn = UIButton(type: .system)
        closeBtn.translatesAutoresizingMaskIntoConstraints = false
        closeBtn.setImage(UIImage(systemName: "xmark"), for: .normal)
        closeBtn.tintColor = .white
        closeBtn.backgroundColor = UIColor.black.withAlphaComponent(0.4)
        closeBtn.layer.cornerRadius = 20
        closeBtn.addTarget(self, action: #selector(closeTapped), for: .touchUpInside)
        view.addSubview(closeBtn)
        NSLayoutConstraint.activate([
            closeBtn.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            closeBtn.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 10),
            closeBtn.widthAnchor.constraint(equalToConstant: 40),
            closeBtn.heightAnchor.constraint(equalToConstant: 40)
        ])

        outerRing = UIView()
        outerRing.translatesAutoresizingMaskIntoConstraints = false
        outerRing.layer.cornerRadius = 37
        outerRing.layer.borderWidth = 5
        outerRing.layer.borderColor = UIColor.white.cgColor
        outerRing.backgroundColor = .clear
        view.addSubview(outerRing)
        NSLayoutConstraint.activate([
            outerRing.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            outerRing.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -30),
            outerRing.widthAnchor.constraint(equalToConstant: 74),
            outerRing.heightAnchor.constraint(equalToConstant: 74)
        ])

        captureButton = UIButton(type: .custom)
        captureButton.translatesAutoresizingMaskIntoConstraints = false
        captureButton.layer.cornerRadius = 30
        captureButton.backgroundColor = .white
        captureButton.addTarget(self, action: #selector(capturePressed), for: .touchUpInside)
        view.addSubview(captureButton)
        NSLayoutConstraint.activate([
            captureButton.centerXAnchor.constraint(equalTo: outerRing.centerXAnchor),
            captureButton.centerYAnchor.constraint(equalTo: outerRing.centerYAnchor),
            captureButton.widthAnchor.constraint(equalToConstant: 60),
            captureButton.heightAnchor.constraint(equalToConstant: 60)
        ])

        // Retake/Save Glass Buttons Implementation
        retakeButton = createGlassButton(title: "Retake", style: .grey)
        retakeButton.isHidden = true
        retakeButton.addTarget(self, action: #selector(retakeTapped), for: .touchUpInside)
        view.addSubview(retakeButton)
        
        saveButton = createGlassButton(title: "Save", style: .orange)
        saveButton.isHidden = true
        saveButton.addTarget(self, action: #selector(saveTapped), for: .touchUpInside)
        view.addSubview(saveButton)
        
        NSLayoutConstraint.activate([
            retakeButton.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 32),
            retakeButton.centerYAnchor.constraint(equalTo: outerRing.centerYAnchor),
            retakeButton.heightAnchor.constraint(equalToConstant: 44),
            retakeButton.widthAnchor.constraint(equalToConstant: 100),
            
            saveButton.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -32),
            saveButton.centerYAnchor.constraint(equalTo: outerRing.centerYAnchor),
            saveButton.heightAnchor.constraint(equalToConstant: 44),
            saveButton.widthAnchor.constraint(equalToConstant: 100)
        ])
    }
    
    private enum GlassButtonStyle {
        case grey, orange
    }
    
    private func createGlassButton(title: String, style: GlassButtonStyle) -> UIButton {
        let button = UIButton(type: .custom)
        button.translatesAutoresizingMaskIntoConstraints = false
        button.setTitle(title, for: .normal)
        button.titleLabel?.font = .systemFont(ofSize: 16, weight: .bold)
        button.setTitleColor(.white, for: .normal)
        
        let blurEffect = UIBlurEffect(style: .systemThinMaterialDark)
        let blurView = UIVisualEffectView(effect: blurEffect)
        blurView.isUserInteractionEnabled = false
        blurView.layer.cornerRadius = 22
        blurView.clipsToBounds = true
        blurView.translatesAutoresizingMaskIntoConstraints = false
        
        button.insertSubview(blurView, at: 0)
        
        // Add color overlay for tint
        let colorOverlay = UIView()
        colorOverlay.layer.cornerRadius = 22
        colorOverlay.isUserInteractionEnabled = false
        colorOverlay.translatesAutoresizingMaskIntoConstraints = false
        
        switch style {
        case .grey:
            colorOverlay.backgroundColor = UIColor.systemGray.withAlphaComponent(0.2)
        case .orange:
            let appOrange = UIColor(red: 245/255, green: 130/255, blue: 32/255, alpha: 1.0)
            colorOverlay.backgroundColor = appOrange.withAlphaComponent(0.4)
        }
        
        button.insertSubview(colorOverlay, at: 1)
        
        NSLayoutConstraint.activate([
            blurView.topAnchor.constraint(equalTo: button.topAnchor),
            blurView.bottomAnchor.constraint(equalTo: button.bottomAnchor),
            blurView.leadingAnchor.constraint(equalTo: button.leadingAnchor),
            blurView.trailingAnchor.constraint(equalTo: button.trailingAnchor),
            
            colorOverlay.topAnchor.constraint(equalTo: button.topAnchor),
            colorOverlay.bottomAnchor.constraint(equalTo: button.bottomAnchor),
            colorOverlay.leadingAnchor.constraint(equalTo: button.leadingAnchor),
            colorOverlay.trailingAnchor.constraint(equalTo: button.trailingAnchor)
        ])
        
        return button
    }

    private func startARSession() {
        let c = ARWorldTrackingConfiguration()
        if ARWorldTrackingConfiguration.supportsFrameSemantics(.sceneDepth) {
            c.frameSemantics.insert(.sceneDepth)
        }
        if ARWorldTrackingConfiguration.supportsFrameSemantics(.smoothedSceneDepth) {
            c.frameSemantics.insert(.smoothedSceneDepth)
        }
        if ARWorldTrackingConfiguration.supportsSceneReconstruction(.mesh) {
            c.sceneReconstruction = .mesh
        }

        if let target = targetAnchor {
            // Relocalization mode
            captureButton.isEnabled = false
            captureButton.alpha = 0.5
            outerRing.layer.borderColor = UIColor.white.cgColor
            
            let mapURL = AnchorStore.shared.worldMapURL(for: target.inspectionID)
            if let mapData = try? Data(contentsOf: mapURL),
               let worldMap = try? NSKeyedUnarchiver.unarchivedObject(ofClass: ARWorldMap.self, from: mapData) {
                c.initialWorldMap = worldMap
                statusLabel.text = "  Slowly move camera to find the original location...  "
                statusLabel.backgroundColor = UIColor.systemOrange.withAlphaComponent(0.7)
            } else {
                statusLabel.text = "  No saved map found. Capturing as new.  "
                captureButton.isEnabled = true
                captureButton.alpha = 1.0
            }
        } else {
            // Standard mode
            statusLabel.text = "  Point at crack & tap capture  "
            captureButton.isEnabled = true
            captureButton.alpha = 1.0
        }

        sceneView.session.run(c, options: [.resetTracking, .removeExistingAnchors])
        
        // Enable continuous auto-focus so the live camera feed stays sharp
        enableContinuousAutoFocus()
    }
    
    /// Configures the underlying AVCaptureDevice for continuous auto-focus
    /// so the camera doesn't produce a blurry live preview.
    private func enableContinuousAutoFocus() {
        guard let device = AVCaptureDevice.default(for: .video) else { return }
        do {
            try device.lockForConfiguration()
            if device.isFocusModeSupported(.continuousAutoFocus) {
                device.focusMode = .continuousAutoFocus
            }
            if device.isExposureModeSupported(.continuousAutoExposure) {
                device.exposureMode = .continuousAutoExposure
            }
            if device.isWhiteBalanceModeSupported(.continuousAutoWhiteBalance) {
                device.whiteBalanceMode = .continuousAutoWhiteBalance
            }
            device.unlockForConfiguration()
        } catch {
            print("Auto-focus config failed: \(error.localizedDescription)")
        }
    }

    // MARK: - Capture Flow
    @objc private func capturePressed() {
        guard let frame = sceneView.session.currentFrame else { return }

        // Pause the session AFTER we've captured the frame and metadata
        capturedFrame = frame
        capturedTransform = frame.camera.transform
        sceneView.session.pause()

        captureButton.isHidden = true
        outerRing.isHidden = true
        statusLabel.text = "  Analyzing image...  "
        startPulsingStatus()

        // CRITICAL: All pixelBuffer processing MUST happen in background thread
        // to avoid FigCapture/camera thread issues with ARSession
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            guard let self = self else { return }
            
            // Process pixelBuffer in background (DO NOT touch main thread until conversion done)
            let pixelBuffer = frame.capturedImage
            let ciImage = CIImage(cvPixelBuffer: pixelBuffer).oriented(.right)
            guard let cgImage = self.ciContext.createCGImage(ciImage, from: ciImage.extent) else {
                DispatchQueue.main.async { self.showErrorState(message: "Image process failed") }
                return
            }

            let originalImage = UIImage(cgImage: cgImage)
            self.capturedImage = originalImage // Keep full-res for saving

            // Call API from background thread (letterboxing is done inside CrackAPIService.detect)
            CrackAPIService.shared.detect(image: originalImage) { [weak self] result in
                DispatchQueue.main.async {
                    self?.stopPulsingStatus()
                    switch result {
                    case .success(let (detections, metadata)):
                        self?.processDetections(detections, letterboxMetadata: metadata)
                    case .failure(let error):
                        self?.showErrorState(message: "Network Error: \(error.localizedDescription)")
                    }
                }
            }
        }
    }

    private func processDetections(_ detections: [CrackDetectionResult], letterboxMetadata: LetterboxMetadata) {
        let viewSize = currentViewSize
        guard viewSize.width > 0, viewSize.height > 0 else { return }

        // Filter valid detections
        let filtered = detections.filter { detection in
            if detection.confidence < 0.3 { return false } // Lowered from 0.5 for better recall
            let boxWidth = detection.bbox[2] - detection.bbox[0]
            if boxWidth < 5 { return false } // Lowered from 20 — cracks can be narrow
            return true
        }

        if filtered.isEmpty {
            showErrorState(message: "No cracks detected")
            return
        }

        // Find best detection
        guard let best = filtered.max(by: { $0.confidence < $1.confidence }) else { return }

        // Single-capture flow: reset history per capture so stale data from previous
        // retakes doesn't cause false "Stabilizing" blocks.
        lastDetections.append(best)
        if lastDetections.count > 3 {
            lastDetections.removeFirst()
        }
        
        // Skip consistency check on first detection of a new capture
        if lastDetections.count >= 2 {
            let consistencyPassed = checkBBoxConsistency(lastDetections)
            if !consistencyPassed {
                print("️ Temporal smoothing: Low consistency. Confidence: \(best.confidence)")
                // Don't block — just log; proceed with the best detection we have
            }
        }
        
        // Store metadata for later use in convertBBox
        lastLetterboxMetadata = letterboxMetadata
        sentImageSize = CGSize(width: 640, height: 640) // Letterboxed size

        // Draw bounding box
        let rect = convertBBox(best.bbox, imageSize: sentImageSize, viewSize: viewSize, letterboxMetadata: letterboxMetadata)
        drawBoundingBox(rect, confidence: best.confidence)
        frozenBoundingBox = rect
        apiBBox = best.bbox

        // Draw mask and measure
        if let maskBase64 = best.maskBase64,
           let maskData = Data(base64Encoded: maskBase64),
           let maskImg = UIImage(data: maskData) {
            
            // MARK: - Mask Density Validation
            if !validateMaskDensity(maskImg, bboxArea: (best.bbox[2] - best.bbox[0]) * (best.bbox[3] - best.bbox[1])) {
                showErrorState(message: "Mask too thin. Adjust angle & try again.")
                return
            }
            
            drawMask(maskImg)
            
            if let frame = capturedFrame {
                measureAndDisplay(maskImage: maskImg, bbox: rect, frame: frame)
            }
        } else {
            // No mask — fall back to bbox-based pixel estimation
            estimateMeasurementsFromBBox(rect: rect, bbox: best.bbox, letterboxMetadata: letterboxMetadata)
        }

        statusLabel.text = "  Crack captured – Save or Retake  "
        retakeButton.isHidden = false
        saveButton.isHidden = false
    }
    
    // MARK: - Temporal Smoothing Helper
    /// Checks if bounding boxes overlap by >70% (IoU > 0.7)
    private func checkBBoxConsistency(_ detections: [CrackDetectionResult]) -> Bool {
        guard detections.count >= 2 else { return true }
        
        let overlap70Percent = 0.7
        for i in 1..<detections.count {
            let iou = calculateIoU(detections[i-1].bbox, detections[i].bbox)
            if iou < overlap70Percent {
                return false
            }
        }
        return true
    }
    
    /// Calculate Intersection over Union (IoU) for two bounding boxes
    private func calculateIoU(_ bbox1: [CGFloat], _ bbox2: [CGFloat]) -> CGFloat {
        let x1_inter = max(bbox1[0], bbox2[0])
        let y1_inter = max(bbox1[1], bbox2[1])
        let x2_inter = min(bbox1[2], bbox2[2])
        let y2_inter = min(bbox1[3], bbox2[3])
        
        let interArea = max(0, x2_inter - x1_inter) * max(0, y2_inter - y1_inter)
        let area1 = (bbox1[2] - bbox1[0]) * (bbox1[3] - bbox1[1])
        let area2 = (bbox2[2] - bbox2[0]) * (bbox2[3] - bbox2[1])
        let unionArea = area1 + area2 - interArea
        
        return unionArea > 0 ? interArea / unionArea : 0
    }
    
    // MARK: - Mask Density Validation
    /// Validates that the mask fills at least 1% of its bounding box area
    /// Cracks are naturally thin; we check relative to the detected region, not full image
    private func validateMaskDensity(_ maskImage: UIImage, bboxArea: CGFloat) -> Bool {
        guard let cgImage = maskImage.cgImage else { return true }
        guard let dataProvider = cgImage.dataProvider else { return true }
        guard let data = dataProvider.data else { return true }
        
        let dataPtr = CFDataGetBytePtr(data)
        let width = cgImage.width
        let height = cgImage.height
        let bytesPerRow = cgImage.bytesPerRow
        
        var maskPixelCount: Int = 0
        let bytesPerPixel = cgImage.bitsPerPixel / 8
        
        for y in 0..<height {
            for x in 0..<width {
                let offset = y * bytesPerRow + x * bytesPerPixel
                let pixel = dataPtr![offset]
                
                // If pixel is not black, count it as part of mask
                if pixel > 50 {
                    maskPixelCount += 1
                }
            }
        }
        
        // FIXED: Calculate density relative to the BBOX area, not the whole image
        // If the crack fills at least 1% of its own bounding box, it's likely valid
        let maskCoverageRelative = CGFloat(maskPixelCount) / bboxArea
        
        let minCoverage: CGFloat = 0.01 // 1% threshold relative to bbox
        if maskCoverageRelative < minCoverage {
            print("️ Mask too sparse: \(maskCoverageRelative * 100)% relative to BBox (\(maskPixelCount) pixels)")
            return false
        }
        
        print("Mask density valid: \(maskCoverageRelative * 100)% of BBox filled")
        return true
    }

    private func measureAndDisplay(maskImage: UIImage, bbox: CGRect, frame: ARFrame) {
        let engine = CrackMeasurementEngine()
        
        do {
            let metrics = try engine.analyze(maskImage: maskImage, frame: frame, viewSize: currentViewSize, sceneView: sceneView)
        
            // Setup AR anchors for the endpoints
            if let s3D = metrics.points3D.first, let e3D = metrics.points3D.last {
                var startMat = matrix_identity_float4x4
                startMat.columns.3 = simd_float4(s3D.x, s3D.y, s3D.z, 1.0)
                startAnchor = ARAnchor(transform: startMat)
                
                var endMat = matrix_identity_float4x4
                endMat.columns.3 = simd_float4(e3D.x, e3D.y, e3D.z, 1.0)
                endAnchor = ARAnchor(transform: endMat)
            }

            // Apply calibration
            let factor = UserDefaults.standard.float(forKey: "calibrationFactor")
            let calibrationFactor = factor == 0 ? 1.0 : factor
            currentLength = metrics.length * calibrationFactor
            currentWidth = metrics.width * calibrationFactor

            let lMM = Int(currentLength * 1000)
            let wMM = Int(currentWidth * 1000)
            
            frozenLabelText = "L: \(lMM) mm  W: \(wMM) mm"
            dimensionLabel.text = "  L: \(lMM) mm  ·  W: \(wMM) mm  "
            dimensionLabel.isHidden = false
            
            let ls = dimensionLabel.sizeThatFits(CGSize(width: 320, height: 44))
            let labelW = ls.width + 20
            let labelH = ls.height + 10
            // Place dimension label BELOW the bounding box so it never overlaps
            // with the confidence badge (which is anchored to the box's top-left).
            let labelY = min(bbox.maxY + 6, currentViewSize.height - labelH - 8)
            let labelX = max(4, min(bbox.midX - labelW / 2, currentViewSize.width - labelW - 4))
            dimensionLabel.frame = CGRect(x: labelX, y: labelY, width: labelW, height: labelH)
        } catch {
            print("️ 3D measure failed (\(error.localizedDescription)), falling back to pixel estimate")
            // Fallback: estimate from bounding box pixel dimensions using a typical
            // phone-to-wall distance of ~40 cm (0.4 m) for rough sizing
            estimateMeasurementsFromBBox(rect: bbox, bbox: nil, letterboxMetadata: nil)
        }
    }
    
    /// Pixel-ratio fallback: estimates crack size assuming ~40 cm camera-to-wall distance.
    /// Used when 3D measurement fails (e.g., session paused, LiDAR unavailable, not enough feature points).
    private func estimateMeasurementsFromBBox(rect: CGRect, bbox: [CGFloat]?, letterboxMetadata: LetterboxMetadata?) {
        // iPhone camera horizontal FoV ≈ 65° at typical wide angle
        // At 40 cm distance: 1 pixel ≈ 0.4 * tan(32.5°) * 2 / viewWidth meters
        let assumedDepth: Float = 0.45 // 45 cm typical inspection distance
        let hFoV: Float = 65.0 * .pi / 180.0 // radians
        let metersPerPixel = assumedDepth * tan(hFoV / 2) * 2 / Float(currentViewSize.width)
        
        let bboxHeight = Float(rect.height)
        let bboxWidth  = Float(rect.width)
        
        // Length = taller bounding box dimension; Width = shorter
        let longSide  = max(bboxHeight, bboxWidth)
        let shortSide = min(bboxHeight, bboxWidth)
        
        currentLength = longSide  * metersPerPixel
        currentWidth  = shortSide * metersPerPixel * 0.15 // cracks are ~15% of their bbox width
        
        // Floor width at 0.5 mm
        currentWidth = max(currentWidth, 0.0005)
        
        let lMM = Int(currentLength * 1000)
        let wMM = max(1, Int(currentWidth * 1000))
        
        frozenLabelText = "L: \(lMM) mm  W: \(wMM) mm"
        dimensionLabel.text = "  L: \(lMM) mm  ·  W: \(wMM) mm (est.)  "
        dimensionLabel.isHidden = false
        
        let ls = dimensionLabel.sizeThatFits(CGSize(width: 320, height: 44))
        let labelW = ls.width + 20
        let labelH = ls.height + 10
        // Place dimension label BELOW the bounding box, centred horizontally on it
        let labelY = min(rect.maxY + 6, currentViewSize.height - labelH - 8)
        let labelX = max(4, min(rect.midX - labelW / 2, currentViewSize.width - labelW - 4))
        dimensionLabel.frame = CGRect(x: labelX, y: labelY, width: labelW, height: labelH)
        
        print(" Fallback estimate — L: \(lMM) mm, W: \(wMM) mm (assumed depth: \(Int(assumedDepth * 100)) cm)")
    }

    private func showErrorState(message: String) {
        statusLabel.text = "  \(message)  "
        retakeButton.isHidden = false
        saveButton.isHidden = true
    }

    // MARK: - Measurement Math
    // Methods removed in favor of CrackMeasurementEngine

    // MARK: - Drawing Overlays
    /// Converts bounding box from YOLO tensor coordinates back to view coordinates
    /// Accounts for letterboxing padding and aspect ratio fitting
    private func convertBBox(
        _ bbox: [CGFloat],
        imageSize: CGSize,
        viewSize: CGSize,
        letterboxMetadata: LetterboxMetadata
    ) -> CGRect {
        // Step 1: Remove letterbox padding from YOLO output
        let unpaddedX = (bbox[0] - letterboxMetadata.paddingX) / letterboxMetadata.scale
        let unpaddedY = (bbox[1] - letterboxMetadata.paddingY) / letterboxMetadata.scale
        let unpaddedWidth = (bbox[2] - bbox[0]) / letterboxMetadata.scale
        let unpaddedHeight = (bbox[3] - bbox[1]) / letterboxMetadata.scale
        
        // Step 2: Map from original image coordinates to view coordinates
        let imageAspect = letterboxMetadata.originalSize.width / letterboxMetadata.originalSize.height
        let viewAspect = viewSize.width / viewSize.height
        
        var viewScale: CGFloat
        var xOffset: CGFloat = 0
        var yOffset: CGFloat = 0
        
        if imageAspect > viewAspect {
            viewScale = viewSize.height / letterboxMetadata.originalSize.height
            let scaledWidth = letterboxMetadata.originalSize.width * viewScale
            xOffset = (scaledWidth - viewSize.width) / 2
        } else {
            viewScale = viewSize.width / letterboxMetadata.originalSize.width
            let scaledHeight = letterboxMetadata.originalSize.height * viewScale
            yOffset = (scaledHeight - viewSize.height) / 2
        }
        
        let x = unpaddedX * viewScale - xOffset
        let y = unpaddedY * viewScale - yOffset
        let width = unpaddedWidth * viewScale
        let height = unpaddedHeight * viewScale
        
        return CGRect(x: x, y: y, width: width, height: height)
    }

    // Legacy convertBBox for snapshot saving
    private func convertBBox(_ bbox: [CGFloat], imageSize: CGSize, viewSize: CGSize) -> CGRect {
        let imageAspect = imageSize.width / imageSize.height
        let viewAspect = viewSize.width / viewSize.height

        var scale: CGFloat
        var xOffset: CGFloat = 0
        var yOffset: CGFloat = 0

        if imageAspect > viewAspect {
            scale = viewSize.height / imageSize.height
            let scaledWidth = imageSize.width * scale
            xOffset = (scaledWidth - viewSize.width) / 2
        } else {
            scale = viewSize.width / imageSize.width
            let scaledHeight = imageSize.height * scale
            yOffset = (scaledHeight - viewSize.height) / 2
        }

        let x = bbox[0] * scale - xOffset
        let y = bbox[1] * scale - yOffset
        let width = (bbox[2] - bbox[0]) * scale
        let height = (bbox[3] - bbox[1]) * scale

        return CGRect(x: x, y: y, width: width, height: height)
    }

    private func drawBoundingBox(_ rect: CGRect, confidence: CGFloat) {
        let boxLayer = CAShapeLayer()
        boxLayer.path = UIBezierPath(roundedRect: rect, cornerRadius: 4).cgPath
        boxLayer.strokeColor = UIColor.systemGreen.cgColor
        boxLayer.lineWidth = 2
        boxLayer.fillColor = UIColor.systemGreen.withAlphaComponent(0.06).cgColor
        boxLayer.lineDashPattern = [8, 4]
        boundingBoxOverlay.layer.addSublayer(boxLayer)
        boxLayers.append(boxLayer)

        // Confidence badge — pinned to the TOP-LEFT corner of the bounding box
        // so it never collides with the dimension label placed BELOW the box.
        let confText = String(format: "%.0f%% conf", confidence * 100)
        let confLabel = CATextLayer()
        confLabel.string = confText
        confLabel.fontSize = 11
        confLabel.foregroundColor = UIColor.white.cgColor
        confLabel.backgroundColor = UIColor.systemGreen.withAlphaComponent(0.85).cgColor
        confLabel.cornerRadius = 4
        confLabel.masksToBounds = true
        confLabel.alignmentMode = .center
        confLabel.contentsScale = UIScreen.main.scale
        // Place the badge just inside the top-left corner of the box
        let badgeWidth: CGFloat = 64
        let badgeHeight: CGFloat = 18
        let badgeX = rect.minX + 4
        let badgeY = rect.minY + 4
        confLabel.frame = CGRect(x: badgeX, y: badgeY, width: badgeWidth, height: badgeHeight)
        
        let wrapper = CAShapeLayer()
        wrapper.addSublayer(confLabel)
        boundingBoxOverlay.layer.addSublayer(wrapper)
        boxLayers.append(wrapper)
    }

    private func drawMask(_ maskImage: UIImage) {
        maskImageView.image = maskImage
        maskImageView.alpha = 0.5
        maskImageView.isHidden = false
    }

    private func clearOverlays() {
        boxLayers.forEach { $0.removeFromSuperlayer() }
        boxLayers.removeAll()
        maskImageView.image = nil
        dimensionLabel.isHidden = true
    }

    // MARK: - Actions
    @objc private func retakeTapped() {
        capturedImage = nil
        capturedFrame = nil
        startAnchor = nil
        endAnchor = nil
        frozenBoundingBox = nil
        apiBBox = nil
        isRelocalized = false
        relocalizationMarkerNode?.removeFromParentNode()
        
        clearOverlays()
        
        retakeButton.isHidden = true
        saveButton.isHidden = true
        captureButton.isHidden = false
        outerRing.isHidden = false
        
        startARSession()
    }

    @objc private func saveTapped() {
        guard let img = capturedImage else { return }
        let annotated = captureAnnotatedSnapshot(base: img) ?? img
        guard let data = annotated.jpegData(compressionQuality: 0.85) else { return }

        let anchorID = UUID()

        // Make sure ARSession connects anchors if possible before dismissing (resume it briefly)
        sceneView.session.run(sceneView.session.configuration!)
        if let sa = startAnchor, let ea = endAnchor {
            sceneView.session.add(anchor: sa)
            sceneView.session.add(anchor: ea)
            
            let crackAnchor = CrackAnchor(
                inspectionID: anchorID,
                startTransform: sa.transform,
                endTransform: ea.transform,
                length: currentLength,
                width: currentWidth,
                savedAt: Date()
            )
            AnchorStore.shared.save(crackAnchor)
        }

        sceneView.session.getCurrentWorldMap { [weak self] worldMap, _ in
            if let worldMap = worldMap,
               let mapData = try? NSKeyedArchiver.archivedData(withRootObject: worldMap, requiringSecureCoding: true) {
                AnchorStore.savePendingWorldMap(mapData)
            }
            
            let r = ARScanResult(
                imageData: data,
                length: Double(self?.currentLength ?? 0),
                width: Double(self?.currentWidth ?? 0),
                depth: 0,
                transform: self?.startAnchor?.transform ?? self?.capturedTransform ?? matrix_identity_float4x4,
                anchorID: anchorID
            )
            
            DispatchQueue.main.async {
                self?.dismiss(animated: true) { self?.onScanCompleted?(r) }
            }
        }
    }

    @objc private func closeTapped() {
        dismiss(animated: true)
    }

    private func startPulsingStatus() {
        let pulse = CABasicAnimation(keyPath: "opacity")
        pulse.duration = 0.8
        pulse.fromValue = 1.0
        pulse.toValue = 0.4
        pulse.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
        pulse.autoreverses = true
        pulse.repeatCount = .infinity
        statusLabel.layer.add(pulse, forKey: "pulse")
    }

    private func stopPulsingStatus() {
        statusLabel.layer.removeAnimation(forKey: "pulse")
    }

    // MARK: - Relocalization Visuals
    private func placeMarkers(start: simd_float4x4, end: simd_float4x4) {
        relocalizationMarkerNode?.removeFromParentNode()
        let parentNode = SCNNode()

        func createNode(transform: simd_float4x4) {
            let sphere = SCNSphere(radius: 0.03)
            sphere.firstMaterial?.diffuse.contents = UIColor.systemGreen
            sphere.firstMaterial?.emission.contents = UIColor.systemGreen.withAlphaComponent(0.6)
            let node = SCNNode(geometry: sphere)
            node.simdTransform = transform
            let scaleUp   = SCNAction.scale(to: 1.4, duration: 0.6)
            let scaleDown = SCNAction.scale(to: 0.8, duration: 0.6)
            scaleUp.timingMode  = .easeInEaseOut
            scaleDown.timingMode = .easeInEaseOut
            node.runAction(.repeatForever(.sequence([scaleUp, scaleDown])))
            parentNode.addChildNode(node)
        }
        createNode(transform: start)
        createNode(transform: end)

        let startPos = SCNVector3(start.columns.3.x, start.columns.3.y, start.columns.3.z)
        let endPos = SCNVector3(end.columns.3.x, end.columns.3.y, end.columns.3.z)
        let lineIndices: [Int32] = [0, 1]
        let source = SCNGeometrySource(vertices: [startPos, endPos])
        let element = SCNGeometryElement(indices: lineIndices, primitiveType: .line)
        let lineGeom = SCNGeometry(sources: [source], elements: [element])
        lineGeom.firstMaterial?.diffuse.contents = UIColor.systemGreen
        lineGeom.firstMaterial?.emission.contents = UIColor.systemGreen
        let lineNode = SCNNode(geometry: lineGeom)
        parentNode.addChildNode(lineNode)

        sceneView.scene.rootNode.addChildNode(parentNode)
        relocalizationMarkerNode = parentNode
    }

    // MARK: - Snapshot
    // MARK: - ARSessionDelegate
    
    func session(_ session: ARSession, didUpdate frame: ARFrame) {
        guard let anchor = targetAnchor, capturedImage == nil else { return }

        let camPos = SIMD3<Float>(
            frame.camera.transform.columns.3.x,
            frame.camera.transform.columns.3.y,
            frame.camera.transform.columns.3.z
        )
        let crackPos = SIMD3<Float>(
            anchor.startTransform.columns.3.x,
            anchor.startTransform.columns.3.y,
            anchor.startTransform.columns.3.z
        )
        let distance = simd_distance(camPos, crackPos)
        let state = frame.camera.trackingState

        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }

            if case .normal = state, !self.isRelocalized {
                self.isRelocalized = true
                self.placeMarkers(start: anchor.startTransform, end: anchor.endTransform)
                self.statusLabel.text = "  Location found! Move closer.  "
                self.statusLabel.backgroundColor = UIColor.systemOrange.withAlphaComponent(0.75)
            }

            guard self.isRelocalized else { return }

            if distance < 0.6 {
                if !self.captureButton.isEnabled {
                    self.captureButton.isEnabled = true
                    self.captureButton.alpha = 1.0
                    self.outerRing.layer.borderColor = UIColor.systemGreen.cgColor
                }
                self.statusLabel.text = "  You are here! Tap capture  "
                self.statusLabel.backgroundColor = UIColor.systemGreen.withAlphaComponent(0.75)
            } else {
                if self.captureButton.isEnabled {
                    self.captureButton.isEnabled = false
                    self.captureButton.alpha = 0.5
                    self.outerRing.layer.borderColor = UIColor.white.cgColor
                }
                self.statusLabel.text = String(format: "  %.1f m away - move closer  ", distance)
                self.statusLabel.backgroundColor = UIColor.systemOrange.withAlphaComponent(0.75)
            }
        }
    }

    func session(_ session: ARSession, didFailWithError error: Error) {
        // If it's a camera access error, dismiss
        if let arError = error as? ARError {
            switch arError.code {
            case .cameraUnauthorized:
                dismiss(animated: true)
            default:
                break
            }
        }
    }

    private func captureAnnotatedSnapshot(base: UIImage) -> UIImage? {
        let size = base.size
        guard currentViewSize.width > 0 else { return nil }

        let renderer = UIGraphicsImageRenderer(size: size)
        return renderer.image { ctx in
            base.draw(in: CGRect(origin: .zero, size: size))
            let cgCtx = ctx.cgContext

            // Map apiBBox from letterboxed 640×640 space → original image → output image
            if let bbox = apiBBox, let lbMeta = lastLetterboxMetadata {
                // Step 1: Remove letterbox padding & scale to get original image coords
                let origX1 = (bbox[0] - lbMeta.paddingX) / lbMeta.scale
                let origY1 = (bbox[1] - lbMeta.paddingY) / lbMeta.scale
                let origX2 = (bbox[2] - lbMeta.paddingX) / lbMeta.scale
                let origY2 = (bbox[3] - lbMeta.paddingY) / lbMeta.scale
                
                // Step 2: Scale from original image coords to output size
                let scaleX = size.width / lbMeta.originalSize.width
                let scaleY = size.height / lbMeta.originalSize.height
                let imgRect = CGRect(
                    x: origX1 * scaleX,
                    y: origY1 * scaleY,
                    width: (origX2 - origX1) * scaleX,
                    height: (origY2 - origY1) * scaleY
                )

                let uiScale = max(size.width / currentViewSize.width, size.height / currentViewSize.height)

                cgCtx.setStrokeColor(UIColor.systemGreen.cgColor)
                cgCtx.setLineWidth(3 * uiScale)
                cgCtx.setLineDash(phase: 0, lengths: [12 * uiScale, 6 * uiScale])
                cgCtx.stroke(imgRect)
                cgCtx.setLineDash(phase: 0, lengths: [])
                cgCtx.setFillColor(UIColor.systemGreen.withAlphaComponent(0.08).cgColor)
                cgCtx.fill(imgRect)

                if !frozenLabelText.isEmpty {
                    let attrs: [NSAttributedString.Key: Any] = [
                        .font: UIFont.boldSystemFont(ofSize: 14 * uiScale),
                        .foregroundColor: UIColor.white
                    ]
                    let ts = frozenLabelText.size(withAttributes: attrs)
                    let bgR = CGRect(x: imgRect.minX, y: max(0, imgRect.minY - ts.height - 12 * uiScale), width: ts.width + 12 * uiScale, height: ts.height + 6 * uiScale)
                    cgCtx.setFillColor(UIColor.black.withAlphaComponent(0.65).cgColor)
                    cgCtx.addPath(UIBezierPath(roundedRect: bgR, cornerRadius: 4 * uiScale).cgPath)
                    cgCtx.fillPath()
                    frozenLabelText.draw(at: CGPoint(x: bgR.minX + 6 * uiScale, y: bgR.minY + 3 * uiScale), withAttributes: attrs)
                }
            }
        }
    }
}
 
