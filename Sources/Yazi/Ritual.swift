import AppKit

// Ritüel ve atmosfer: Yarın için tek satır, Eşik, Temmet, daktilo zili, Yaprak,
// Vakit ışığı, Mürekkep izi. Hepsi yerel, tokensiz; her biri kendi Feature anahtarıyla açılır.

/// Ritüellerin durumu (EditorController'a saklı özellik eklenemediği için ayrı tutulur).
final class Ritual {
    static let shared = Ritual()
    weak var editor: EditorController?

    // Yarın
    var askedTomorrow = false
    // Eşik
    var esik: EsikState?
    // Zil ve yaprak
    private var lastURL: URL?
    private var lastLength = 0
    private var bellLine = -1
    private var pages: [URL: Int] = [:]
    private var dimmed: (url: URL, range: NSRange)?
    private var savedInsets: NSEdgeInsets?
    private let leafLabel = NSTextField(labelWithString: "")
    // Vakit ışığı
    private var ton = Ton.yok
    private var vakitTimer: Timer?
    private var vakitToken = 0
    // Mürekkep izi
    let murekkep = MurekkepView()
    private var murekkepTimer: Timer?
    private var sidebarInsets: NSEdgeInsets?

    private init() {}

    func attach(_ e: EditorController) {
        editor = e
        let nc = NotificationCenter.default
        nc.addObserver(forName: Feature.changed, object: nil, queue: .main) { [weak self] n in
            if let f = n.object as? Feature { self?.featureChanged(f) }
        }
        nc.addObserver(forName: NSText.didChangeNotification, object: e.textView, queue: .main) { [weak self] _ in
            self?.textChanged()
        }
        // Daktilo kapanınca ya da başka yazıya geçilince yaprak izleri silinsin.
        nc.addObserver(forName: UserDefaults.didChangeNotification, object: nil, queue: .main) { [weak self] _ in
            self?.refreshYaprak()
        }
        nc.addObserver(forName: NSTextView.didChangeSelectionNotification, object: e.textView, queue: .main) { [weak self] _ in
            self?.refreshYaprak()
        }

        if let host = e.card.superview {
            leafLabel.font = Theme.uiFont
            leafLabel.textColor = Theme.faint
            leafLabel.alphaValue = 0
            leafLabel.translatesAutoresizingMaskIntoConstraints = false
            host.addSubview(leafLabel)
            NSLayoutConstraint.activate([
                leafLabel.trailingAnchor.constraint(equalTo: host.trailingAnchor, constant: -24),
                leafLabel.bottomAnchor.constraint(equalTo: host.bottomAnchor, constant: -16),
            ])
        }

        applyVakit(animated: false)
        // Birkaç dakikalık adımda renk farkı 255'te birden küçük: geçiş gözle seçilmez.
        vakitTimer = Timer.scheduledTimer(withTimeInterval: 240, repeats: true) { [weak self] _ in
            self?.applyVakit(animated: false)
        }
        setupMurekkep(e)
    }

    private func featureChanged(_ f: Feature) {
        guard let e = editor else { return }
        switch f {
        case .esik: if !f.isOn { e.endThreshold() }
        case .temmet:
            for s in e.sessions.values { e.restyle(s.storage, range: NSRange(location: 0, length: s.storage.length)) }
            e.sidebar.reload(selecting: e.current?.url)
        case .yaprak: refreshYaprak()
        case .vakitIsigi: applyVakit(animated: true, duration: 9)
        case .murekkepIzi: showMurekkep(f.isOn)
        default: break
        }
    }

    // MARK: - Yazarken (zil, yaprak, mürekkep nefesi)

    private func textChanged() {
        guard let e = editor, let s = e.current, !e.internalEdit else {
            if let e = editor { lastLength = e.textView.string.utf16.count }
            return
        }
        let ns = s.storage.string as NSString
        let len = ns.length
        defer { lastLength = len; lastURL = s.url }
        guard s.url == lastURL else { bellLine = -1; return }
        let delta = len - lastLength
        if delta > 0, Feature.murekkepIzi.isOn { murekkep.typed(delta) }
        refreshYaprak()
        guard e.textView.typewriter, delta > 0, delta <= 2, len > 0 else { return }
        let last = ns.character(at: len - 1)
        if Feature.sayoZili.isOn { ring(e, ns: ns, last: last) }
        if Feature.yaprak.isOn, last == 10 || last == 32 { countPage(e, s) }
    }

    /// Satır sonuna ~6 harf kala zil (satır başına bir kez), Enter'da şaryo.
    private func ring(_ e: EditorController, ns: NSString, last: unichar) {
        if last == 10 {
            bellLine = -1
            Zil.shared.carriage()
            return
        }
        guard let lm = e.textView.layoutManager, let tc = e.textView.textContainer else { return }
        let glyph = lm.glyphIndexForCharacter(at: ns.length - 1)
        var line = NSRange()
        let used = lm.lineFragmentUsedRect(forGlyphAt: glyph, effectiveRange: &line)
        let avail = tc.size.width - 2 * tc.lineFragmentPadding
        let charW = max(4, ("n" as NSString).size(withAttributes: [.font: Theme.bodyFont]).width)
        let left = (avail - used.width) / charW
        if left <= 6 && line.location != bellLine {
            bellLine = line.location
            Zil.shared.bell()
        }
    }

    // MARK: - Yaprak

    static let wordsPerLeaf = 250

    private func countPage(_ e: EditorController, _ s: DocSession) {
        let page = Metin.wordCount(s.storage.string) / Self.wordsPerLeaf + 1
        defer { pages[s.url] = page }
        guard let old = pages[s.url], page > old else { return }
        turnLeaf(e, s, page: page)
    }

    /// Yeni yaprak: kâğıt yumuşakça kayar, eski yazı biraz söner, köşede "3. yaprak" belirip kaybolur.
    private func turnLeaf(_ e: EditorController, _ s: DocSession, page: Int) {
        guard let lm = e.textView.layoutManager, let tc = e.textView.textContainer else { return }
        let tv = e.textView!
        let ns = s.storage.string as NSString
        let start = EditorController.protectedEnd(ns)
        let end = ns.length
        guard end > start else { return }

        // Son satır üste yakın gelebilsin diye altta boşluk.
        let clip = e.scroll.contentView
        if savedInsets == nil {
            savedInsets = e.scroll.contentInsets
            e.scroll.automaticallyAdjustsContentInsets = false
        }
        var ins = savedInsets!
        ins.bottom += clip.bounds.height * 0.7
        e.scroll.contentInsets = ins

        lm.ensureLayout(for: tc)
        let glyph = lm.glyphIndexForCharacter(at: max(0, end - 1))
        let lineRect = lm.lineFragmentRect(forGlyphAt: glyph, effectiveRange: nil)
        let targetY = max(-ins.top, lineRect.minY + tv.textContainerOrigin.y - 70)
        let fromY = clip.bounds.origin.y
        Tween.run(1.6, step: { t in
            clip.scroll(to: NSPoint(x: clip.bounds.origin.x, y: fromY + (targetY - fromY) * t))
            e.scroll.reflectScrolledClipView(clip)
        })

        let ink = Theme.resolve(Theme.ink, in: tv)
        let paper = Theme.resolve(Theme.paper, in: tv)
        let dim = ink.blended(withFraction: 0.38, of: paper) ?? ink
        // Önceki yapraklar zaten sönük; yalnızca biten yaprak söner.
        let from = dimmed.flatMap { $0.url == s.url ? min($0.range.upperBound, end) : nil } ?? start
        let fresh = NSRange(location: from, length: end - from)
        dimmed = (s.url, NSRange(location: start, length: end - start))
        if from > start { lm.addTemporaryAttribute(.foregroundColor, value: dim, forCharacterRange: NSRange(location: start, length: from - start)) }
        Tween.run(1.4, step: { [weak self] t in
            guard let self, let d = self.dimmed, d.url == s.url, fresh.upperBound <= (tv.string as NSString).length else { return }
            lm.addTemporaryAttribute(.foregroundColor, value: ink.blended(withFraction: t, of: dim) ?? dim,
                                     forCharacterRange: fresh)
        })

        leafLabel.stringValue = L("%d. yaprak", page)
        Tween.fade(leafLabel, to: 1, duration: 1.2) { [weak self] in
            Tween.after(2.4) { if let l = self?.leafLabel { Tween.fade(l, to: 0, duration: 1.8) } }
        }
    }

    /// Daktilo ya da Yaprak kapandıysa, ya da yazı değiştiyse sönükleştirmeyi ve boşluğu kaldır.
    func refreshYaprak() {
        guard let e = editor else { return }
        let active = Feature.yaprak.isOn && e.textView.typewriter
        if let d = dimmed, d.url != e.current?.url {
            // Başka yazıya geçildi: izler o yazıya taşınmasın.
            dimmed = nil
            let len = (e.textView.string as NSString).length
            e.textView.layoutManager?.removeTemporaryAttribute(.foregroundColor, forCharacterRange: NSRange(location: 0, length: len))
        }
        if let d = dimmed, !active {
            dimmed = nil
            if let lm = e.textView.layoutManager {
                let len = (e.textView.string as NSString).length
                let r = NSIntersectionRange(d.range, NSRange(location: 0, length: len))
                let ink = Theme.resolve(Theme.ink, in: e.textView)
                let paper = Theme.resolve(Theme.paper, in: e.textView)
                let dim = ink.blended(withFraction: 0.38, of: paper) ?? ink
                if r.length > 0 {
                    Tween.run(1.0, step: { t in
                        lm.addTemporaryAttribute(.foregroundColor, value: dim.blended(withFraction: t, of: ink) ?? ink,
                                                 forCharacterRange: r)
                    }, done: {
                        let n = (e.textView.string as NSString).length
                        lm.removeTemporaryAttribute(.foregroundColor, forCharacterRange: NSIntersectionRange(r, NSRange(location: 0, length: n)))
                    })
                }
            }
        }
        if !active, let i = savedInsets {
            savedInsets = nil
            e.scroll.contentInsets = i
            e.scroll.automaticallyAdjustsContentInsets = true
        }
    }

    // MARK: - Vakit ışığı

    private func targetTon() -> Ton {
        guard Feature.vakitIsigi.isOn else { return .yok }
        let now = Date()
        let k = Gunes.konum()
        return VakitIsigi.ton(at: now, Gunes.vakitler(for: now, lat: k.lat, lon: k.lon))
    }

    /// Kâğıdın tonu: birkaç dakikada bir yeniden hesaplanır, uzun ve sezilmez bir geçişle.
    func applyVakit(animated: Bool, duration: Double = 30) {
        let target = targetTon()
        let from = ton
        vakitToken += 1
        let my = vakitToken
        guard animated, from != target else { setTon(target); return }
        var lastStep = -1
        Tween.run(duration, step: { [weak self] t in
            guard let self, self.vakitToken == my else { return }
            // Saniyede birkaç kez yeter; fark zaten gözle seçilmez.
            let step = Int(t * duration * 4)
            guard step != lastStep || t >= 1 else { return }
            lastStep = step
            self.setTon(Ton.lerp(from, target, Double(t)))
        })
    }

    private func setTon(_ t: Ton) {
        guard t != ton else { return }
        ton = t
        Theme.vakit = (NSColor(srgbRed: t.r, green: t.g, blue: t.b, alpha: 1), CGFloat(t.amount))
        guard let e = editor else { return }
        e.window?.backgroundColor = Theme.paper
        e.textView.backgroundColor = Theme.paper
        e.scroll.backgroundColor = Theme.paper
        func refresh(_ v: NSView) { v.needsDisplay = true; v.subviews.forEach(refresh) }
        if let cv = e.window?.contentView { refresh(cv) }
    }

    // MARK: - Mürekkep izi

    private func setupMurekkep(_ e: EditorController) {
        let side = e.sidebar.view
        murekkep.alphaValue = 0
        murekkep.isHidden = true
        side.addSubview(murekkep)
        NSLayoutConstraint.activate([
            murekkep.leadingAnchor.constraint(equalTo: side.leadingAnchor),
            murekkep.trailingAnchor.constraint(equalTo: side.trailingAnchor),
            murekkep.bottomAnchor.constraint(equalTo: side.bottomAnchor),
            murekkep.heightAnchor.constraint(equalToConstant: MurekkepView.height),
        ])
        murekkepTimer = Timer.scheduledTimer(withTimeInterval: 20 * 60, repeats: true) { [weak self] _ in
            if Feature.murekkepIzi.isOn { self?.murekkep.reload() }
        }
        if Feature.murekkepIzi.isOn { showMurekkep(true, duration: 1.6) }
    }

    private func showMurekkep(_ on: Bool, duration: Double = 1.2) {
        guard let e = editor else { return }
        let list = e.sidebar.view.subviews.compactMap { $0 as? NSScrollView }.first
        if on {
            murekkep.reload()
            murekkep.isHidden = false
            Tween.fade(murekkep, to: 1, duration: duration)
            if let l = list, sidebarInsets == nil {
                sidebarInsets = l.contentInsets
                l.automaticallyAdjustsContentInsets = false
                var i = l.contentInsets
                i.bottom += MurekkepView.height
                l.contentInsets = i
            }
        } else {
            Tween.fade(murekkep, to: 0, duration: duration) { [weak self] in
                if !Feature.murekkepIzi.isOn { self?.murekkep.isHidden = true }
            }
            if let l = list, let i = sidebarInsets {
                sidebarInsets = nil
                l.contentInsets = i
                l.automaticallyAdjustsContentInsets = true
            }
        }
    }

    // MARK: - Kayıtlar (.yazi/yarin.json, .yazi/durum.json)

    private static func readJSON(_ name: String) -> [String: [String: String]] {
        let url = Store.shared.meta.appendingPathComponent(name)
        guard let d = try? Data(contentsOf: url),
              let o = try? JSONSerialization.jsonObject(with: d) as? [String: [String: String]] else { return [:] }
        return o
    }

    private static func writeJSON(_ obj: [String: [String: String]], _ name: String) {
        let url = Store.shared.meta.appendingPathComponent(name)
        guard let d = try? JSONSerialization.data(withJSONObject: obj, options: [.prettyPrinted, .sortedKeys]) else { return }
        try? d.write(to: url, options: .atomic)
    }

    static func saveTomorrow(_ text: String, for url: URL) {
        var o = readJSON("yarin.json")
        o[url.lastPathComponent] = ["metin": text, "tarih": ISO8601DateFormatter().string(from: Date())]
        writeJSON(o, "yarin.json")
    }

    /// Son birkaç gün içinde bırakılmış "yarın" satırı.
    static func tomorrowLine(for url: URL, within days: Double = 4) -> String? {
        guard let e = readJSON("yarin.json")[url.lastPathComponent], let t = e["metin"], !t.isEmpty,
              let ds = e["tarih"], let d = ISO8601DateFormatter().date(from: ds),
              Date().timeIntervalSince(d) < days * 86400 else { return nil }
        return t
    }

    private static var durum: [String: [String: String]]?

    static func markFinished(_ url: URL) {
        var o = durum ?? readJSON("durum.json")
        o[url.lastPathComponent] = ["durum": "bitti", "tarih": ISO8601DateFormatter().string(from: Date())]
        durum = o
        writeJSON(o, "durum.json")
    }

    /// Kenar çubuğunda biten yazının yanında küçük, soluk bir işaret.
    static func finishedBadge(for url: URL) -> NSAttributedString {
        guard Feature.temmet.isOn else { return NSAttributedString() }
        if durum == nil { durum = readJSON("durum.json") }
        guard durum?[url.lastPathComponent]?["durum"] == "bitti" else { return NSAttributedString() }
        return NSAttributedString(string: "  ✓", attributes: [
            .font: Theme.uiFont, .foregroundColor: Theme.faint.withAlphaComponent(0.7)])
    }

    // MARK: - Temmet satırının korunması

    static func isTemmet(_ ns: NSString, paragraph p: NSRange) -> Bool {
        guard Feature.temmet.isOn else { return false }
        return TemmetSatiri.prefixes.contains { pfx in
            let n = (pfx as NSString).length
            return p.length >= n && ns.substring(with: NSRange(location: p.location, length: n)) == pfx
        }
    }

    static func inTemmet(_ ns: NSString, at loc: Int) -> Bool {
        guard Feature.temmet.isOn, ns.length > 0 else { return false }
        let p = ns.paragraphRange(for: NSRange(location: min(loc, ns.length), length: 0))
        return isTemmet(ns, paragraph: p)
    }

    /// Düzeltme bölgesinden Temmet satırını çıkarır (Claude oraya hiç bakmaz).
    static func excludingTemmet(_ reg: NSRange, in ns: NSString) -> NSRange {
        guard let t = TemmetSatiri.range(in: ns), NSIntersectionRange(reg, t).length > 0 else { return reg }
        if reg.location < t.location {
            var end = t.location
            while end > reg.location, let c = UnicodeScalar(ns.character(at: end - 1)),
                  CharacterSet.whitespacesAndNewlines.contains(c) { end -= 1 }
            return NSRange(location: reg.location, length: end - reg.location)
        }
        let start = min(reg.upperBound, t.upperBound)
        return NSRange(location: start, length: reg.upperBound - start)
    }

    /// Temmet satırına değecek değişiklikleri atar (son güvence).
    static func sparingTemmet(_ changes: [Change], in text: String) -> [Change] {
        let ns = text as NSString
        guard let t = TemmetSatiri.range(in: ns) else { return changes }
        return changes.filter { c in
            guard let r = Diff.locate(c, in: ns, before: ns.length) else { return true }
            return NSIntersectionRange(r, t).length == 0 && !(r.location > t.location && r.location < t.upperBound)
        }
    }
}

/// Eşik ritüelinin anlık durumu.
extension Ritual {
    /// Bitiş satırının tarih/sayı biçimi, arayüz diline göre. Önekler ("Temmet · ", "Son · ")
    /// belgede saklanan işaretlerdir, çevrilmez.
    static var temmetBicimi: TarihBicimi {
        var b = TarihBicimi()
        switch Dil.arayuz {
        case .tr:
            break
        case .en:
            b.aylar = ["January", "February", "March", "April", "May", "June",
                       "July", "August", "September", "October", "November", "December"]
            b.hicriAylar = ["Muharram", "Safar", "Rabi al-Awwal", "Rabi al-Thani", "Jumada al-Ula", "Jumada al-Akhirah",
                            "Rajab", "Shaban", "Ramadan", "Shawwal", "Dhu al-Qadah", "Dhu al-Hijjah"]
            b.ayOnce = true
            b.kelime = "words"
            b.kelimeTekil = "word"
            b.binlik = ","
        case .az:
            b.aylar = ["Yanvar", "Fevral", "Mart", "Aprel", "May", "İyun",
                       "İyul", "Avqust", "Sentyabr", "Oktyabr", "Noyabr", "Dekabr"]
            b.hicriAylar = ["Məhərrəm", "Səfər", "Rəbiüləvvəl", "Rəbiülaxır", "Cəmadiyələvvəl", "Cəmadiyəlaxır",
                            "Rəcəb", "Şaban", "Ramazan", "Şəvval", "Zilqədə", "Zilhiccə"]
            b.kelime = "söz"
        }
        return b
    }
}

final class EsikState {
    var monitor: Any?
    var label: NSTextField?
    var ending = false
}

/// Kapanışta tek satır: "Yarın nereden devam edeceksin?"
final class TomorrowPrompt: NSView, NSTextFieldDelegate {
    let question = NSTextField(labelWithString: L("Yarın nereden devam edeceksin?"))
    let field = NSTextField()
    var onDone: ((String) -> Void)?
    private var finished = false
    private var idle: DispatchWorkItem?
    private let opened = Date()

    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
        layer?.cornerRadius = 18
        alphaValue = 0
        translatesAutoresizingMaskIntoConstraints = false
        question.font = Theme.cardFont
        question.textColor = Theme.faint
        field.isBordered = false
        field.isBezeled = false
        field.drawsBackground = false
        field.focusRingType = .none
        field.font = Theme.cardFont
        field.textColor = Theme.ink
        field.cell?.usesSingleLineMode = true
        field.cell?.isScrollable = true
        field.delegate = self
        for v in [question, field] {
            v.translatesAutoresizingMaskIntoConstraints = false
            addSubview(v)
        }
        NSLayoutConstraint.activate([
            question.topAnchor.constraint(equalTo: topAnchor, constant: 18),
            question.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 26),
            question.trailingAnchor.constraint(lessThanOrEqualTo: trailingAnchor, constant: -26),
            field.topAnchor.constraint(equalTo: question.bottomAnchor, constant: 8),
            field.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 24),
            field.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -26),
            field.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -18),
        ])
    }
    required init?(coder: NSCoder) { fatalError() }

    override var wantsUpdateLayer: Bool { true }
    override func updateLayer() { layer?.backgroundColor = Theme.card.cgColor }

    func appear() {
        Tween.fade(self, to: 1, duration: 0.9)
        window?.makeFirstResponder(field)
        armIdle()
    }

    func control(_ control: NSControl, textView: NSTextView, doCommandBy sel: Selector) -> Bool {
        if sel == #selector(NSResponder.insertNewline(_:)) { finish(field.stringValue); return true }
        if sel == #selector(NSResponder.cancelOperation(_:)) { finish(""); return true }
        return false
    }

    func controlTextDidChange(_ n: Notification) { armIdle() }

    /// Bekletmez: bir süre dokunulmazsa yazılan (ya da boş) kabul edilir, kapanış sürer.
    private func armIdle() {
        idle?.cancel()
        let w = DispatchWorkItem { [weak self] in self?.finish(self?.field.stringValue ?? "") }
        idle = w
        let left = max(1, 120 - Date().timeIntervalSince(opened))
        DispatchQueue.main.asyncAfter(deadline: .now() + min(20, left), execute: w)
    }

    func finish(_ text: String) {
        guard !finished else { return }
        finished = true
        idle?.cancel()
        let t = text.trimmingCharacters(in: .whitespacesAndNewlines)
        Tween.fade(self, to: 0, duration: 0.7) { [weak self] in
            self?.removeFromSuperview()
            self?.onDone?(t)
        }
    }
}

extension EditorController {
    // MARK: - Yarın için tek satır

    /// Çıkışta sorulacaksa soruyu gösterir ve true döner; cevap gelince `then` çağrılır.
    func askTomorrow(then: @escaping () -> Void) -> Bool {
        let r = Ritual.shared
        guard Feature.yarinSatiri.isOn, !r.askedTomorrow, let s = current, let w = window,
              w.isVisible, !w.isMiniaturized, NSApp.isActive,
              s.storage.string != s.openedText, let host = card.superview else { return false }
        r.askedTomorrow = true
        endThreshold()
        flushSave(s)
        card.hide()
        let p = TomorrowPrompt()
        host.addSubview(p)
        NSLayoutConstraint.activate([
            p.centerXAnchor.constraint(equalTo: host.centerXAnchor),
            p.bottomAnchor.constraint(equalTo: host.bottomAnchor, constant: -36),
            p.widthAnchor.constraint(equalToConstant: 520),
        ])
        let url = s.url
        p.onDone = { text in
            if !text.isEmpty { Ritual.saveTomorrow(text, for: url) }
            then()
        }
        p.appear()
        return true
    }

    // MARK: - Eşik (açılış ritüeli)

    func startThreshold() {
        guard Feature.esik.isOn, Ritual.shared.esik == nil, let s = current,
              let lm = textView.layoutManager, let tc = textView.textContainer else { return }
        let text = s.storage.string
        let ns = text as NSString
        let bEnd = Self.protectedEnd(ns)
        // Yeni ya da boş yazıda eşik yok.
        guard bEnd > 0, Metin.body(text).contains(where: { $0.isLetter }) else { return }
        let line = Ritual.tomorrowLine(for: s.url) ?? Metin.lastSentence(text)

        lm.addTemporaryAttribute(.foregroundColor, value: NSColor.clear,
                                 forCharacterRange: NSRange(location: 0, length: ns.length))
        textView.insertionPointColor = .clear
        let st = EsikState()
        Ritual.shared.esik = st
        // İlk tuş yutulmaz: olay yoluna devam eder, ritüel yalnızca çekilir.
        st.monitor = NSEvent.addLocalMonitorForEvents(matching: [.keyDown, .leftMouseDown, .rightMouseDown, .scrollWheel]) { [weak self] e in
            self?.endThreshold()
            return e
        }

        DispatchQueue.main.async { [self] in
            guard Ritual.shared.esik === st else { return }
            layoutColumn()
            lm.ensureLayout(for: tc)
            let clip = scroll.contentView
            clip.scroll(to: NSPoint(x: 0, y: -scroll.contentInsets.top))
            scroll.reflectScrolledClipView(clip)

            // Bismillah yavaşça belirir.
            let lav = Theme.resolve(Theme.lavender, in: textView)
            let bRange = NSRange(location: 0, length: bEnd)
            Tween.run(2.2, step: { t in
                guard !st.ending else { return }
                lm.addTemporaryAttribute(.foregroundColor, value: lav.withAlphaComponent(t), forCharacterRange: bRange)
            })

            // Altında, ortada ve soluk: yarın satırı ya da yarım kalan son cümle.
            if let line {
                let g = lm.glyphRange(forCharacterRange: NSRange(location: 0, length: max(1, bEnd - 1)), actualCharacterRange: nil)
                let rect = lm.boundingRect(forGlyphRange: g, in: tc)
                let inset = textView.textContainerInset.width
                let w = max(200, textView.bounds.width - 2 * inset - 40)
                let l = NSTextField(wrappingLabelWithString: "")
                let p = NSMutableParagraphStyle()
                p.alignment = .center
                p.lineHeightMultiple = 1.3
                l.attributedStringValue = NSAttributedString(string: line, attributes: [
                    .font: Theme.cardFont, .foregroundColor: Theme.faint, .paragraphStyle: p])
                l.maximumNumberOfLines = 3
                l.preferredMaxLayoutWidth = w
                l.alphaValue = 0
                let h = l.fittingSize.height
                l.frame = NSRect(x: (textView.bounds.width - w) / 2, y: textView.textContainerOrigin.y + rect.maxY + 34,
                                 width: w, height: h)
                textView.addSubview(l)
                st.label = l
                Tween.after(1.6) { if !st.ending { Tween.fade(l, to: 0.85, duration: 1.8) } }
            }
            Tween.after(8.5) { [weak self] in
                if Ritual.shared.esik === st { self?.endThreshold() }
            }
        }
    }

    /// Ritüel çekilir: o anki görüntü üstte kalıp yavaşça söner, altında yazı her zamanki gibi belirir.
    func endThreshold() {
        guard let st = Ritual.shared.esik, !st.ending else { return }
        st.ending = true
        Ritual.shared.esik = nil
        if let m = st.monitor { NSEvent.removeMonitor(m) }

        var overlay: NSImageView?
        if let host = scroll.superview, scroll.bounds.width > 0,
           let rep = scroll.bitmapImageRepForCachingDisplay(in: scroll.bounds) {
            scroll.cacheDisplay(in: scroll.bounds, to: rep)
            let img = NSImage(size: scroll.bounds.size)
            img.addRepresentation(rep)
            let iv = NSImageView(frame: scroll.frame)
            iv.image = img
            iv.imageScaling = .scaleAxesIndependently
            iv.autoresizingMask = [.width, .height]
            host.addSubview(iv, positioned: .above, relativeTo: scroll)
            overlay = iv
        }
        st.label?.removeFromSuperview()
        if let lm = textView.layoutManager {
            lm.removeTemporaryAttribute(.foregroundColor,
                                        forCharacterRange: NSRange(location: 0, length: (textView.string as NSString).length))
        }
        textView.insertionPointColor = textView.typewriter ? .clear : Theme.lavender
        placeCursorAtEnd()
        if let iv = overlay {
            Tween.fade(iv, to: 0, duration: 1.4) { iv.removeFromSuperview() }
        } else {
            scroll.alphaValue = 0
            Tween.fade(scroll, to: 1, duration: 1.2)
        }
    }

    // MARK: - Temmet

    @objc func finishPiece(_ sender: Any? = nil) {
        guard Feature.temmet.isOn, let s = current else { return }
        endThreshold()
        card.hide()
        var ns = s.storage.string as NSString
        internalEdit = true
        defer { internalEdit = false }

        if let old = TemmetSatiri.range(in: ns) {
            let a = NSAlert()
            a.messageText = L("Bu yazının zaten bir temmet satırı var.")
            a.informativeText = L("Bugünün tarihi ve güncel kelime sayısıyla yenilensin mi?")
            a.addButton(withTitle: L("Yenile"))
            a.addButton(withTitle: L("Vazgeç"))
            guard a.runModal() == .alertFirstButtonReturn else { return }
            guard textView.shouldChangeText(in: old, replacementString: "") else { return }
            let before = s.storage.string
            s.storage.replaceCharacters(in: old, with: "")
            textView.didChangeText()
            if s.baseline == before { s.baseline = s.storage.string }
            ns = s.storage.string as NSString
        }

        let words = Metin.wordCount(s.storage.string)
        let line = TemmetSatiri.make(date: Date(), words: words, dini: Paket.dini.isOn, bicim: Ritual.temmetBicimi)
        let lead = ns.length == 0 || ns.character(at: ns.length - 1) == 10 ? "" : "\n"
        let insert = lead + line + "\n"
        let at = NSRange(location: ns.length, length: 0)
        guard textView.shouldChangeText(in: at, replacementString: insert) else { return }
        let before = s.storage.string
        s.storage.replaceCharacters(in: at, with: NSAttributedString(string: insert, attributes: Theme.temmetAttributes))
        textView.didChangeText()
        // Temmet satırı Claude'a gitmez: yazı zaten bakılmışsa "son bakılan hâl"e de eklenir.
        if s.baseline == before { s.baseline = s.storage.string }
        let lineRange = NSRange(location: at.location + (lead as NSString).length, length: (line as NSString).length)
        restyle(s.storage, range: NSRange(location: at.location, length: (insert as NSString).length))
        placeCursorAtEnd()

        // Satır soluk mürekkeple yavaşça belirir.
        if let lm = textView.layoutManager {
            let paper = Theme.resolve(Theme.paper, in: textView)
            let faint = Theme.resolve(Theme.faint, in: textView)
            Tween.run(1.8, step: { [weak self] t in
                guard let self, lineRange.upperBound <= (self.textView.string as NSString).length else { return }
                lm.addTemporaryAttribute(.foregroundColor, value: paper.blended(withFraction: t, of: faint) ?? faint,
                                         forCharacterRange: lineRange)
            }, done: { [weak self] in
                guard let self, lineRange.upperBound <= (self.textView.string as NSString).length else { return }
                lm.removeTemporaryAttribute(.foregroundColor, forCharacterRange: lineRange)
            })
        }

        flushSave(s)
        Store.shared.commit("temmet")
        Ritual.markFinished(s.url)
        sidebar.reload(selecting: s.url)
        status.show(L("temmet"), for: 3)
    }
}
