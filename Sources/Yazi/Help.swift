import AppKit
import QuartzCore

/// Uygulama içi kılavuz ve kısayol listesi.
enum Help {
    /// "Sagitta Kılavuzu" penceresi; `section` verilirse o bölüme yumuşakça kayar.
    /// Bölüm adı Türkçe başlık olarak verilebilir (`"Klavye kısayolları"`): arayüz dilindeki
    /// karşılığına L() ile çevrilir; çevrilmiş ya da belgede geçen başlık da olduğu gibi çalışır.
    static func showGuide(section: String? = nil) { KilavuzPenceresi.shared.goster(bolum: section.map { L($0) }) }

    /// Küçük, yumuşakça belirip sönen kısayol kartı (Esc kapatır).
    static func showShortcuts() { KisayolPaneli.shared.goster() }

    /// Kılavuz dışındaki belgeler: LISANS, GIZLILIK, UCUNCU_TARAF, SURUM_NOTLARI.
    /// `baslik` Türkçe verilebilir; arayüz diline L() ile çevrilir.
    static func showDocument(_ ad: String, baslik: String) { BelgePenceresi.goster(ad, baslik: L(baslik)) }

    /// Belgelerdeki bağlantılar: yazi:GIZLILIK, yazi:kilavuz#Bölüm, yazi:kisayollar ya da web adresi.
    static func open(_ url: URL) {
        guard url.scheme == "yazi" else { NSWorkspace.shared.open(url); return }
        let yol = url.absoluteString.dropFirst("yazi:".count).removingPercentEncoding ?? ""
        let parca = yol.split(separator: "#", maxSplits: 1).map(String.init)
        switch parca.first?.uppercased() ?? "" {
        case "KILAVUZ": showGuide(section: parca.count > 1 ? parca[1] : nil)
        case "KISAYOLLAR": showShortcuts()
        case "LISANS": showDocument("LISANS", baslik: L("Lisans Sözleşmesi"))
        case "GIZLILIK": showDocument("GIZLILIK", baslik: L("Gizlilik"))
        case "UCUNCU_TARAF": showDocument("UCUNCU_TARAF", baslik: L("Üçüncü Taraf Bileşenleri"))
        case "SURUM_NOTLARI": showDocument("SURUM_NOTLARI", baslik: L("Sürüm Notları"))
        case "KURULUM": Onboarding.showSetup()
        case "TUR": Onboarding.showTutorial()
        default: break
        }
    }
}

// MARK: - Kısayol listesi (tek kaynak: kısayol kartı ve kurulum sihirbazı kullanır)

struct Kisayol {
    let tus: String
    let ne: String
    /// Kurulumdaki fn listesinde gösterilsin mi (Okur Gözü'ne özgü ikinci anlamlar gösterilmez).
    var kurulumda = true
}

enum Kisayollar {
    static let sol: [(String, [Kisayol])] = [
        (L("Yazarken"), [
            Kisayol(tus: "fn S", ne: L("Şimdi düzelt")),
            Kisayol(tus: "fn I", ne: L("İlham ver")),
            Kisayol(tus: "fn Z", ne: L("Claude'un son düzeltmesini geri al")),
            Kisayol(tus: "fn T", ne: L("Tam ekran ve Rahatsız Etme")),
            Kisayol(tus: "Esc", ne: L("Kartı kapat")),
        ]),
        (L("İleri mod ve notlar"), [
            Kisayol(tus: "fn D", ne: L("İleri mod / serbest mod")),
            Kisayol(tus: "fn M", ne: L("Müzik çal, yine fn M ile kapat")),
            Kisayol(tus: "⌫", ne: L("İleri modda not aç, yine ⌫ ile kapat")),
            Kisayol(tus: "⟦x⟧", ne: L("Son kelimeyi sil")),
            Kisayol(tus: "⟦xx⟧", ne: L("Son cümleyi sil")),
            Kisayol(tus: "⟦p⟧", ne: L("Burada yeni paragraf")),
            Kisayol(tus: "⟦?⟧", ne: L("“Buraya dön” işareti")),
        ]),
        (L("Hazır kısaltmalar"), [
            Kisayol(tus: "/sav", ne: "sallallahu aleyhi ve sellem"),
            Kisayol(tus: "/ra", ne: "radıyallahu anh"),
            Kisayol(tus: "/cc", ne: "celle celâlühû"),
            Kisayol(tus: "/as", ne: "aleyhisselam"),
        ]),
    ]

    static let sag: [(String, [Kisayol])] = [
        (L("Okurken"), [
            Kisayol(tus: "fn O", ne: L("İskelet: paragrafların ilk cümleleri")),
            Kisayol(tus: "fn R", ne: L("Okur Gözü (salt okunur)")),
            Kisayol(tus: "⌫", ne: L("Okur Gözü'nde tıkladığın yere not"), kurulumda: false),
            Kisayol(tus: "fn I", ne: L("Okur Gözü'nde editörün sorusu"), kurulumda: false),
            Kisayol(tus: "fn B", ne: L("Sesli oku, yine fn B ile durdur")),
            Kisayol(tus: L("Boşluk"), ne: L("Sesli okumayı duraklat")),
            Kisayol(tus: "fn 3", ne: L("Derin okuma: şaşı bakınca yazı derinleşir")),
        ]),
        (L("Uygulama"), [
            Kisayol(tus: "⌘ N", ne: L("Yeni yazı")),
            Kisayol(tus: "⌘ ,", ne: L("Ayarlar")),
            Kisayol(tus: "⌘ +  ⌘ −", ne: L("Yazıyı büyüt, küçült")),
            Kisayol(tus: "⌘ 0", ne: L("Gerçek boyut")),
            Kisayol(tus: "⌃ ⌘ S", ne: L("Kenar çubuğu")),
            Kisayol(tus: "⌘ F", ne: L("Bul")),
            Kisayol(tus: "⌘ ?", ne: L("Sagitta Kılavuzu")),
        ]),
    ]

    /// fn kısayolları (kurulumdaki klavye adımı için).
    static var fn: [Kisayol] {
        (sol + sag).flatMap(\.1).filter { $0.tus.hasPrefix("fn") && $0.kurulumda }
    }
}

// MARK: - Belge görünümü

/// Salt okunur, ortalanmış sütunlu belge metni; bağlantılar Help.open ile açılır.
final class BelgeMetni: NSScrollView, NSTextViewDelegate {
    let metin = NSTextView(usingTextLayoutManager: false)
    var sutun: CGFloat = 640
    var yanBosluk: CGFloat = 36
    var ustBosluk: CGFloat = 24
    private(set) var kayiyor = false

    init() {
        super.init(frame: .zero)
        translatesAutoresizingMaskIntoConstraints = false
        drawsBackground = true
        backgroundColor = Theme.paper
        hasVerticalScroller = true
        autohidesScrollers = true
        scrollerStyle = .overlay
        automaticallyAdjustsContentInsets = false
        contentInsets = NSEdgeInsetsZero
        metin.isEditable = false
        metin.isSelectable = true
        metin.drawsBackground = false
        metin.isRichText = true
        metin.isVerticallyResizable = true
        metin.isHorizontallyResizable = false
        metin.autoresizingMask = [.width]
        metin.minSize = .zero
        metin.maxSize = NSSize(width: CGFloat.greatestFiniteMagnitude, height: CGFloat.greatestFiniteMagnitude)
        metin.textContainer?.widthTracksTextView = true
        metin.selectedTextAttributes = [.backgroundColor: Theme.selection]
        metin.linkTextAttributes = [.foregroundColor: Theme.lavender, .cursor: NSCursor.pointingHand,
                                    .underlineStyle: NSUnderlineStyle.single.rawValue,
                                    .underlineColor: Theme.lavender.withAlphaComponent(0.4)]
        metin.delegate = self
        documentView = metin
    }
    required init?(coder: NSCoder) { fatalError() }

    override func tile() {
        super.tile()
        let w = contentView.bounds.width
        let side = max(yanBosluk, (w - sutun) / 2)
        let inset = NSSize(width: side, height: ustBosluk)
        if metin.textContainerInset != inset { metin.textContainerInset = inset }
    }

    func yukle(_ s: NSAttributedString) {
        metin.textStorage?.setAttributedString(s)
        contentView.scroll(to: .zero)
        reflectScrolledClipView(contentView)
    }

    func renkleriYenile() {
        backgroundColor = Theme.paper
        metin.selectedTextAttributes = [.backgroundColor: Theme.selection]
        metin.needsDisplay = true
    }

    /// Bir konuma yumuşakça kayar; istenirse aralığı bir an vurgular.
    func kaydir(to loc: Int, vurgu: NSRange? = nil, bitti: (() -> Void)? = nil) {
        guard let lm = metin.layoutManager, let tc = metin.textContainer else { return }
        lm.ensureLayout(for: tc)
        let len = (metin.string as NSString).length
        let r = NSRange(location: min(loc, max(0, len - 1)), length: len > 0 ? 1 : 0)
        let g = lm.glyphRange(forCharacterRange: r, actualCharacterRange: nil)
        let rect = lm.boundingRect(forGlyphRange: g, in: tc)
        let y = rect.minY + metin.textContainerOrigin.y - 18
        let maxY = max(0, metin.frame.height - contentView.bounds.height)
        let hedef = min(maxY, max(0, y))
        kayiyor = true
        NSAnimationContext.runAnimationGroup({ ctx in
            ctx.duration = 0.65
            ctx.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
            contentView.animator().setBoundsOrigin(NSPoint(x: 0, y: hedef))
        }, completionHandler: { [weak self] in
            guard let self else { return }
            self.reflectScrolledClipView(self.contentView)
            self.kayiyor = false
            if let vurgu { self.parlat(vurgu) }
            bitti?()
        })
    }

    /// Aralığın zemini lavanta ile belirip yavaşça söner.
    func parlat(_ r: NSRange) {
        guard let lm = metin.layoutManager, r.upperBound <= (metin.string as NSString).length else { return }
        let lav = Theme.resolve(Theme.lavender, in: metin)
        Tween.run(0.4, step: { t in
            lm.addTemporaryAttribute(.backgroundColor, value: lav.withAlphaComponent(0.3 * t), forCharacterRange: r)
        }, done: {
            Tween.after(0.9) {
                Tween.run(1.2, step: { t in
                    lm.addTemporaryAttribute(.backgroundColor, value: lav.withAlphaComponent(0.3 * (1 - t)), forCharacterRange: r)
                }, done: { lm.removeTemporaryAttribute(.backgroundColor, forCharacterRange: r) })
            }
        })
    }

    /// Görünen alanın üstündeki karakter.
    var ustKarakter: Int {
        guard let lm = metin.layoutManager, let tc = metin.textContainer else { return 0 }
        let p = NSPoint(x: 10, y: contentView.bounds.minY + 60 - metin.textContainerOrigin.y)
        let g = lm.glyphIndex(for: p, in: tc)
        return lm.characterIndexForGlyph(at: g)
    }

    func textView(_ textView: NSTextView, clickedOnLink link: Any, at charIndex: Int) -> Bool {
        if let u = link as? URL { Help.open(u); return true }
        if let s = link as? String, let u = URL(string: s) { Help.open(u); return true }
        return false
    }
}

// MARK: - Kılavuz penceresi

final class KilavuzPenceresi: NSObject, NSTableViewDataSource, NSTableViewDelegate, NSSearchFieldDelegate {
    static let shared = KilavuzPenceresi()

    private var pencere: PastelPencere?
    private let belge = BelgeMetni()
    private let tablo = NSTableView()
    private let arama = NSSearchField()
    private var bolumler: [BelgeBolumu] = []
    private var gorunen: [BelgeBolumu] = []
    private var ciziliImza = ""
    private var programla = false
    private var vurgular: [NSRange] = []

    func goster(bolum: String?) {
        if pencere == nil { kur() }
        guard let w = pencere else { return }
        let imza = Theme.themeName + "|" + Theme.fontTitle
        if imza != ciziliImza {
            yukle()
            ciziliImza = imza
            Pastel.temayaUydur(w)
            belge.renkleriYenile()
        }
        w.belir()
        if let bolum { Tween.after(0.08) { self.git(bolum) } }
    }

    private func kur() {
        let w = PastelPencere(boyut: NSSize(width: 940, height: 700), baslik: L("Sagitta Kılavuzu"), boyutlanir: true)
        w.minSize = NSSize(width: 680, height: 460)
        w.setFrameAutosaveName("YaziKilavuz")
        let kok = PaperView(color: Theme.paper)
        let yan = PaperView(color: Theme.sidebar)
        yan.translatesAutoresizingMaskIntoConstraints = false

        arama.placeholderString = L("Kılavuzda ara")
        arama.font = Pastel.ui(13)
        arama.delegate = self
        arama.focusRingType = .none
        arama.translatesAutoresizingMaskIntoConstraints = false

        tablo.addTableColumn(NSTableColumn(identifier: .init("bolum")))
        tablo.headerView = nil
        tablo.backgroundColor = .clear
        tablo.rowHeight = 32
        tablo.intercellSpacing = NSSize(width: 0, height: 2)
        tablo.style = .plain
        tablo.focusRingType = .none
        tablo.dataSource = self
        tablo.delegate = self
        let tabloKaydir = NSScrollView()
        tabloKaydir.documentView = tablo
        tabloKaydir.drawsBackground = false
        tabloKaydir.hasVerticalScroller = true
        tabloKaydir.autohidesScrollers = true
        tabloKaydir.scrollerStyle = .overlay
        tabloKaydir.translatesAutoresizingMaskIntoConstraints = false

        let kisayol = PastelDugme(L("Kısayol kartı"), tur: .sessiz) { Help.showShortcuts() }
        let tur = PastelDugme(L("Tanıtım turu"), tur: .sessiz) { Onboarding.showTutorial() }

        yan.addSubview(arama)
        yan.addSubview(tabloKaydir)
        yan.addSubview(kisayol)
        yan.addSubview(tur)
        kok.addSubview(yan)
        kok.addSubview(belge)
        belge.ustBosluk = 34
        NSLayoutConstraint.activate([
            yan.leadingAnchor.constraint(equalTo: kok.leadingAnchor),
            yan.topAnchor.constraint(equalTo: kok.topAnchor),
            yan.bottomAnchor.constraint(equalTo: kok.bottomAnchor),
            yan.widthAnchor.constraint(equalToConstant: 240),
            arama.topAnchor.constraint(equalTo: yan.topAnchor, constant: 46),
            arama.leadingAnchor.constraint(equalTo: yan.leadingAnchor, constant: 16),
            arama.trailingAnchor.constraint(equalTo: yan.trailingAnchor, constant: -16),
            tabloKaydir.topAnchor.constraint(equalTo: arama.bottomAnchor, constant: 14),
            tabloKaydir.leadingAnchor.constraint(equalTo: yan.leadingAnchor),
            tabloKaydir.trailingAnchor.constraint(equalTo: yan.trailingAnchor),
            tabloKaydir.bottomAnchor.constraint(equalTo: kisayol.topAnchor, constant: -8),
            kisayol.leadingAnchor.constraint(equalTo: yan.leadingAnchor, constant: 14),
            kisayol.bottomAnchor.constraint(equalTo: yan.bottomAnchor, constant: -14),
            tur.leadingAnchor.constraint(equalTo: kisayol.trailingAnchor, constant: 4),
            tur.centerYAnchor.constraint(equalTo: kisayol.centerYAnchor),
            belge.leadingAnchor.constraint(equalTo: yan.trailingAnchor),
            belge.trailingAnchor.constraint(equalTo: kok.trailingAnchor),
            belge.topAnchor.constraint(equalTo: kok.topAnchor, constant: 28),
            belge.bottomAnchor.constraint(equalTo: kok.bottomAnchor),
        ])
        w.contentView = kok
        belge.contentView.postsBoundsChangedNotifications = true
        NotificationCenter.default.addObserver(self, selector: #selector(kaydirildi),
                                               name: NSView.boundsDidChangeNotification, object: belge.contentView)
        pencere = w
    }

    private func yukle() {
        let kaynak = Belgeler.oku("KILAVUZ") ?? "# " + L("Sagitta Kılavuzu") + "\n\n" + L("Kılavuz dosyası bulunamadı. Uygulamayı yeniden kurmayı dene.")
        let (metin, b) = MarkdownCizer.ciz(kaynak, govde: 15)
        belge.yukle(metin)
        bolumler = b
        vurgular = []
        filtrele()
    }

    // MARK: Arama

    private func filtrele() {
        let q = arama.stringValue.trimmingCharacters(in: .whitespaces)
        let s = Pastel.sade(q)
        gorunen = s.isEmpty ? bolumler : bolumler.filter { Pastel.sade($0.baslik).contains(s) || $0.sade.contains(s) }
        programla = true
        tablo.reloadData()
        programla = false
        vurgula(q)
        kaydirildi()
    }

    /// Aranan kelimenin geçtiği yerlerin zemini hafifçe lavanta olur.
    private func vurgula(_ q: String) {
        guard let lm = belge.metin.layoutManager else { return }
        let ns = belge.metin.string as NSString
        for r in vurgular where r.upperBound <= ns.length { lm.removeTemporaryAttribute(.backgroundColor, forCharacterRange: r) }
        vurgular = []
        guard q.count >= 2 else { return }
        let lav = Theme.resolve(Theme.lavender, in: belge.metin).withAlphaComponent(0.22)
        var from = 0
        while from < ns.length, vurgular.count < 400 {
            let r = ns.range(of: q, options: [.caseInsensitive, .diacriticInsensitive],
                             range: NSRange(location: from, length: ns.length - from), locale: Dil.arayuz.locale)
            guard r.location != NSNotFound, r.length > 0 else { break }
            vurgular.append(r)
            lm.addTemporaryAttribute(.backgroundColor, value: lav, forCharacterRange: r)
            from = r.upperBound
        }
    }

    func controlTextDidChange(_ obj: Notification) { filtrele() }

    func control(_ control: NSControl, textView: NSTextView, doCommandBy sel: Selector) -> Bool {
        if sel == #selector(NSResponder.insertNewline(_:)) {
            // Enter: ilk eşleşmeye git.
            if let ilk = vurgular.first { belge.kaydir(to: ilk.location, vurgu: ilk) }
            else if let b = gorunen.first { belge.kaydir(to: b.konum) }
            return true
        }
        if sel == #selector(NSResponder.moveDown(_:)), !gorunen.isEmpty {
            pencere?.makeFirstResponder(tablo)
            tablo.selectRowIndexes([0], byExtendingSelection: false)
            return true
        }
        if sel == #selector(NSResponder.cancelOperation(_:)), !arama.stringValue.isEmpty {
            arama.stringValue = ""
            filtrele()
            return true
        }
        return false
    }

    /// Bir bölüme git (başlık adıyla; büyük/küçük harf ve Türkçe harf farkı gözetilmez).
    /// `ad` arayüz dilindeki başlıktır (Help.showGuide L() ile çevirir); bulunamazsa
    /// Türkçe anahtar sayılıp çevirisi de denenir.
    func git(_ ad: String) {
        guard let b = bul(ad) ?? bul(L(ad)) else { return }
        if !gorunen.contains(where: { $0.konum == b.konum }) { arama.stringValue = ""; filtrele() }
        if let i = gorunen.firstIndex(where: { $0.konum == b.konum }) {
            programla = true
            tablo.selectRowIndexes([i], byExtendingSelection: false)
            tablo.scrollRowToVisible(i)
            programla = false
        }
        belge.kaydir(to: b.konum, vurgu: NSRange(location: b.konum, length: (b.baslik as NSString).length))
    }

    private func bul(_ ad: String) -> BelgeBolumu? {
        let s = Pastel.sade(ad)
        guard !s.isEmpty else { return nil }
        return bolumler.first { Pastel.sade($0.baslik) == s }
            ?? bolumler.first { Pastel.sade($0.baslik).contains(s) }
            ?? bolumler.first { s.contains(Pastel.sade($0.baslik)) }
    }

    /// Metin kaydıkça kenar çubuğunda o anki bölüm seçili olsun.
    @objc private func kaydirildi() {
        guard !belge.kayiyor, !bolumler.isEmpty else { return }
        let ust = belge.ustKarakter
        guard let b = bolumler.last(where: { $0.konum <= ust }) ?? bolumler.first,
              let i = gorunen.firstIndex(where: { $0.konum == b.konum }) else { return }
        guard tablo.selectedRow != i else { return }
        programla = true
        tablo.selectRowIndexes([i], byExtendingSelection: false)
        tablo.scrollRowToVisible(i)
        programla = false
    }

    // MARK: Kenar çubuğu

    func numberOfRows(in tableView: NSTableView) -> Int { gorunen.count }

    func tableView(_ tableView: NSTableView, rowViewForRow row: Int) -> NSTableRowView? { PastelRowView() }

    func tableView(_ tableView: NSTableView, viewFor tableColumn: NSTableColumn?, row: Int) -> NSView? {
        let cell = NSTableCellView()
        let l = NSTextField(labelWithString: gorunen[row].baslik)
        l.font = Pastel.font(14)
        l.textColor = Theme.ink
        l.lineBreakMode = .byTruncatingTail
        l.translatesAutoresizingMaskIntoConstraints = false
        cell.addSubview(l)
        NSLayoutConstraint.activate([
            l.leadingAnchor.constraint(equalTo: cell.leadingAnchor, constant: 22),
            l.trailingAnchor.constraint(equalTo: cell.trailingAnchor, constant: -14),
            l.centerYAnchor.constraint(equalTo: cell.centerYAnchor),
        ])
        return cell
    }

    func tableViewSelectionDidChange(_ n: Notification) {
        guard !programla else { return }
        let r = tablo.selectedRow
        guard gorunen.indices.contains(r) else { return }
        let b = gorunen[r]
        // Arama varsa bölümdeki ilk eşleşmeye, yoksa başlığa.
        if let m = vurgular.first(where: { NSLocationInRange($0.location, b.aralik) }) {
            belge.kaydir(to: max(b.konum, m.location - 120), vurgu: m)
        } else {
            belge.kaydir(to: b.konum)
        }
    }
}

// MARK: - Tek belge penceresi (lisans, gizlilik…)

enum BelgePenceresi {
    private static var acik: [String: PastelPencere] = [:]

    static func goster(_ ad: String, baslik: String) {
        if let w = acik[ad] { Pastel.temayaUydur(w); w.belir(); return }
        let w = PastelPencere(boyut: NSSize(width: 720, height: 720), baslik: baslik, boyutlanir: true)
        w.minSize = NSSize(width: 480, height: 400)
        let kok = PaperView(color: Theme.paper)
        let belge = BelgeMetni()
        belge.sutun = 600
        belge.ustBosluk = 30
        kok.addSubview(belge)
        NSLayoutConstraint.activate([
            belge.leadingAnchor.constraint(equalTo: kok.leadingAnchor),
            belge.trailingAnchor.constraint(equalTo: kok.trailingAnchor),
            belge.topAnchor.constraint(equalTo: kok.topAnchor, constant: 28),
            belge.bottomAnchor.constraint(equalTo: kok.bottomAnchor),
        ])
        w.contentView = kok
        let kaynak = Belgeler.oku(ad) ?? "# \(baslik)\n\n" + L("Bu belge bulunamadı. Uygulamayı yeniden kurmayı dene.")
        belge.yukle(MarkdownCizer.ciz(kaynak, govde: 14.5).0)
        acik[ad] = w
        w.belir()
    }
}

// MARK: - Kısayol kartı

/// Kenarsız, yuvarlak köşeli, odaklanabilen küçük panel.
final class SessizPanel: NSPanel {
    var escte: (() -> Void)?
    override var canBecomeKey: Bool { true }
    override func cancelOperation(_ sender: Any?) { escte?() }
}

final class KisayolPaneli: NSObject, NSWindowDelegate {
    static let shared = KisayolPaneli()
    private var panel: SessizPanel?
    private var kapaniyor = false

    func goster() {
        if let p = panel, p.isVisible, !kapaniyor { kapat(); return }
        panel?.orderOut(nil)
        let p = SessizPanel(contentRect: NSRect(x: 0, y: 0, width: 600, height: 400), styleMask: [.borderless],
                            backing: .buffered, defer: false)
        p.isOpaque = false
        p.backgroundColor = .clear
        p.hasShadow = true
        p.level = .floating
        p.isReleasedWhenClosed = false
        p.appearance = Theme.windowAppearance
        p.isMovableByWindowBackground = true
        p.delegate = self
        p.escte = { [weak self] in self?.kapat() }

        let kok = NSView()
        let kart = PastelKutu(renk: Theme.card, kose: 22)
        kok.addSubview(kart)
        let icerik = icerikYap()
        kart.icine(icerik, bosluk: 30)
        NSLayoutConstraint.activate([
            kart.leadingAnchor.constraint(equalTo: kok.leadingAnchor),
            kart.trailingAnchor.constraint(equalTo: kok.trailingAnchor),
            kart.topAnchor.constraint(equalTo: kok.topAnchor),
            kart.bottomAnchor.constraint(equalTo: kok.bottomAnchor),
        ])
        p.contentView = kok
        kok.layoutSubtreeIfNeeded()
        let boy = kart.fittingSize
        let ref = NSApp.keyWindow?.frame ?? NSApp.mainWindow?.frame ?? NSScreen.main?.visibleFrame ?? .zero
        p.setFrame(NSRect(x: ref.midX - boy.width / 2, y: ref.midY - boy.height / 2 + 20,
                          width: boy.width, height: boy.height), display: true)
        panel = p
        kapaniyor = false
        p.alphaValue = 0
        p.makeKeyAndOrderFront(nil)
        NSAnimationContext.runAnimationGroup { ctx in
            ctx.duration = 0.35
            ctx.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
            p.animator().alphaValue = 1
        }
    }

    func kapat() {
        guard let p = panel, !kapaniyor else { return }
        kapaniyor = true
        NSAnimationContext.runAnimationGroup({ ctx in
            ctx.duration = 0.3
            ctx.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
            p.animator().alphaValue = 0
        }, completionHandler: { [weak self] in
            p.orderOut(nil)
            if self?.panel === p { self?.panel = nil }
            self?.kapaniyor = false
        })
    }

    /// Başka bir yere tıklanınca kart söner.
    func windowDidResignKey(_ n: Notification) { kapat() }

    private func icerikYap() -> NSView {
        let baslik = Pastel.etiket(L("Klavye kısayolları"), font: Pastel.font(21))
        let alt = Pastel.etiket(L("fn tuşunu basılı tut, harfe bas. Notlar İleri modda ⌫ ile açılıp kapanır."),
                                font: Pastel.ui(12), color: Theme.faint)
        let sol = Pastel.yigin(Kisayollar.sol.map(grup), spacing: 18)
        let sag = Pastel.yigin(Kisayollar.sag.map(grup), spacing: 18)
        let sutunlar = NSStackView(views: [sol, sag])
        sutunlar.orientation = .horizontal
        sutunlar.alignment = .top
        sutunlar.spacing = 40
        sutunlar.translatesAutoresizingMaskIntoConstraints = false
        let esc = Pastel.etiket(L("Esc ile kapanır"), font: Pastel.ui(11.5), color: Theme.faint)
        let kilavuz = PastelDugme(L("Kılavuzu aç"), tur: .sessiz) { [weak self] in
            self?.kapat()
            Help.showGuide(section: L("Klavye kısayolları"))
        }
        let bosluk = NSView()
        bosluk.setContentHuggingPriority(.init(1), for: .horizontal)
        let alt2 = Pastel.sira([esc, bosluk, kilavuz])
        let y = Pastel.yigin([baslik, alt, sutunlar, alt2], spacing: 12)
        y.setCustomSpacing(22, after: alt)
        y.setCustomSpacing(20, after: sutunlar)
        alt2.widthAnchor.constraint(equalTo: sutunlar.widthAnchor).isActive = true
        return y
    }

    private func grup(_ g: (String, [Kisayol])) -> NSView {
        let h = Pastel.etiket(g.0.uppercased(with: Dil.arayuz.locale), font: Pastel.ui(10.5, medium: true), color: Theme.faint)
        h.attributedStringValue = NSAttributedString(string: h.stringValue, attributes: [
            .font: Pastel.ui(10.5, medium: true), .foregroundColor: Theme.faint, .kern: 1.2])
        var satirlar: [NSView] = [h]
        for k in g.1 { satirlar.append(KisayolPaneli.satir(k)) }
        let y = Pastel.yigin(satirlar, spacing: 6)
        y.setCustomSpacing(9, after: h)
        return y
    }

    /// Tuş kapağı + açıklama.
    static func satir(_ k: Kisayol, kapakGenisligi: CGFloat = 92) -> NSView {
        let kapak = PastelKutu(renk: Theme.paper, kose: 7)
        let t = NSTextField(labelWithString: k.tus)
        t.font = Pastel.ui(12, medium: true)
        t.textColor = Theme.ink
        kapak.icine(t, bosluk: 8)
        let yer = NSView()
        yer.translatesAutoresizingMaskIntoConstraints = false
        yer.addSubview(kapak)
        NSLayoutConstraint.activate([
            yer.widthAnchor.constraint(equalToConstant: kapakGenisligi),
            kapak.leadingAnchor.constraint(equalTo: yer.leadingAnchor),
            kapak.topAnchor.constraint(equalTo: yer.topAnchor),
            kapak.bottomAnchor.constraint(equalTo: yer.bottomAnchor),
            kapak.trailingAnchor.constraint(lessThanOrEqualTo: yer.trailingAnchor),
        ])
        let ne = NSTextField(labelWithString: k.ne)
        ne.font = Pastel.font(13.5)
        ne.textColor = Theme.ink
        return Pastel.sira([yer, ne], spacing: 8)
    }
}
