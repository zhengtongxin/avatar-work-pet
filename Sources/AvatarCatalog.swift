import Foundation

/// One avatar in the art repository's manifest.json.
struct AvatarInfo: Codable, Equatable {
    let id: String
    let name: String
    var nameZh: String?
    /// Circle colour behind the pet, as six hex digits.
    var background: String?
    /// Raise this number in the manifest to make every app download the frames again.
    var version: Int?
    /// Six small pictures used by the games.
    var symbols: [String]?
    var sudoku: String?
    var sudokuZh: String?

    enum CodingKeys: String, CodingKey {
        case id, name, background, version, symbols, sudoku
        case nameZh = "name_zh", sudokuZh = "sudoku_zh"
    }
    var colour: Int { Int(background ?? "", radix: 16).map { $0 & 0xFFFFFF } ?? 0xEDE7DC }
}

/// Avatar art lives in its own repository. The app reads a list from it and downloads the frames.
enum AvatarCatalog {
    static let base = "https://raw.githubusercontent.com/zhengtongxin/avatar-work-pet-avatars/main/"
    static let maxAvatars = 60, maxFileBytes = 400_000

    private struct Manifest: Codable { let avatars: [AvatarInfo] }

    /// Lowercase letters, digits and hyphens only, so an id is always a safe folder name.
    static func validID(_ id: String) -> Bool {
        !id.isEmpty && id.count <= 32 && id != "photo" && id.unicodeScalars.allSatisfy {
            ($0.value >= 97 && $0.value <= 122) || ($0.value >= 48 && $0.value <= 57) || $0 == "-"
        }
    }

    /// The usable avatars in a manifest: valid ids, no repeats, a sane number of them.
    static func parse(_ data: Data) -> [AvatarInfo] {
        guard let manifest = try? JSONDecoder().decode(Manifest.self, from: data) else { return [] }
        var seen = Set<String>(), result: [AvatarInfo] = []
        for avatar in manifest.avatars where validID(avatar.id) && !avatar.name.isEmpty && avatar.name.count <= 40 && !seen.contains(avatar.id) {
            seen.insert(avatar.id); result.append(avatar)
            if result.count == maxAvatars { break }
        }
        return result
    }

    /// Every frame file an avatar has, such as "hello/03.png". `timing` gives the number of frames per action.
    static func files(timing: [String: [Int]]) -> [String] {
        timing.keys.sorted().flatMap { action in (0..<(timing[action]?.count ?? 0)).map { "\(action)/" + String(format: "%02d.png", $0) } }
    }

    static func isPNG(_ data: Data) -> Bool {
        data.count >= 8 && data.count <= maxFileBytes && Array(data.prefix(8)) == [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]
    }
}
