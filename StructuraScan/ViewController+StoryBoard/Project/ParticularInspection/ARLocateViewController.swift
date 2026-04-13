import UIKit
import ARKit
import SceneKit

class ARLocateViewController: UIViewController {

    var crackAnchor: CrackAnchor?

    private var sceneView = ARSCNView()
    private var statusLabel = UILabel()
    private var distanceLabel = UILabel()
    private var markerNode: SCNNode?
    private var isRelocalized = false

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        startARSession()
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        sceneView.session.pause()
    }

    // MARK: - UI

    private func setupUI() {
        view.backgroundColor = .black

        // Scene view (full screen)
        sceneView.translatesAutoresizingMaskIntoConstraints = false
        sceneView.session.delegate = self
        sceneView.autoenablesDefaultLighting = true
        view.addSubview(sceneView)
        NSLayoutConstraint.activate([
            sceneView.topAnchor.constraint(equalTo: view.topAnchor),
            sceneView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            sceneView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            sceneView.trailingAnchor.constraint(equalTo: view.trailingAnchor)
        ])

        // Status label (top)
        statusLabel.translatesAutoresizingMaskIntoConstraints = false
        statusLabel.text = " Searching for original location..."
        statusLabel.textColor = .white
        statusLabel.textAlignment = .center
        statusLabel.font = UIFont.boldSystemFont(ofSize: 15)
        statusLabel.backgroundColor = UIColor.black.withAlphaComponent(0.65)
        statusLabel.layer.cornerRadius = 12
        statusLabel.clipsToBounds = true
        statusLabel.numberOfLines = 2
        view.addSubview(statusLabel)
        NSLayoutConstraint.activate([
            statusLabel.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 16),
            statusLabel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            statusLabel.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -56),
            statusLabel.heightAnchor.constraint(greaterThanOrEqualToConstant: 48)
        ])

        // Distance label (bottom)
        distanceLabel.translatesAutoresizingMaskIntoConstraints = false
        distanceLabel.textColor = .white
        distanceLabel.textAlignment = .center
        distanceLabel.font = UIFont.boldSystemFont(ofSize: 34)
        distanceLabel.backgroundColor = UIColor.black.withAlphaComponent(0.65)
        distanceLabel.layer.cornerRadius = 14
        distanceLabel.clipsToBounds = true
        distanceLabel.isHidden = true
        view.addSubview(distanceLabel)
        NSLayoutConstraint.activate([
            distanceLabel.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            distanceLabel.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -32),
            distanceLabel.widthAnchor.constraint(equalToConstant: 220),
            distanceLabel.heightAnchor.constraint(equalToConstant: 70)
        ])

        // Close button (top-right)
        let closeButton = UIButton(type: .system)
        closeButton.translatesAutoresizingMaskIntoConstraints = false
        let closeImage = UIImage(systemName: "xmark.circle.fill",
                                 withConfiguration: UIImage.SymbolConfiguration(pointSize: 32))
        closeButton.setImage(closeImage, for: .normal)
        closeButton.tintColor = .white
        closeButton.addTarget(self, action: #selector(closeTapped), for: .touchUpInside)
        view.addSubview(closeButton)
        NSLayoutConstraint.activate([
            closeButton.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),
            closeButton.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 16),
            closeButton.widthAnchor.constraint(equalToConstant: 40),
            closeButton.heightAnchor.constraint(equalToConstant: 40)
        ])
    }

    // MARK: - AR Session

    private func startARSession() {
        guard let anchor = crackAnchor else { return }

        let config = ARWorldTrackingConfiguration()
        config.planeDetection = []

        let mapURL = AnchorStore.shared.worldMapURL(for: anchor.inspectionID)
        if let mapData = try? Data(contentsOf: mapURL),
           let worldMap = try? NSKeyedUnarchiver.unarchivedObject(ofClass: ARWorldMap.self, from: mapData) {
            config.initialWorldMap = worldMap
            statusLabel.text = " Slowly move the camera to find the original crack location..."
        } else {
            statusLabel.text = "️ No saved map found.\nNavigate to the area visually."
        }

        sceneView.session.run(config, options: [.resetTracking, .removeExistingAnchors])
    }

    // MARK: - Marker

    private func placeMarkers(start: simd_float4x4, end: simd_float4x4) {
        markerNode?.removeFromParentNode()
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

        // Draw a connected line in 3D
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
        markerNode = parentNode
    }

    // MARK: - Actions

    @objc private func closeTapped() {
        dismiss(animated: true)
    }
}

// MARK: - ARSessionDelegate

extension ARLocateViewController: ARSessionDelegate {

    func session(_ session: ARSession, didUpdate frame: ARFrame) {
        guard let anchor = crackAnchor else { return }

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
                self.statusLabel.text = "Location found! Look for the green marker"
                self.statusLabel.backgroundColor = UIColor.systemGreen.withAlphaComponent(0.75)
                self.distanceLabel.isHidden = false
            }

            guard self.isRelocalized else { return }

            if distance < 0.5 {
                self.distanceLabel.text = " You're here!"
                self.distanceLabel.backgroundColor = UIColor.systemGreen.withAlphaComponent(0.75)
            } else {
                self.distanceLabel.text = String(format: "%.1f m away", distance)
                self.distanceLabel.backgroundColor = UIColor.black.withAlphaComponent(0.65)
            }
        }
    }

    func session(_ session: ARSession, didFailWithError error: Error) {
        DispatchQueue.main.async { [weak self] in
            self?.statusLabel.text = "️ AR session failed: \(error.localizedDescription)"
        }
    }
}
