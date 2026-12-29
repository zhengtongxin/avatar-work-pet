import Foundation

/// Downloads avatar frames from the art repository and keeps them on this Mac.
final class AvatarStore {
    static let shared = AvatarStore()
    let folder = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        .appendingPathComponent("Avatar Work Pet/Avatars", isDirectory: true)
    private(set) var remote: [AvatarInfo] = []
    private var busy = Set<String>()

    private init() {
        if let data = try? Data(contentsOf: folder.appendingPathComponent("manifest.json")) { remote = AvatarCatalog.parse(data) }
    }

    func info(_ id: String) -> AvatarInfo? { remote.first { $0.id == id } }
    private func versionFolder(_ avatar: AvatarInfo) -> URL {
        let root = folder.appendingPathComponent(avatar.id)
        let version = avatar.version ?? 1
        // Retain an already complete legacy cache until the manifest advances.
        if FileManager.default.fileExists(atPath: root.appendingPathComponent("complete-v\(version)").path) { return root }
        return root.appendingPathComponent("v\(version)", isDirectory: true)
    }
    func file(_ id: String, _ path: String) -> URL {
        if let avatar = info(id) { return versionFolder(avatar).appendingPathComponent(path) }
        return folder.appendingPathComponent(id).appendingPathComponent(path)
    }
    private func marker(_ avatar: AvatarInfo) -> URL {
        versionFolder(avatar).appendingPathComponent("complete-v\(avatar.version ?? 1)")
    }
    /// All frames of this avatar are on this Mac, in the version the manifest names.
    func isComplete(_ id: String) -> Bool { info(id).map { FileManager.default.fileExists(atPath: marker($0).path) } ?? false }

    private func fetch(_ path: String, _ done: @escaping (Data?) -> Void) {
        guard let url = URL(string: AvatarCatalog.base + path) else { done(nil); return }
        var request = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 30)
        request.setValue("AvatarWorkPet", forHTTPHeaderField: "User-Agent")
        URLSession.shared.dataTask(with: request) { data, response, _ in
            let fine = (response as? HTTPURLResponse)?.statusCode == 200
            DispatchQueue.main.async { done(fine ? data : nil) }
        }.resume()
    }

    private func save(_ data: Data, _ url: URL) {
        try? FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try? data.write(to: url, options: .atomic)
    }

    /// Reads the list of avatars, then fetches each one's resting picture so the menu can show it.
    /// `done` runs on the main thread, and only when something may have changed.
    func refresh(_ done: @escaping () -> Void) {
        fetch("manifest.json") { [weak self] data in
            guard let self = self, let data = data, data.count < 200_000 else { return }
            let list = AvatarCatalog.parse(data)
            guard !list.isEmpty else { return }
            self.save(data, self.folder.appendingPathComponent("manifest.json"))
            self.remote = list
            let missing = list.filter { !FileManager.default.fileExists(atPath: self.file($0.id, "idle/00.png").path) || !FileManager.default.fileExists(atPath: self.marker($0).path) }
            var left = missing.count
            if left == 0 { done(); return }
            for avatar in missing {
                self.fetch("\(avatar.id)/idle/00.png") { picture in
                    if let picture = picture, AvatarCatalog.isPNG(picture) { self.save(picture, self.versionFolder(avatar).appendingPathComponent("idle/00.png")) }
                    left -= 1
                    if left == 0 { done() }
                }
            }
        }
    }

    /// Downloads every frame of one avatar. `done` runs on the main thread when they are all saved.
    func ensure(_ id: String, files: [String], _ done: @escaping () -> Void) {
        guard let avatar = info(id), !isComplete(id), !busy.contains(id) else { return }
        busy.insert(id)
        var left = files.count, failed = false
        for path in files {
            fetch("\(id)/\(path)") { [weak self] data in
                guard let self = self else { return }
                if let data = data, AvatarCatalog.isPNG(data) { self.save(data, self.versionFolder(avatar).appendingPathComponent(path)) } else { failed = true }
                left -= 1
                guard left == 0 else { return }
                self.busy.remove(id)
                if !failed { self.save(Data(), self.marker(avatar)) }
                done()
            }
        }
    }
}
