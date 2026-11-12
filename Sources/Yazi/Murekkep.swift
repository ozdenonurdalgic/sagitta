import AppKit
import QuartzCore

/// Mürekkep izi: kenar çubuğunun altında son 21 günün suluboya lekeleri.
/// Sayı yok, seri yok; yazılmayan gün yalnızca kâğıttır.
final class MurekkepView: NSView {
    static let dayCount = 21
    static let height: CGFloat = 40

    /// Gün → eklenen harf (git günlüğünden).
    private var counts: [String: Int] = [:]
    /// Bu oturumda bugün yazılanlar (son git okumasından beri).
    private var liveToday = 0
    private let today = CALayer()
    private var breathing = false
    private var idle: DispatchWorkItem?
    private var lastDrawnToday = -1
    private var loading = false

    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
        translatesAutoresizingMaskIntoConstraints = false
        layer?.addSublayer(today)
        today.contentsGravity = .center
    }
    required init?(coder: NSCoder) { fatalError() }

    override var isFlipped: Bool { true }
    override var wantsUpdateLayer: Bool { false }

    // MARK: - Veri

    private static func key(_ d: Date) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM-dd"
        return f.string(from: d)
    }

    private var days: [Date] {
        let cal = Calendar.current
        let start = cal.startOfDay(for: Date())
        return (0..<Self.dayCount).reversed().compactMap { cal.date(byAdding: .day, value: -$0, to: start) }
    }

    /// git günlüğünü arka planda okur (ucuz: son 22 gün, yalnızca eklenen satırlar).
    func reload() {
        guard !loading else { return }
        loading = true
        let root = Store.shared.root
        DispatchQueue.global(qos: .utility).async { [weak self] in
            let since = Calendar.current.date(byAdding: .day, value: -(Self.dayCount + 1), to: Date()) ?? Date()
            let out = Self.gitLog(root: root, since: Self.key(since))
            let parsed = MurekkepSayim.parse(out)
            DispatchQueue.main.async {
                guard let self else { return }
                self.loading = false
                self.counts = parsed
                self.liveToday = 0
                self.needsDisplay = true
                self.drawToday(force: true)
            }
        }
    }

    private static func gitLog(root: URL, since: String) -> String {
        let p = Process()
        p.executableURL = URL(fileURLWithPath: "/usr/bin/git")
        p.arguments = ["-C", root.path, "-c", "core.quotepath=off", "log", "--since=\(since) 00:00",
                       "-p", "--unified=0", "--no-color", "--no-ext-diff", "--no-renames",
                       "--format=gün:%ad", "--date=short", "--", "*.txt"]
        let pipe = Pipe()
        p.standardOutput = pipe
        p.standardError = FileHandle.nullDevice
        do { try p.run() } catch { return "" }
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        p.waitUntilExit()
        return String(decoding: data, as: UTF8.self)
    }

    /// Yazarken: bugünkü leke biraz büyür ve yavaşça nefes alır.
    func typed(_ n: Int) {
        liveToday += max(0, n)
        drawToday(force: false)
        breathe(true)
        idle?.cancel()
        let w = DispatchWorkItem { [weak self] in self?.breathe(false) }
        idle = w
        DispatchQueue.main.asyncAfter(deadline: .now() + 6, execute: w)
    }

    // MARK: - Çizim

    private func center(_ i: Int) -> CGPoint {
        let pad: CGFloat = 18
        let step = (bounds.width - 2 * pad) / CGFloat(Self.dayCount - 1)
        return CGPoint(x: pad + step * CGFloat(i), y: bounds.height / 2 + 2)
    }

    /// Güne bağlı sabit "rastgele" (her açılışta aynı leke).
    private static func rng(_ d: Date) -> () -> CGFloat {
        var s = UInt64(max(1, Int(d.timeIntervalSince1970 / 86400))) &* 0x9E3779B97F4A7C15
        return {
            s ^= s >> 12; s ^= s << 25; s ^= s >> 27
            return CGFloat(Double((s &* 2685821657736338717) >> 11) / Double(1 << 53))
        }
    }

    private func drawBlot(at c: CGPoint, harf: Int, day: Date) {
        guard let (r, a) = MurekkepSayim.leke(harf).map({ (CGFloat($0.radius), CGFloat($0.alpha)) }) else { return }
        let rand = Self.rng(day)
        let ink = Theme.resolve(Theme.lavender, in: self)
        let sage = Theme.resolve(Theme.fresh, in: self)
        let color = ink.blended(withFraction: rand() * 0.6, of: sage) ?? ink
        // Üst üste binen üç yumuşak damla + soluk kenar: suluboya gibi.
        for _ in 0..<3 {
            let rr = r * (0.7 + rand() * 0.45)
            let dx = (rand() - 0.5) * r * 0.6, dy = (rand() - 0.5) * r * 0.5
            let rect = NSRect(x: c.x + dx - rr, y: c.y + dy - rr * 0.9, width: rr * 2, height: rr * 1.8)
            color.withAlphaComponent(a * 0.42).setFill()
            NSBezierPath(ovalIn: rect).fill()
        }
        let edge = NSBezierPath(ovalIn: NSRect(x: c.x - r, y: c.y - r * 0.88, width: r * 2, height: r * 1.76))
        edge.lineWidth = 0.6
        color.withAlphaComponent(a * 0.35).setStroke()
        edge.stroke()
    }

    override func draw(_ dirtyRect: NSRect) {
        // Liste altından akmasın diye kâğıt rengi; üstte yumuşak bir geçiş.
        let paper = Theme.resolve(Theme.sidebar, in: self)
        NSGradient(colors: [paper.withAlphaComponent(0), paper, paper],
                   atLocations: [0, 0.35, 1], colorSpace: .sRGB)?.draw(in: bounds, angle: 90)
        let ds = days
        for (i, d) in ds.enumerated() where i < ds.count - 1 {
            drawBlot(at: center(i), harf: counts[Self.key(d)] ?? 0, day: d)
        }
    }

    override func layout() {
        super.layout()
        drawToday(force: true)
    }

    override func viewDidChangeEffectiveAppearance() {
        super.viewDidChangeEffectiveAppearance()
        drawToday(force: true)
    }

    /// Bugünün lekesi ayrı katmanda (nefes alabilsin diye).
    private func drawToday(force: Bool) {
        guard let d = days.last else { return }
        let harf = (counts[Self.key(d)] ?? 0) + liveToday
        let bucket = harf / 40
        guard force || bucket != lastDrawnToday else { return }
        lastDrawnToday = bucket
        let size: CGFloat = 22
        let c = center(Self.dayCount - 1)
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        today.bounds = CGRect(x: 0, y: 0, width: size, height: size)
        today.position = c
        today.contentsScale = window?.backingScaleFactor ?? 2
        today.contents = NSImage(size: NSSize(width: size, height: size), flipped: true) { [weak self] _ in
            self?.drawBlot(at: CGPoint(x: size / 2, y: size / 2), harf: harf, day: d)
            return true
        }
        CATransaction.commit()
    }

    private func breathe(_ on: Bool) {
        guard on != breathing else { return }
        breathing = on
        if on {
            let s = CABasicAnimation(keyPath: "transform.scale")
            s.fromValue = 1; s.toValue = 1.14
            let o = CABasicAnimation(keyPath: "opacity")
            o.fromValue = 1; o.toValue = 0.72
            let g = CAAnimationGroup()
            g.animations = [s, o]
            g.duration = 3.2
            g.autoreverses = true
            g.repeatCount = .infinity
            g.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
            today.add(g, forKey: "nefes")
        } else {
            // Bulunduğu yerden yavaşça dinlenmeye döner (keskin sıçrama yok).
            let p = today.presentation()
            let scale = (p?.value(forKeyPath: "transform.scale") as? CGFloat) ?? 1
            let op = p?.opacity ?? 1
            today.removeAnimation(forKey: "nefes")
            let s = CABasicAnimation(keyPath: "transform.scale")
            s.fromValue = scale; s.toValue = 1
            let o = CABasicAnimation(keyPath: "opacity")
            o.fromValue = op; o.toValue = 1
            let g = CAAnimationGroup()
            g.animations = [s, o]
            g.duration = 1.6
            g.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
            today.add(g, forKey: "dinlen")
        }
    }
}
