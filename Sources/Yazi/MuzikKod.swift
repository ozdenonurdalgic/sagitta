import AppKit

/// Çalan Kod penceresi: müziğin o anki Tidal programı, canlı (ölçü başlarında ve enerji değişince yenilenir).
final class MuzikKodPenceresi: NSObject, NSWindowDelegate {
    static let shared = MuzikKodPenceresi()
    private var panel: NSPanel?
    private var metin: NSTextView?
    private var gozlemci: NSObjectProtocol?
    /// Pencere başlığı. Bu dosya sınamada L() olmadan derlendiği için çeviriyi çağıran verir:
    /// `MuzikKodPenceresi.shared.baslik = KeySound.calanKodBasligi`.
    var baslik = "Çalan Kod" { didSet { panel?.title = baslik } }

    func goster() {
        if panel == nil { kur() }
        yenile()
        panel?.makeKeyAndOrderFront(nil)
    }

    private func kur() {
        let p = NSPanel(contentRect: NSRect(x: 0, y: 0, width: 640, height: 420),
                        styleMask: [.titled, .closable, .resizable, .utilityWindow], backing: .buffered, defer: false)
        p.title = baslik
        p.isFloatingPanel = false
        p.hidesOnDeactivate = false
        p.delegate = self
        let kaydir = NSTextView.scrollableTextView()
        guard let tv = kaydir.documentView as? NSTextView else { return }
        tv.isEditable = false
        tv.isSelectable = true
        tv.font = NSFont.monospacedSystemFont(ofSize: 12, weight: .regular)
        tv.textContainerInset = NSSize(width: 14, height: 12)
        tv.drawsBackground = true
        tv.backgroundColor = .textBackgroundColor
        p.contentView = kaydir
        p.center()
        panel = p
        metin = tv
        gozlemci = NotificationCenter.default.addObserver(forName: Muzik.programDegisti, object: nil, queue: .main) { [weak self] _ in
            self?.yenile()
        }
    }

    private func yenile() {
        guard let tv = metin, panel?.isVisible ?? true else { return }
        let s = Muzik.shared.calanKod
        guard tv.string != s else { return }
        let a = NSMutableAttributedString(string: s, attributes: [
            .font: NSFont.monospacedSystemFont(ofSize: 12, weight: .regular), .foregroundColor: NSColor.labelColor])
        // Yorumlar soluk, dizeler renkli.
        let ns = s as NSString
        let tum = NSRange(location: 0, length: ns.length)
        for (desen, renk) in [(#""[^"]*""#, NSColor.systemTeal), (#"--[^\n]*"#, NSColor.secondaryLabelColor),
                              (#"(?m)^d\d+"#, NSColor.systemPurple)] {
            (try? NSRegularExpression(pattern: desen))?.enumerateMatches(in: s, range: tum) { m, _, _ in
                if let r = m?.range { a.addAttribute(.foregroundColor, value: renk, range: r) }
            }
        }
        tv.textStorage?.setAttributedString(a)
    }
}
