import Foundation

/// Bütün yazılar tek klasörde (varsayılan ~/Yazilar; Ayarlar → Genel'den değişir).
/// Klasör aynı zamanda bir git deposu.
final class Store {
    static let shared = Store()

    /// Klasör ayarının anahtarı (UserDefaults). Değişince uygulama yeniden başlar.
    static let folderKey = "yaziKlasoru"
    static var defaultRoot: URL {
        FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Yazilar", isDirectory: true)
    }
    /// Ayarlarda seçili klasör; açık oturum boyunca `root` sabit kalır.
    static var configuredRoot: URL {
        guard let p = UserDefaults.standard.string(forKey: folderKey), !p.isEmpty else { return defaultRoot }
        return URL(fileURLWithPath: (p as NSString).expandingTildeInPath, isDirectory: true)
    }

    let root = Store.configuredRoot
    var meta: URL { root.appendingPathComponent(".yazi") }

    private let gitQueue = DispatchQueue(label: "yazi.git")

    func prepare() {
        let fm = FileManager.default
        try? fm.createDirectory(at: meta, withIntermediateDirectories: true)
        if !fm.fileExists(atPath: root.appendingPathComponent(".git").path) {
            _ = git(["init", "-q"])
            try? ".yazi/\n.DS_Store\n".write(to: root.appendingPathComponent(".gitignore"),
                                             atomically: true, encoding: .utf8)
        }
    }

    /// Yazılar, en son değiştirilen başta.
    func list() -> [URL] {
        let keys: [URLResourceKey] = [.contentModificationDateKey]
        let urls = (try? FileManager.default.contentsOfDirectory(
            at: root, includingPropertiesForKeys: keys, options: [.skipsHiddenFiles])) ?? []
        return urls.filter { $0.pathExtension == "txt" }.sorted { a, b in
            modified(a) > modified(b)
        }
    }

    func modified(_ u: URL) -> Date {
        (try? u.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate) ?? .distantPast
    }

    func newDocument() -> URL {
        let f = DateFormatter()
        f.locale = Locale(identifier: "tr_TR")
        f.dateFormat = "yyyy-MM-dd HH.mm.ss"
        let base = f.string(from: Date())
        var url = root.appendingPathComponent(base + ".txt")
        // Aynı saniyede ikinci yazı öncekinin üstüne yazılmasın.
        var n = 2
        while FileManager.default.fileExists(atPath: url.path) {
            url = root.appendingPathComponent("\(base) (\(n)).txt"); n += 1
        }
        write(Paket.dini.isOn ? Theme.bismillah + "\n" : "", to: url)
        return url
    }

    /// UTF-8 değilse (dışarıdan konmuş eski bir .txt) başka kodlamalar denenir; okunamayan dosya
    /// boş açılıp kaydedilince silinmiş olmasın.
    func read(_ url: URL) -> String {
        if let s = try? String(contentsOf: url, encoding: .utf8) { return s }
        guard let data = try? Data(contentsOf: url) else { return "" }
        var used: String.Encoding = .utf8
        if let s = try? String(contentsOf: url, usedEncoding: &used) { return s }
        return String(data: data, encoding: .windowsCP1254) ?? String(decoding: data, as: UTF8.self)
    }

    func write(_ text: String, to url: URL) {
        try? text.write(to: url, atomically: true, encoding: .utf8)
    }

    /// Mesajsız (ya da kısa mesajlı) otomatik commit.
    func commit(_ message: String = "") {
        gitQueue.async { [self] in
            _ = git(["add", "-A"])
            _ = git(["-c", "user.name=Yazi", "-c", "user.email=yazi@localhost",
                     "commit", "-q", "--allow-empty-message", "-m", message])
        }
    }

    /// Bekleyen git işlerinin bitmesini bekler (çıkışta).
    func flush() { gitQueue.sync {} }

    @discardableResult
    private func git(_ args: [String]) -> Int32 {
        let p = Process()
        p.executableURL = URL(fileURLWithPath: "/usr/bin/git")
        p.arguments = ["-C", root.path] + args
        p.standardOutput = FileHandle.nullDevice
        p.standardError = FileHandle.nullDevice
        do { try p.run() } catch { return -1 }
        p.waitUntilExit()
        return p.terminationStatus
    }

    /// Token kullanımını ölçmek için: ~/Yazilar/.yazi/kullanim.jsonl
    func log(_ entry: [String: Any], file: String = "kullanim.jsonl") {
        var e = entry
        e["tarih"] = ISO8601DateFormatter().string(from: Date())
        guard let data = try? JSONSerialization.data(withJSONObject: e, options: [.sortedKeys]),
              var line = String(data: data, encoding: .utf8) else { return }
        line += "\n"
        let url = meta.appendingPathComponent(file)
        if let h = try? FileHandle(forWritingTo: url) {
            h.seekToEndOfFile(); h.write(line.data(using: .utf8)!); try? h.close()
        } else {
            try? line.write(to: url, atomically: true, encoding: .utf8)
        }
    }
}
