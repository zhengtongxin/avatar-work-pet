import Foundation

@main enum UpdateTests {
    static func main() {
        precondition(Updates.version(fromTag: "v1.4") == "1.4" && Updates.version(fromTag: "1.10.2") == "1.10.2")
        for bad in ["", "v", "latest", "v1", "1.4-beta", "1.4\nHello", "v1.2.3.4"] { precondition(Updates.version(fromTag: bad) == nil, bad) }
        precondition(Updates.isNewer("1.10", than: "1.9") && Updates.isNewer("2.0", than: "1.9.9") && Updates.isNewer("1.4.1", than: "1.4"))
        precondition(!Updates.isNewer("1.4", than: "1.4") && !Updates.isNewer("1.4", than: "1.4.0") && !Updates.isNewer("1.3", than: "1.4"))
        let readme = try! String(contentsOfFile: "README.md", encoding: .utf8)
        precondition(readme.contains("\n" + Updates.command + "\n"), "README and app must show the same install command")
        print("Update version checks passed.")
    }
}
