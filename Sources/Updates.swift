import Foundation

/// Asks GitHub for the newest version number. Sends no salary, counts or other app data.
enum Updates {
    static let download = URL(string: "https://github.com/zhengtongxin/avatar-work-pet/releases/latest/download/Avatar-Work-Pet.zip")!
    private static let latest = URL(string: "https://api.github.com/repos/zhengtongxin/avatar-work-pet/releases/latest")!

    static var current: String { Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0" }

    /// "v1.10" → "1.10"; anything that is not a plain version number is rejected.
    static func version(fromTag tag: String) -> String? {
        let v = tag.hasPrefix("v") ? String(tag.dropFirst()) : tag
        return v.range(of: #"^[0-9]{1,4}(\.[0-9]{1,4}){1,2}$"#, options: .regularExpression) == nil ? nil : v
    }

    static func isNewer(_ a: String, than b: String) -> Bool {
        let x = a.split(separator: ".").map { Int($0) ?? 0 }, y = b.split(separator: ".").map { Int($0) ?? 0 }
        for i in 0..<max(x.count, y.count) {
            let l = i < x.count ? x[i] : 0, r = i < y.count ? y[i] : 0
            if l != r { return l > r }
        }
        return false
    }

    /// Calls back on the main thread with the latest published version, or nil if it could not be read.
    static func check(_ done: @escaping (String?) -> Void) {
        let request = URLRequest(url: latest, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 20)
        URLSession.shared.dataTask(with: request) { data, response, _ in
            var found: String?
            if (response as? HTTPURLResponse)?.statusCode == 200, let data = data,
               let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any], let tag = json["tag_name"] as? String {
                found = version(fromTag: tag)
            }
            DispatchQueue.main.async { done(found) }
        }.resume()
    }
}
