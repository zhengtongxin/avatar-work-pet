import Foundation

@main enum UpdateTests {
    /// Run the real swap script only against isolated temporary fake app folders.
    static func testSwap(shouldOpenNew: Bool, includeOld: Bool = true) throws {
        let files = FileManager.default
        let root = files.temporaryDirectory.appendingPathComponent("AvatarUpdateTest-\(UUID().uuidString)")
        try files.createDirectory(at: root, withIntermediateDirectories: true)
        defer { try? files.removeItem(at: root) }
        let work = root.appendingPathComponent("staging"), app = root.appendingPathComponent("Avatar Work Pet.app")
        let candidate = work.appendingPathComponent("Avatar Work Pet.app")
        try files.createDirectory(at: candidate, withIntermediateDirectories: true)
        try "new".write(to: candidate.appendingPathComponent("marker"), atomically: true, encoding: .utf8)
        if includeOld {
            try files.createDirectory(at: app, withIntermediateDirectories: true)
            try "old".write(to: app.appendingPathComponent("marker"), atomically: true, encoding: .utf8)
        }
        let opener = root.appendingPathComponent("fake-open")
        let openerScript = "#!/bin/sh\nif [ \"$(cat \"$2/marker\")\" = new ]; then exit \(shouldOpenNew ? 0 : 1); fi\nexit 0\n"
        try openerScript.write(to: opener, atomically: true, encoding: .utf8)
        try files.setAttributes([.posixPermissions: 0o755], ofItemAtPath: opener.path)
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/bin/zsh")
        process.arguments = ["-c", Updates.swapScript, "zsh", work.path, app.path, opener.path, "0"]
        try process.run(); process.waitUntilExit()
        precondition(process.terminationStatus == (shouldOpenNew ? 0 : 1))
        let marker = try String(contentsOf: app.appendingPathComponent("marker"), encoding: .utf8)
        precondition(marker == (shouldOpenNew ? "new" : "old"))
        precondition(!files.fileExists(atPath: work.path))
        precondition(try! files.contentsOfDirectory(atPath: root.path).allSatisfy { !$0.hasPrefix(".AvatarWorkPet-backup.") })
    }

    static func main() {
        precondition(Updates.version(fromTag: "v1.4") == "1.4" && Updates.version(fromTag: "1.10.2") == "1.10.2")
        for bad in ["", "v", "latest", "v1", "1.4-beta", "1.4\nHello", "v1.2.3.4"] { precondition(Updates.version(fromTag: bad) == nil, bad) }
        precondition(Updates.isNewer("1.10", than: "1.9") && Updates.isNewer("2.0", than: "1.9.9") && Updates.isNewer("1.4.1", than: "1.4"))
        precondition(!Updates.isNewer("1.4", than: "1.4") && !Updates.isNewer("1.4", than: "1.4.0") && !Updates.isNewer("1.3", than: "1.4"))
        let readme = try! String(contentsOfFile: "README.md", encoding: .utf8)
        precondition(readme.contains("\n" + Updates.command + "\n"), "README and app must show the same install command")
        try! testSwap(shouldOpenNew: true)
        try! testSwap(shouldOpenNew: false)
        try! testSwap(shouldOpenNew: true, includeOld: false)
        print("Update version checks and isolated replacement/rollback passed.")
    }
}
