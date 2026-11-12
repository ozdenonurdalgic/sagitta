import Foundation

/// Rahatsız Etme modunu Kestirmeler (Shortcuts) üzerinden açıp kapatır.
/// macOS'ta bunun herkese açık bir API'si yok; en sağlam yol iki küçük kestirme.
enum Focus {
    static let onName = "Yazı Odak Aç"
    static let offName = "Yazı Odak Kapat"

    static func set(_ on: Bool, report: @escaping (Bool) -> Void = { _ in }) {
        DispatchQueue.global(qos: .userInitiated).async {
            let ok = runNamed(on ? onName : offName)
            DispatchQueue.main.async { report(ok) }
        }
    }

    /// Çıkışta beklemek için.
    static func offSync() { _ = runNamed(offName) }

    /// İçe aktarılan kestirmelerin adı dosya adından gelir ve macOS bunu ayrıştırılmış
    /// Unicode (NFD: "c" + çengel) olarak kaydedebilir. İki biçimi de dene.
    private static func runNamed(_ name: String) -> Bool {
        let forms = [name.precomposedStringWithCanonicalMapping, name.decomposedStringWithCanonicalMapping]
        for n in Array(NSOrderedSet(array: forms)) as! [String] {
            let p = Process()
            p.executableURL = URL(fileURLWithPath: "/usr/bin/shortcuts")
            p.arguments = ["run", n]
            p.standardOutput = FileHandle.nullDevice
            p.standardError = FileHandle.nullDevice
            guard (try? p.run()) != nil else { continue }
            p.waitUntilExit()
            if p.terminationStatus == 0 { return true }
        }
        return false
    }
}
