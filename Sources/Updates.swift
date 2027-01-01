import Foundation

/// Asks GitHub for the newest version number. Sends no salary, counts or other app data.
enum Updates {
    static let download = URL(string: "https://github.com/zhengtongxin/avatar-work-pet/releases/latest/download/Avatar-Work-Pet.zip")!
    /// Installs or updates from Terminal. The README shows the same line; UpdateTests keeps them identical.
    /// The same isolated, rollback-capable shell helper is used by automatic and Terminal installs.
    /// Arguments: staging directory, destination app, open executable, wait seconds.
    static let swapScript = #"""
    work="$1"
    app="$2"
    opener="$3"
    sleep "${4:-2}"
    candidate="$work/Avatar Work Pet.app"
    if [ ! -d "$candidate" ]; then
        [ ! -d "$app" ] || "$opener" -g "$app"
        rm -rf "$work"
        exit 1
    fi
    backup="$(mktemp -d "${app%/*}/.AvatarWorkPet-backup.XXXXXX")" || {
        [ ! -d "$app" ] || "$opener" -g "$app"
        rm -rf "$work"
        exit 1
    }
    old="$backup/Avatar Work Pet.app"
    if [ -e "$app" ] && ! mv "$app" "$old"; then
        rmdir "$backup"
        "$opener" -g "$app"
        rm -rf "$work"
        exit 1
    fi
    if mv "$candidate" "$app" && "$opener" -g "$app"; then
        rm -rf "$backup" "$work"
        exit 0
    fi
    rm -rf "$app"
    if [ -e "$old" ]; then
        if ! mv "$old" "$app"; then
            printf "Could not restore the old app. Backup retained at %s\n" "$old" >&2
            exit 1
        fi
        "$opener" -g "$app" || :
    fi
    rmdir "$backup"
    rm -rf "$work"
    exit 1
    """#

    static let command: String = {
        let shellScript = swapScript.replacingOccurrences(of: "'", with: "'\\''")
        return #"""
        work="$(mktemp -d "${TMPDIR:-/tmp}/AvatarWorkPetUpdate.XXXXXX")"
        if [ -n "$work" ] && curl -fL https://github.com/zhengtongxin/avatar-work-pet/releases/latest/download/Avatar-Work-Pet.zip -o "$work/pet.zip" &&
           ditto -x -k "$work/pet.zip" "$work" &&
           test -x "$work/Avatar Work Pet.app/Contents/MacOS/AvatarWorkPet" &&
           test "$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$work/Avatar Work Pet.app/Contents/Info.plist")" = "com.zhengtongxin.avatar-work-pet" &&
           codesign --verify --strict "$work/Avatar Work Pet.app"; then
            pkill -x AvatarWorkPet || :
            /bin/zsh -c '\#(shellScript)' zsh "$work" '/Applications/Avatar Work Pet.app' /usr/bin/open 2
        else
            [ -z "$work" ] || rm -rf "$work"
            echo "Download or verification failed; the existing app has not been changed." >&2
        fi
        """#
    }()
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

    private static let releasePage = URL(string: "https://github.com/zhengtongxin/avatar-work-pet/releases/latest")!

    /// Calls back on the main thread with the latest published version, or nil if it could not be read.
    static func check(_ done: @escaping (String?) -> Void) {
        let request = URLRequest(url: latest, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 20)
        URLSession.shared.dataTask(with: request) { data, response, _ in
            if (response as? HTTPURLResponse)?.statusCode == 200, let data = data,
               let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any], let tag = json["tag_name"] as? String,
               let found = version(fromTag: tag) {
                DispatchQueue.main.async { done(found) }
                return
            }
            // GitHub's API allows only a few requests per network, which an office can use up.
            // The release page redirects to the newest tag without that limit.
            var page = URLRequest(url: releasePage, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 20)
            page.httpMethod = "HEAD"
            URLSession.shared.dataTask(with: page) { _, response, _ in
                let found = version(fromTag: response?.url?.lastPathComponent ?? "")
                DispatchQueue.main.async { done(found) }
            }.resume()
        }.resume()
    }
}
