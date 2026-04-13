import Foundation

struct ProfileInfo {
    var profileImageUrl: String?
}

struct User: Encodable {
    var profileInfo: ProfileInfo
    
    enum CodingKeys: String, CodingKey {
        case profileImageUrl = "profile_image_url"
    }
    
    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(profileInfo.profileImageUrl, forKey: .profileImageUrl)
    }
}

let user = User(profileInfo: ProfileInfo(profileImageUrl: nil))
let encoder = JSONEncoder()
do {
    let data = try encoder.encode(user)
    print(String(data: data, encoding: .utf8)!)
} catch {
    print("Error: \(error)")
}
