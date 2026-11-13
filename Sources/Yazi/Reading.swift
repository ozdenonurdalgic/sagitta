import AppKit
import AVFoundation

// Okuma ve gözden geçirme: İskelet (fn+O), Okur Gözü (fn+R), Sesli okuma (fn+B),
// Yankı haritası, Kesikler defteri, İlham önbelleği. Saf mantık ReadingLogic.swift'te.

/// Okuma özelliklerinin durumu (uzantılar saklı özellik tutamadığı için tek nesne).
final class ReadingState: NSObject, AVSpeechSynthesizerDelegate {
    static let shared = ReadingState()
    weak var editor: EditorController?

    // Okur Gözü
    var reader = false
    /// Okur Gözü'ne girerken İleri mod açıktı: çıkınca akışa geri dönülür.
    var ileriOnce = false
    /// Okur Gözü'nde açık notun ⟦ yeri ve yazılan son karakterin sonrası.
    var noteStart: Int?
    var noteEnd = 0
    var echoes: [NSRange] = []
    var modeToken = 0
    var lastBlocked = Date.distantPast

    // Kartlar
    enum ListKind { case outline, cuts }
    lazy var list = ListCard()
    var listKind: ListKind?

    // Sesli okuma (konuşucu ilk kullanımda kurulur)
    struct Spoken { var range: NSRange; let say: String; let orig: String }
    lazy var synth: AVSpeechSynthesizer = {
        let s = AVSpeechSynthesizer()
        s.delegate = self
        return s
    }()
    var queue: [Spoken] = []
    var index = 0
    var speaking = false
    var spokenRange: NSRange?
    var utterance: AVSpeechUtterance?
    var voice: AVSpeechSynthesisVoice?
    var tintIDs: [Int: Int] = [:]

    // İlham önbelleği: "tür:yazı" → {baglam, ilham}
    lazy var inspirations: [String: [String: String]] = {
        guard let d = try? Data(contentsOf: Self.cacheURL),
              let o = try? JSONSerialization.jsonObject(with: d) as? [String: [String: String]] else { return [:] }
        return o
    }()
    static var cacheURL: URL { Store.shared.meta.appendingPathComponent("ilham_onbellek.json") }

    override init() {
        super.init()
        NotificationCenter.default.addObserver(self, selector: #selector(featureChanged(_:)),
                                               name: Feature.changed, object: nil)
    }

    /// Bir özellik kapatılınca açık olan hâli yumuşakça kapanır.
    @objc func featureChanged(_ n: Notification) {
        guard let f = n.object as? Feature, let ed = editor else { return }
        switch f {
        case .iskelet where !f.isOn && listKind == .outline: hideList()
        case .kesikler where !f.isOn && listKind == .cuts: hideList()
        case .okurGozu where !f.isOn: ed.leaveReader()
        case .sesliOkuma where !f.isOn: stopSpeech()
        case .yanki: if f.isOn { ed.applyEchoes() } else { ed.clearEchoes() }
        default: break
        }
    }

    func hideList() {
        listKind = nil
        list.hide()
    }

    // MARK: - Sesli okuma

    /// Yazı dilindeki yüklü seslerin en iyisi (premium > gelişmiş > varsayılan).
    /// Azerbaycanca ses yoksa en yakın dil olarak Türkçe ses kullanılır.
    static func yaziSesi() -> AVSpeechSynthesisVoice? {
        let diller: [(String, String)]
        switch Dil.yazi {
        case .tr: diller = [("tr", "tr-TR")]
        case .en: diller = [("en", "en-US")]
        case .az: diller = [("az", "az-AZ"), ("tr", "tr-TR")]
        }
        let hepsi = AVSpeechSynthesisVoice.speechVoices()
        for (onek, kod) in diller {
            let v = hepsi.filter { $0.language.hasPrefix(onek) }
            if let en = v.max(by: { $0.quality.rawValue < $1.quality.rawValue }) ?? AVSpeechSynthesisVoice(language: kod) {
                return en
            }
        }
        return nil
    }

    func startSpeech(_ q: [Spoken], voice v: AVSpeechSynthesisVoice) {
        stopSpeech()
        queue = q
        index = 0
        voice = v
        speaking = true
        speakNext()
    }

    func speakNext() {
        guard speaking, let ed = editor else { return }
        let ns = ed.textView.string as NSString
        // Metin o arada değiştiyse cümleyi yakınında yeniden bul; bulunamazsa atla.
        while index < queue.count {
            let it = queue[index]
            if it.range.upperBound <= ns.length, ns.substring(with: it.range) == it.orig { break }
            let lo = max(0, it.range.location - 3000), hi = min(ns.length, it.range.location + 3000)
            let f = ns.range(of: it.orig, options: .literal, range: NSRange(location: lo, length: max(0, hi - lo)))
            if f.location != NSNotFound {
                let d = f.location - it.range.location
                for j in index..<queue.count { queue[j].range.location += d }
                break
            }
            index += 1
        }
        guard index < queue.count else { finishSpeech(); return }
        let it = queue[index]
        let u = AVSpeechUtterance(string: it.say)
        u.voice = voice
        u.rate = AVSpeechUtteranceDefaultSpeechRate * 0.96
        u.postUtteranceDelay = 0.12
        utterance = u
        if let old = spokenRange { ed.fadeTint(old, from: 0.24, to: 0, duration: 0.6) }
        spokenRange = it.range
        ed.fadeTint(it.range, from: 0, to: 0.24, duration: 0.45)
        ed.glide(to: it.range, onlyIfHidden: true)
        synth.speak(u)
    }

    func finishSpeech() {
        guard speaking else { return }
        speaking = false
        if let r = spokenRange { editor?.fadeTint(r, from: 0.24, to: 0, duration: 0.8) }
        spokenRange = nil
        utterance = nil
        editor?.status.show(L("sesli okuma bitti"))
    }

    func stopSpeech() {
        guard speaking else { return }
        speaking = false
        utterance = nil
        synth.stopSpeaking(at: .immediate)
        if let r = spokenRange { editor?.fadeTint(r, from: 0.24, to: 0, duration: 0.7) }
        spokenRange = nil
    }

    func speechSynthesizer(_ s: AVSpeechSynthesizer, didFinish u: AVSpeechUtterance) {
        DispatchQueue.main.async { [self] in
            guard speaking, u === utterance else { return }
            index += 1
            speakNext()
        }
    }
}

extension EditorController {
    var reading: ReadingState {
        let r = ReadingState.shared
        if r.editor == nil { r.editor = self }
        return r
    }

    var readerActive: Bool { reading.reader }

    /// Okur Gözü'nde sütun biraz daralır.
    var textColumnWidth: CGFloat { readerActive ? Theme.columnWidth - 90 : Theme.columnWidth }

    /// Esc: önce okuma kartı, sonra sesli okuma.
    func dismissReadingCard() -> Bool {
        let r = reading
        if r.listKind != nil { r.hideList(); return true }
        if r.speaking { r.stopSpeech(); status.show(L("sesli okuma durdu")); return true }
        return false
    }

    /// Sagitta değişirken: okuma hâllerinin hepsi kapanır (geçişi show() yapar).
    func leaveReadingModes() {
        let r = reading
        r.stopSpeech()
        if r.listKind != nil { r.hideList() }
        guard r.reader, let s = current else { return }
        closeReaderNote()
        clearEchoes(fade: false)
        r.reader = false
        r.modeToken += 1
        textView.reader = false
        Theme.readerFontTitle = nil
        if r.ileriOnce { r.ileriOnce = false; toggleTypewriter() }
        // Eski yazı sönerken biçimi değişmesin; söndükten sonra gövde yazı tipine dönsün.
        Tween.after(0.4) { [weak self] in
            guard let self, !self.readerActive else { return }
            self.restyle(s.storage, range: NSRange(location: 0, length: s.storage.length))
        }
    }

    // MARK: - Yumuşak kaydırma ve geçici renk

    /// Aralığı görünür kılar: sütunun üst üçte birine doğru yavaşça kayar.
    func glide(to r: NSRange, onlyIfHidden: Bool = false) {
        guard let lm = textView.layoutManager, let tc = textView.textContainer else { return }
        let len = (textView.string as NSString).length
        let rr = NSIntersectionRange(r, NSRange(location: 0, length: len))
        guard rr.location < len || len == 0 else { return }
        let g = lm.glyphRange(forCharacterRange: rr, actualCharacterRange: nil)
        var rect = lm.boundingRect(forGlyphRange: g, in: tc)
        rect.origin.y += textView.textContainerOrigin.y
        let clip = scroll.contentView
        let visible = clip.bounds
        if onlyIfHidden, rect.minY >= visible.minY + 40, rect.maxY <= visible.maxY - 60 { return }
        let maxY = max(0, textView.frame.height - visible.height)
        let y = min(maxY, max(0, rect.minY - visible.height * 0.3))
        NSAnimationContext.runAnimationGroup({ ctx in
            ctx.duration = 0.7
            ctx.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
            clip.animator().setBoundsOrigin(NSPoint(x: visible.minX, y: y))
        }, completionHandler: { [weak self] in
            guard let self else { return }
            self.scroll.reflectScrolledClipView(self.scroll.contentView)
        })
    }

    /// Bir aralığın zeminini Theme.fresh ile yumuşakça boyar ya da söndürür.
    func fadeTint(_ r: NSRange, from a: CGFloat, to b: CGFloat, duration: Double) {
        guard let lm = textView.layoutManager else { return }
        let st = reading
        let id = (st.tintIDs[r.location] ?? 0) + 1
        st.tintIDs[r.location] = id
        let fresh = Theme.resolve(Theme.fresh, in: textView)
        func valid() -> Bool { r.upperBound <= (textView.string as NSString).length && r.length > 0 }
        Tween.run(duration, step: { t in
            guard st.tintIDs[r.location] == id, valid() else { return }
            lm.addTemporaryAttribute(.backgroundColor, value: fresh.withAlphaComponent(a + (b - a) * t), forCharacterRange: r)
        }, done: {
            guard st.tintIDs[r.location] == id else { return }
            st.tintIDs[r.location] = nil
            if b == 0, valid() { lm.removeTemporaryAttribute(.backgroundColor, forCharacterRange: r) }
        })
    }

    // MARK: - İskelet (fn+O)

    @objc func toggleOutline(_ sender: Any? = nil) {
        guard Feature.iskelet.isOn else { return }
        let r = reading
        if r.listKind == .outline { r.hideList(); return }
        let items = ReadingLogic.outline(textView.string)
        guard !items.isEmpty, let parent = card.superview else { status.show(L("iskelet için henüz paragraf yok")); return }
        let most = CGFloat(items.map(\.words).max() ?? 1)
        let total = items.reduce(0) { $0 + $1.words }
        let rows = items.map { ListCard.Row(text: $0.first, bar: CGFloat($0.words) / most) }
        card.hide()
        r.listKind = .outline
        r.list.onPick = { [weak self] i in
            guard let self, items.indices.contains(i) else { return }
            self.reading.hideList()
            let p = items[i].range
            // Daktiloda (ya da açık not varken) imleç yerinde kalır, yalnızca kayar.
            if !self.typewriter && self.reading.noteStart == nil && p.upperBound <= self.textView.string.utf16.count {
                self.textView.setSelectedRange(NSRange(location: p.location, length: 0))
                self.window?.makeFirstResponder(self.textView)
            }
            self.glide(to: p)
            let first = ReadingLogic.sentences(self.textView.string as NSString, in: p).first ?? p
            self.fadeTint(first, from: 0, to: 0.22, duration: 0.6)
            Tween.after(1.4) { self.fadeTint(first, from: 0.22, to: 0, duration: 1.4) }
        }
        r.list.show(title: L("iskelet · %d paragraf · %d kelime", items.count, total), rows: rows, in: parent)
    }

    // MARK: - Okur Gözü (fn+R)

    @objc func toggleReader(_ sender: Any? = nil) {
        guard Feature.okurGozu.isOn else { return }
        if readerActive { leaveReader() } else { enterReader() }
    }

    /// Yazarın yazı tipine karşıt bir yazı tipi: tırnaklıya tırnaksız, tırnaksıza tırnaklı.
    static func contrastingFont() -> String {
        Theme.fontKind == .serif ? "Avenir Next" : "Charter"
    }

    func enterReader() {
        guard let s = current else { return }
        let r = reading
        r.ileriOnce = typewriter
        if typewriter { toggleTypewriter() }   // İleri mod ile bir arada olmaz; çıkışta geri gelir
        r.reader = true
        r.noteStart = nil
        r.modeToken += 1
        let my = r.modeToken
        textView.reader = true
        status.show(L("okur gözü · tıkla, ⌫ ile not bırak"), for: nil)
        Tween.fade(scroll, to: 0, duration: 0.35) { [self] in
            guard reading.modeToken == my else { return }
            Theme.readerFontTitle = Self.contrastingFont()
            restyle(s.storage, range: NSRange(location: 0, length: s.storage.length))
            textView.typingAttributes = Theme.bodyAttributes
            layoutColumn(); textView.scrollRangeToVisible(textView.selectedRange())   // görünmezken yerine otursun
            applyEchoes(fade: false)
            Tween.fade(scroll, to: 1, duration: 0.7)
        }
        textView.onReaderBackspace = { [weak self] in self?.toggleReaderNote() }
    }

    func leaveReader() {
        let r = reading
        guard r.reader, let s = current else { return }
        closeReaderNote()
        r.reader = false
        r.modeToken += 1
        let my = r.modeToken
        textView.reader = false
        clearEchoes()
        status.show(L("okur gözü kapandı"))
        if r.ileriOnce { r.ileriOnce = false; toggleTypewriter() }   // akışa dön
        Tween.fade(scroll, to: 0, duration: 0.35) { [self] in
            guard reading.modeToken == my else { return }
            Theme.readerFontTitle = nil
            restyle(s.storage, range: NSRange(location: 0, length: s.storage.length))
            textView.typingAttributes = Self.attributes(textView.string as NSString, at: textView.selectedRange().location)
            layoutColumn(); textView.scrollRangeToVisible(textView.selectedRange())
            Tween.fade(scroll, to: 1, duration: 0.7)
        }
    }

    /// Okur Gözü'nde metin salt okunur; yalnızca açık notun içine yazılır.
    /// nil: karar Editor'deki olağan kurala kalır.
    func readerShouldChange(_ r: NSRange, _ str: String?) -> Bool? {
        let st = reading
        guard st.reader else { return nil }
        let delta = ((str ?? "") as NSString).length - r.length
        if internalEdit {
            // Programın kendi değişiklikleri (Claude, notlar) açık notu kaydırabilir.
            if let n = st.noteStart {
                if r.upperBound <= n { st.noteStart = n + delta; st.noteEnd += delta }
                else if r.location < st.noteEnd { st.noteEnd = max(n + 1, st.noteEnd + delta) }
            }
            return nil
        }
        if let n = st.noteStart, r.location > n, r.upperBound <= st.noteEnd,
           !(str ?? "").contains(Notes.open), !(str ?? "").contains(Notes.close) {
            st.noteEnd += delta
            return true
        }
        if Date().timeIntervalSince(st.lastBlocked) > 3 {
            st.lastBlocked = Date()
            status.show(st.noteStart == nil ? L("okur gözünde metin değişmez · ⌫ ile not bırak") : L("not açık · ⌫ ile kapat"))
        }
        return false
    }

    /// Açık not varken imleç notun içinde kalır.
    func readerSelection(_ new: NSRange) -> NSRange? {
        let st = reading
        guard st.reader, !internalEdit, let n = st.noteStart else { return nil }
        if new.length == 0, new.location > n, new.location <= st.noteEnd { return new }
        return NSRange(location: st.noteEnd, length: 0)
    }

    func readerNoteOpen(_ s: DocSession) -> Bool {
        let st = reading
        return st.reader && s === current && st.noteStart != nil
    }

    /// ⌫: tıklanan yerde not açar ya da açık notu kapatır.
    func toggleReaderNote() {
        guard let s = current else { return }
        if reading.noteStart != nil { closeReaderNote(); return }
        let ns = s.storage.string as NSString
        let sel = textView.selectedRange()
        var loc = min(ns.length, max(Self.protectedEnd(ns), sel.length > 0 ? sel.upperBound : sel.location))
        // Kapalı bir notun içindeyse onun arkasına.
        if let n = Notes.scan(ns).closed.first(where: { $0.location < loc && loc < $0.upperBound }) { loc = n.upperBound }
        func word(_ i: Int) -> Bool {
            guard i >= 0, i < ns.length, let u = UnicodeScalar(ns.character(at: i)) else { return false }
            return CharacterSet.alphanumerics.contains(u)
        }
        if word(loc - 1) && word(loc) {
            // Kelimenin ortası: kelimenin sonuna.
            while word(loc) { loc += 1 }
        } else if word(loc) && loc > 0 && ns.character(at: loc - 1) == 32 {
            // Kelime başı: not, önceki kelimenin hemen ardına.
            var i = loc
            while i > Self.protectedEnd(ns), ns.character(at: i - 1) == 32 { i -= 1 }
            if i > 0, ns.character(at: i - 1) != 10 { loc = i }
        }
        insertReaderMarker(Notes.open, at: loc)
        reading.noteStart = loc
        reading.noteEnd = loc + 1
        textView.setSelectedRange(NSRange(location: loc + 1, length: 0))
        textView.typingAttributes = Theme.noteAttributes
        status.show(L("not: yaz, ⌫ ile kapat"), for: 4)
    }

    /// Açık notu yazıldığı yerde kapatır (boşsa ⟦ geri alınır).
    func closeReaderNote() {
        let st = reading
        guard st.reader, let n = st.noteStart, let s = current else { return }
        st.noteStart = nil
        let ns = s.storage.string as NSString
        guard n < ns.length, ns.character(at: n) == Notes.openChar else { return }
        let end = min(st.noteEnd, ns.length)
        let body = ns.substring(with: NSRange(location: n + 1, length: max(0, end - n - 1)))
        if body.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            replaceInternally(NSRange(location: n, length: end - n), with: "")
            textView.setSelectedRange(NSRange(location: n, length: 0))
            status.show(L("okur gözü"))
        } else {
            insertReaderMarker(Notes.close, at: end)
            textView.setSelectedRange(NSRange(location: end + 1, length: 0))
            status.show(L("not bırakıldı · fn S ile işlenir"))
        }
        applyEchoes(fade: false)
    }

    func insertReaderMarker(_ m: String, at loc: Int) {
        replaceInternally(NSRange(location: loc, length: 0), with: m)
    }

    /// appendMarker gibi: salt okunur kilide takılmadan, geri alınabilir biçimde.
    func replaceInternally(_ r: NSRange, with str: String) {
        guard let s = current, r.upperBound <= s.storage.length else { return }
        internalEdit = true
        defer { internalEdit = false }
        guard textView.shouldChangeText(in: r, replacementString: str) else { return }
        s.storage.replaceCharacters(in: r, with: NSAttributedString(string: str, attributes: Theme.noteAttributes))
        textView.didChangeText()
    }

    // MARK: - Editörün sorusu (Okur Gözü'nde fn+I)

    func askEditor(_ s: DocSession) {
        let ns = s.storage.string as NSString
        let start = Self.protectedEnd(ns)
        var body = ReadingLogic.stripNotes(ns.substring(from: start)).trimmingCharacters(in: .whitespacesAndNewlines)
        guard !body.isEmpty else { status.show(L("okunacak bir şey yok henüz")); return }
        if body.count > 16000 { body = String(body.prefix(16000)) }
        reading.hideList()
        if let old = cachedInspiration(s, kind: "editor", context: body) {
            card.show(old); status.show(L("metin pek değişmedi, editörün son sözü")); return
        }
        flushSave(s)
        card.showThinking(L("editör okuyor…"))
        Claude.run(model: "opus", system: Claude.editorPrompt(), input: "YAZI:\n\(body)") { [weak self] result in
            guard let self else { return }
            switch result {
            case .success(let r):
                Claude.logUsage(kind: "editor", r)
                let text = r.text.trimmingCharacters(in: .whitespacesAndNewlines)
                Store.shared.log(["yazi": s.url.lastPathComponent, "editor": text], file: "ilhamlar.jsonl")
                self.rememberInspiration(s, kind: "editor", context: body, text: text)
                self.card.show(text)
            case .failure(let e):
                NSLog("Sagitta: editörün sorusu başarısız: \(e)")
                self.card.show(L("Şu an editöre ulaşamadım. Birazdan yeniden dene."))
            }
        }
    }

    // MARK: - İlham önbelleği

    /// Metin son ilhamdan beri 200 karakterden az değiştiyse son ilham.
    func cachedInspiration(_ s: DocSession, kind: String, context: String) -> String? {
        guard Feature.ilhamOnbellek.isOn,
              let e = reading.inspirations[kind + ":" + s.url.lastPathComponent],
              let old = e["baglam"], let text = e["ilham"], !text.isEmpty,
              ReadingLogic.roughChange(old, context) < 200 else { return nil }
        return text
    }

    func rememberInspiration(_ s: DocSession, kind: String, context: String, text: String) {
        guard Feature.ilhamOnbellek.isOn else { return }
        let st = reading
        st.inspirations[kind + ":" + s.url.lastPathComponent] = ["baglam": context, "ilham": text]
        if let d = try? JSONSerialization.data(withJSONObject: st.inspirations) {
            try? d.write(to: ReadingState.cacheURL, options: .atomic)
        }
    }

    // MARK: - Yankı haritası (Okur Gözü'nde)

    func applyEchoes(fade: Bool = true) {
        let st = reading
        guard st.reader, Feature.yanki.isOn, let lm = textView.layoutManager else { return }
        clearEchoes(fade: false)
        let ranges = ReadingLogic.echoes(textView.string)
        st.echoes = ranges
        guard !ranges.isEmpty else { return }
        let color = Theme.resolve(Theme.lavender, in: textView)
        let token = st.modeToken
        func paint(_ a: CGFloat) {
            guard st.reader, st.modeToken == token, st.echoes == ranges else { return }
            let len = (textView.string as NSString).length
            for r in ranges where r.upperBound <= len {
                lm.addTemporaryAttributes([.underlineStyle: NSUnderlineStyle.single.rawValue,
                                           .underlineColor: color.withAlphaComponent(a)], forCharacterRange: r)
            }
        }
        if fade { Tween.run(1.2, step: { paint(0.45 * $0) }) } else { paint(0.45) }
    }

    func clearEchoes(fade: Bool = true) {
        let st = reading
        guard let lm = textView.layoutManager, !st.echoes.isEmpty else { return }
        let ranges = st.echoes
        st.echoes = []
        let color = Theme.resolve(Theme.lavender, in: textView)
        // Metin o arada kaymış olabilir: alt çizgiyi yalnızca yankı kullandığı için hepsini sil.
        func remove() {
            let all = NSRange(location: 0, length: (textView.string as NSString).length)
            lm.removeTemporaryAttribute(.underlineStyle, forCharacterRange: all)
            lm.removeTemporaryAttribute(.underlineColor, forCharacterRange: all)
        }
        guard fade else { remove(); return }
        Tween.run(0.9, step: { t in
            guard st.echoes.isEmpty else { return }
            let len = (self.textView.string as NSString).length
            for r in ranges where r.upperBound <= len {
                lm.addTemporaryAttribute(.underlineColor, value: color.withAlphaComponent(0.45 * (1 - t)), forCharacterRange: r)
            }
        }, done: { if st.echoes.isEmpty { remove() } })
    }

    // MARK: - Sesli okuma (fn+B)

    @objc func toggleSpeech(_ sender: Any? = nil) {
        guard Feature.sesliOkuma.isOn else { return }
        let st = reading
        if st.speaking { st.stopSpeech(); status.show(L("sesli okuma durdu")); return }
        guard let voice = ReadingState.yaziSesi() else {
            status.show(L("Yazı dilinde ses yok: Sistem Ayarları → Erişilebilirlik → Sesli İçerik"), for: 6); return
        }
        let text = textView.string
        let ns = text as NSString
        var end = ns.length
        while end > 0, ReadingLogic.isSpace(ns.character(at: end - 1)) { end -= 1 }
        var from = textView.selectedRange().location
        if typewriter || from >= end { from = 0 }
        var q = ReadingLogic.speechQueue(text, from: from)
        if q.isEmpty { q = ReadingLogic.speechQueue(text, from: 0) }
        guard !q.isEmpty else { status.show(L("okunacak bir şey yok")); return }
        st.startSpeech(q.map { ReadingState.Spoken(range: $0.0, say: $0.1, orig: ns.substring(with: $0.0)) }, voice: voice)
        status.show(voice.quality == .default
                    ? L("sesli okuma · boşluk duraklatır · daha güzel bir ses için gelişmiş ses indirilebilir")
                    : L("sesli okuma · boşluk duraklatır"), for: 4)
    }

    /// Boşluk: okuma sürerken duraklat / devam ettir.
    func pauseSpeech() -> Bool {
        let st = reading
        guard st.speaking, window?.firstResponder === textView else { return false }
        if st.synth.isPaused {
            st.synth.continueSpeaking()
            status.show(L("devam"))
        } else {
            st.synth.pauseSpeaking(at: .word)
            status.show(L("duraklatıldı · boşluk devam ettirir"), for: nil)
        }
        return true
    }

    // MARK: - Kesikler defteri

    func cutsURL(_ s: DocSession) -> URL {
        Store.shared.meta.appendingPathComponent("kesikler")
            .appendingPathComponent(s.url.deletingPathExtension().lastPathComponent + ".txt")
    }

    /// Yazarın 80 karakterden uzun sildiği ya da değiştirdiği parça sessizce saklanır.
    func keepCut(_ r: NSRange) {
        guard Feature.kesikler.isOn, r.length >= 80, let s = current else { return }
        let ns = s.storage.string as NSString
        guard r.upperBound <= ns.length else { return }
        let cut = ns.substring(with: r)
        guard cut.trimmingCharacters(in: .whitespacesAndNewlines).count >= 80 else { return }
        let url = cutsURL(s)
        try? FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        let data = Data(ReadingLogic.cutEntry(cut, date: Date()).utf8)
        if let h = try? FileHandle(forWritingTo: url) {
            h.seekToEndOfFile(); h.write(data); try? h.close()
        } else {
            try? data.write(to: url, options: .atomic)
        }
    }

    @objc func showCuts(_ sender: Any? = nil) {
        guard Feature.kesikler.isOn, let s = current else { return }
        let st = reading
        if st.listKind == .cuts { st.hideList(); return }
        let cuts = ReadingLogic.parseCuts((try? String(contentsOf: cutsURL(s), encoding: .utf8)) ?? "")
        guard !cuts.isEmpty, let parent = card.superview else { status.show(L("bu yazıdan henüz kesik yok")); return }
        let rows = cuts.map { c -> ListCard.Row in
            var t = c.1.replacingOccurrences(of: "\n", with: " ¶ ")
            if t.count > 220 { t = String(t.prefix(219)) + "…" }
            return ListCard.Row(text: t, detail: c.0)
        }
        card.hide()
        st.listKind = .cuts
        st.list.onPick = { [weak self] i in
            guard cuts.indices.contains(i) else { return }
            NSPasteboard.general.clearContents()
            NSPasteboard.general.setString(cuts[i].1, forType: .string)
            self?.status.show(L("kesik panoya kopyalandı"))
        }
        st.list.show(title: L("kesikler defteri · tıklayınca panoya kopyalanır"), rows: rows, in: parent)
    }
}

// MARK: - Liste kartı (İskelet ve Kesikler)

/// İlham kartıyla aynı dilde, kaydırılabilir satırlı kart.
final class ListCard: NSView {
    struct Row {
        var text: String
        var detail: String? = nil
        var bar: CGFloat? = nil
    }

    static let width: CGFloat = 520
    var onPick: ((Int) -> Void)?
    private let header = NSTextField(labelWithString: "")
    private let scroll = NSScrollView()
    private let stack = NSStackView()
    private var heightC: NSLayoutConstraint!
    private(set) var isShown = false

    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
        layer?.cornerRadius = 18
        alphaValue = 0
        isHidden = true
        translatesAutoresizingMaskIntoConstraints = false
        header.font = Theme.uiFont
        header.textColor = Theme.faint
        header.translatesAutoresizingMaskIntoConstraints = false
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.spacing = 2
        stack.translatesAutoresizingMaskIntoConstraints = false
        let doc = FlippedView()
        doc.translatesAutoresizingMaskIntoConstraints = false
        doc.addSubview(stack)
        scroll.documentView = doc
        scroll.drawsBackground = false
        scroll.hasVerticalScroller = true
        scroll.autohidesScrollers = true
        scroll.scrollerStyle = .overlay
        scroll.translatesAutoresizingMaskIntoConstraints = false
        addSubview(header)
        addSubview(scroll)
        heightC = scroll.heightAnchor.constraint(equalToConstant: 120)
        NSLayoutConstraint.activate([
            widthAnchor.constraint(equalToConstant: Self.width),
            header.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 26),
            header.trailingAnchor.constraint(lessThanOrEqualTo: trailingAnchor, constant: -26),
            header.topAnchor.constraint(equalTo: topAnchor, constant: 16),
            scroll.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 12),
            scroll.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -12),
            scroll.topAnchor.constraint(equalTo: header.bottomAnchor, constant: 8),
            scroll.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -14),
            heightC,
            doc.leadingAnchor.constraint(equalTo: scroll.contentView.leadingAnchor),
            doc.trailingAnchor.constraint(equalTo: scroll.contentView.trailingAnchor),
            doc.topAnchor.constraint(equalTo: scroll.contentView.topAnchor),
            stack.leadingAnchor.constraint(equalTo: doc.leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: doc.trailingAnchor),
            stack.topAnchor.constraint(equalTo: doc.topAnchor),
            stack.bottomAnchor.constraint(equalTo: doc.bottomAnchor),
        ])
    }
    required init?(coder: NSCoder) { fatalError() }

    override var wantsUpdateLayer: Bool { true }
    override func updateLayer() { layer?.backgroundColor = Theme.card.cgColor }

    func show(title: String, rows: [Row], in parent: NSView) {
        if superview !== parent {
            removeFromSuperview()
            parent.addSubview(self)
            NSLayoutConstraint.activate([
                centerXAnchor.constraint(equalTo: parent.centerXAnchor),
                bottomAnchor.constraint(equalTo: parent.bottomAnchor, constant: -36),
            ])
        }
        header.stringValue = title
        stack.arrangedSubviews.forEach { $0.removeFromSuperview() }
        let textWidth = Self.width - 24 - 28
        for (i, r) in rows.enumerated() {
            let v = ListRowView(row: r, textWidth: textWidth)
            v.onPick = { [weak self] in self?.onPick?(i) }
            stack.addArrangedSubview(v)
            v.widthAnchor.constraint(equalTo: stack.widthAnchor).isActive = true
        }
        stack.layoutSubtreeIfNeeded()
        let h = stack.fittingSize.height
        heightC.constant = min(h, max(160, parent.bounds.height * 0.6))
        scroll.contentView.scroll(to: .zero)
        scroll.reflectScrolledClipView(scroll.contentView)
        needsDisplay = true
        isShown = true
        isHidden = false
        Tween.fade(self, to: 1, duration: 0.8)
    }

    func hide() {
        guard isShown else { return }
        isShown = false
        Tween.fade(self, to: 0, duration: 0.7) { [weak self] in
            guard let self, !self.isShown else { return }
            self.isHidden = true
        }
    }
}

final class FlippedView: NSView {
    override var isFlipped: Bool { true }
}

/// Kartta tek satır: metin, isteğe bağlı soluk tarih, isteğe bağlı ince uzunluk çubuğu.
final class ListRowView: NSView {
    var onPick: (() -> Void)?
    private var hover = false { didSet { needsDisplay = true } }

    init(row: ListCard.Row, textWidth: CGFloat) {
        super.init(frame: .zero)
        translatesAutoresizingMaskIntoConstraints = false
        let base = Theme.bodyFont
        let font = NSFont(descriptor: base.fontDescriptor, size: max(13, base.pointSize - 4)) ?? base
        let label = NSTextField(wrappingLabelWithString: row.text)
        label.font = font
        label.textColor = Theme.ink
        label.maximumNumberOfLines = 3
        label.lineBreakMode = .byTruncatingTail
        label.preferredMaxLayoutWidth = textWidth
        label.translatesAutoresizingMaskIntoConstraints = false
        addSubview(label)
        var top = topAnchor
        var topGap: CGFloat = 7
        if let d = row.detail {
            let dl = NSTextField(labelWithString: d)
            dl.font = Theme.uiFont
            dl.textColor = Theme.faint
            dl.translatesAutoresizingMaskIntoConstraints = false
            addSubview(dl)
            NSLayoutConstraint.activate([
                dl.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 14),
                dl.topAnchor.constraint(equalTo: topAnchor, constant: 7),
            ])
            top = dl.bottomAnchor
            topGap = 2
        }
        NSLayoutConstraint.activate([
            label.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 14),
            label.trailingAnchor.constraint(lessThanOrEqualTo: trailingAnchor, constant: -14),
            label.topAnchor.constraint(equalTo: top, constant: topGap),
        ])
        if let f = row.bar {
            let bar = SoftBar()
            addSubview(bar)
            NSLayoutConstraint.activate([
                bar.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 14),
                bar.topAnchor.constraint(equalTo: label.bottomAnchor, constant: 5),
                bar.heightAnchor.constraint(equalToConstant: 3),
                bar.widthAnchor.constraint(equalToConstant: max(6, textWidth * min(1, f))),
                bar.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -8),
            ])
        } else {
            label.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -8).isActive = true
        }
    }
    required init?(coder: NSCoder) { fatalError() }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        trackingAreas.forEach(removeTrackingArea)
        addTrackingArea(NSTrackingArea(rect: .zero, options: [.mouseEnteredAndExited, .activeInKeyWindow, .inVisibleRect],
                                       owner: self, userInfo: nil))
    }
    override func mouseEntered(with event: NSEvent) { hover = true }
    override func mouseExited(with event: NSEvent) { hover = false }
    override func hitTest(_ p: NSPoint) -> NSView? { frame.contains(p) ? self : nil }
    override func mouseDown(with event: NSEvent) { onPick?() }
    override func resetCursorRects() { addCursorRect(bounds, cursor: .pointingHand) }

    override func draw(_ dirtyRect: NSRect) {
        guard hover else { return }
        Theme.selection.setFill()
        NSBezierPath(roundedRect: bounds.insetBy(dx: 2, dy: 1), xRadius: 9, yRadius: 9).fill()
    }
}

/// İnce, yuvarlak uçlu, soluk adaçayı çubuk.
final class SoftBar: NSView {
    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
        layer?.cornerRadius = 1.5
        translatesAutoresizingMaskIntoConstraints = false
    }
    required init?(coder: NSCoder) { fatalError() }
    override var wantsUpdateLayer: Bool { true }
    override func updateLayer() { layer?.backgroundColor = Theme.resolve(Theme.fresh, in: self).withAlphaComponent(0.55).cgColor }
}
