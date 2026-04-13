import Foundation
import simd
import ARKit



struct CrackAnchor: Codable {
    let inspectionID: UUID
    let startTransform: simd_float4x4
    let endTransform: simd_float4x4
    let length: Float
    let width: Float
    let savedAt: Date
}

final class AnchorStore {

    static let shared = AnchorStore()
    private init() {}

    private var anchorsFileURL: URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("CrackAnchors.json")
    }

    func worldMapURL(for inspectionID: UUID) -> URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("\(inspectionID.uuidString).worldmap")
    }

    private static var pendingWorldMapURL: URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("pending.worldmap")
    }

    // MARK: - Pending World Map (written by AR scanner before dismissing)

    static func savePendingWorldMap(_ data: Data) {
        try? data.write(to: pendingWorldMapURL, options: .atomic)
    }

    func commitPendingWorldMap(for inspectionID: UUID) {
        let src = AnchorStore.pendingWorldMapURL
        let dst = worldMapURL(for: inspectionID)
        try? FileManager.default.removeItem(at: dst)
        try? FileManager.default.moveItem(at: src, to: dst)
    }

    // MARK: - Anchor CRUD

    private func loadAll() -> [CrackAnchor] {
        guard let data = try? Data(contentsOf: anchorsFileURL),
              let anchors = try? JSONDecoder().decode([CrackAnchor].self, from: data) else {
            return []
        }
        return anchors
    }

    func save(_ anchor: CrackAnchor) {
        var all = loadAll().filter { $0.inspectionID != anchor.inspectionID }
        all.append(anchor)
        if let data = try? JSONEncoder().encode(all) {
            try? data.write(to: anchorsFileURL, options: .atomic)
        }
    }

    func load(for inspectionID: UUID) -> CrackAnchor? {
        return loadAll().first { $0.inspectionID == inspectionID }
    }

    func hasAnchor(for inspectionID: UUID) -> Bool {
        return load(for: inspectionID) != nil
    }

    func delete(for inspectionID: UUID) {
        let filtered = loadAll().filter { $0.inspectionID != inspectionID }
        if let data = try? JSONEncoder().encode(filtered) {
            try? data.write(to: anchorsFileURL, options: .atomic)
        }
        try? FileManager.default.removeItem(at: worldMapURL(for: inspectionID))
    }
}
