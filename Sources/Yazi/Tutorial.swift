import AppKit
import QuartzCore

/// Tanıtım turu: editörün üstünde, ilham kartı gibi yumuşak bir rehber kartı. Her adımda
/// yazarın gerçekten yapmasını bekler (durumu yoklayarak; fn S / I / Z için Editor.swift'te
/// tek satırlık bildirimler var). Tur ayrı bir deneme yazısında olur: gerçek yazılara dokunmaz,
/// fn Z ile öğrenilen dokunma çiftleri tur bitince silinir, sonunda deneme yazısı da silinebilir.
final class TanitimTuru: NSObject {
    static let shared = TanitimTuru()

    enum Olay { case fnS, fnI, fnZ }

    /// Editor.swift'ten çağrılır; tur kapalıyken hiçbir şey yapmaz.
    static func bildir(_ o: Olay) {
        guard shared.aktif else { return }
        shared.olaylar[o] = Date()
        shared.yokla()
    }

    struct Adim {
        let baslik: String
        let metin: String
        /// Beklerken gösterilen soluk satır; duruma göre değişebilir.
        var ipucu: (TanitimTuru) -> String = { _ in L("bekliyorum…") }
        /// Tamamlandı mı? (0,3 sn'de bir yoklanır.) nil: kendiliğinden tamamlanmaz.
        var kosul: ((TanitimTuru) -> Bool)?
        /// Tamamlanınca gösterilen satır.
        var tamam: (TanitimTuru) -> String = { _ in L("güzel") }
        /// Tamamlandıktan sonra bir sonraki adıma geçmeden önce bekleme.
        var bekle: Double = 2.2
        /// İsteğe bağlı eylem düğmesi.
        var eylem: (String, (TanitimTuru) -> Void)?
    }

    private(set) var aktif = false
    private weak var editor: EditorController?
    private var url: URL?
    private var oncekiURL: URL?
    private var daktiloOnce = false
    private var dokunmaOnce: [TouchPair] = []
    private var olaylar: [Olay: Date] = [:]
    private var ayarlarGoruldu = false
    private var adimlar: [Adim] = []
    private var sira = 0
    private var adimBasi = Date()
    private var bitti = false
    private var zamanlayici: Timer?
    private var izleyici: Any?
    private let kart = TurKarti()

    static var denemeBasligi: String { L("Sagitta'ya Hoş Geldin") }
    static var tohum: String {
        denemeBasligi + "\n\n"
            + L("Bu sayfa tanıtım turu için açıldı. Burada ne yazarsan yaz, gerçek yazılarına dokunmaz.") + "\n\n"
            + L("Burada geriye bakmak yok; yazı yalnızca ileri akar. Sagitta senin yerine yazmaz: sen yürürken arkanı toparlar, istersen bir soru sorar, sonra kenara çekilir.")
            + "\n\n"
    }

    /// İkinci adımın bilerek hatalı yazılmış cümlesi. Arayüz değil yazı dilindedir: Claude onu
    /// yazı dilinin kurallarıyla düzeltir. Özel harf içermez ki her klavyeden yazılabilsin.
    static var hataliCumle: String {
        switch Dil.yazi {
        case .tr: return "Bugun cok guzel bir gun."
        case .en: return "Teh weathr is beutiful todya."
        case .az: return "Bu gun cox gozel bir gundur."
        }
    }

    /// Yazar hatalı cümleyi yazdı mı? (Büyük/küçük harf ve aksan fark etmez.)
    static func hataliYazildi(_ metin: String) -> Bool {
        let hedef = EditorController.fold(String(hataliCumle.dropLast()))
        return EditorController.fold(metin).contains(hedef)
    }

    /// Düzeltmeden sonra cümlenin doğru hâli metinde mi?
    static func duzeldi(_ metin: String) -> Bool {
        let m = metin.lowercased()
        switch Dil.yazi {
        case .tr: return m.contains("güzel")
        case .en: return m.contains("weather") || m.contains("beautiful")
        case .az: return m.contains("gözəl")
        }
    }

    // MARK: Başlat / bitir

    func baslat() {
        guard let ed = Onboarding.editor else { return }
        ed.window?.makeKeyAndOrderFront(nil)
        if aktif { return }
        KurulumPenceresi.shared.kapat()
        ed.endThreshold()
        ed.card.hide()
        if ed.readerActive { ed.leaveReader() }
        daktiloOnce = ed.typewriter
        if !ed.typewriter { ed.toggleTypewriter() }   // tur İleri modda başlar
        editor = ed
        oncekiURL = ed.current?.url
        dokunmaOnce = Touch.all
        olaylar = [:]
        ayarlarGoruldu = false

        // Deneme yazısı: bismillah + kısa bir karşılama; "son bakılan hâl" bu metin olur.
        let u = Store.shared.newDocument()
        Store.shared.write((Paket.dini.isOn ? Theme.bismillah + "\n" : "") + Self.tohum, to: u)
        url = u
        ed.sidebar.reload(selecting: u)
        ed.switchTo(u)

        aktif = true
        adimlar = Self.adimlarKur()
        sira = 0
        izleyici = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] e in self?.tus(e) ?? e }
        zamanlayici = Timer.scheduledTimer(withTimeInterval: 0.3, repeats: true) { [weak self] _ in self?.yokla() }
        Tween.after(0.9) { [weak self] in
            guard let self, self.aktif, let host = ed.card.superview else { return }
            self.kart.yerlestir(in: host)
            self.kart.onAtla = { [weak self] in self?.sonraki() }
            self.kart.onBitir = { [weak self] in self?.sonaGit() }
            self.adimiGoster()
            ed.placeCursorAtEnd()
        }
    }

    /// Turu kapatır; deneme yazısı istenirse silinir.
    private func kapat(sil: Bool) {
        guard aktif else { return }
        aktif = false
        zamanlayici?.invalidate()
        zamanlayici = nil
        if let m = izleyici { NSEvent.removeMonitor(m) }
        izleyici = nil
        kart.gizle()
        dokunmayiTemizle()
        guard let ed = editor else { return }
        ReadingState.shared.stopSpeech()
        if ReadingState.shared.listKind != nil { ReadingState.shared.hideList() }
        if ed.readerActive { ed.leaveReader() }
        if ed.typewriter != daktiloOnce { ed.toggleTypewriter() }
        if sil { denemeyiSil() }
        Store.shared.commit()
    }

    /// Tur sırasında fn Z ile öğrenilen çiftler yazarın gerçek sözlüğünde kalmasın.
    private func dokunmayiTemizle() {
        for i in Touch.all.indices.reversed() where !dokunmaOnce.contains(Touch.all[i]) {
            Touch.remove(at: i)
        }
    }

    private func denemeyiSil() {
        guard let ed = editor, let u = url else { return }
        let s = ed.sessions[u]
        // Düzeltme turu artık bu yazıya bakmasın, bekleyen kayıt da yazılmasın.
        s?.busy = true
        s?.saveWork?.cancel()
        if ed.current?.url == u {
            let fm = FileManager.default
            let hedef = oncekiURL.flatMap { fm.fileExists(atPath: $0.path) && $0 != u ? $0 : nil }
                ?? Store.shared.list().first { $0 != u }
            if let hedef { ed.switchTo(hedef) } else { ed.newDocument(nil) }
        }
        ed.sessions[u] = nil
        Tween.after(0.5) {
            let fm = FileManager.default
            let ad = u.lastPathComponent
            try? fm.removeItem(at: u)
            try? fm.removeItem(at: Store.shared.meta.appendingPathComponent("baselines").appendingPathComponent(ad))
            try? fm.removeItem(at: Store.shared.meta.appendingPathComponent("kesikler")
                .appendingPathComponent(u.deletingPathExtension().lastPathComponent + ".txt"))
            ed.sidebar.reload(selecting: ed.current?.url)
            Store.shared.commit()
            ed.status.show(L("deneme yazısı silindi"))
        }
        url = nil
    }

    // MARK: Adımlar

    private var oturum: DocSession? { url.flatMap { editor?.sessions[$0] } }
    private var denemede: Bool { editor?.current?.url == url && url != nil }
    private var metin: String { oturum?.storage.string ?? "" }

    private func basildi(_ o: Olay) -> Date? {
        guard let d = olaylar[o], d >= adimBasi else { return nil }
        return d
    }

    private static func adimlarKur() -> [Adim] {
        var a: [Adim] = []
        a.append(Adim(
            baslik: L("Tanıtım turu"),
            metin: L("Burada geriye bakmak yok. Sagitta, hayat gibi, yalnızca ileri akar: hatalar o an değil, sonra düzelir; sen akışta kalırsın, arkanı sessizce toparlayan biri var. Turu senin için açtığım deneme yazısında yapacağız: “%@”. Gerçek yazılarına dokunmaz. Atla ile geçebilir, Esc ile bitirebilirsin.", denemeBasligi),
            ipucu: { _ in L("hazır olunca") },
            eylem: (L("Başlayalım"), { $0.sonraki() })))

        a.append(Adim(
            baslik: L("Geriye bakma"),
            metin: L("İleri moddasın: imleç hep sonda, silmek yok. Hatalarından korkma, durup düzeltme. Şu cümleyi hatalarıyla, olduğu gibi yaz:\n\n%@", hataliCumle),
            ipucu: { _ in L("yazmanı bekliyorum…") },
            kosul: { t in hataliYazildi(t.metin) },
            tamam: { _ in L("akışta kaldın. Hatalar arkada kaldı; onlar senin işin değil.") },
            bekle: 1.4))

        a.append(Adim(
            baslik: L("Arkanı toparlayan biri"),
            metin: L("Sen ileri yazarken Claude arkanda yürür: birkaç dakikada bir yeni yazdığına bakar, yanlış harfler söner, doğrusu adaçayı renginde belirip mürekkebe döner. Beklemek istemezsen fn tuşunu basılı tut ve S'ye bas."),
            ipucu: { t in
                guard t.basildi(.fnS) != nil else { return L("fn S bekleniyor…") }
                if let s = t.oturum, s.busy, let d = t.basildi(.fnS), Date().timeIntervalSince(d) > 60 {
                    return L("yanıt gecikiyor; Atla ile geçebilirsin")
                }
                return L("düzeltiliyor… izle")
            },
            kosul: { t in
                guard let d = t.basildi(.fnS) else { return false }
                if Claude.executable == nil { return true }
                guard let s = t.oturum, Date().timeIntervalSince(d) > 0.6 else { return false }
                return !s.busy && s.baseline == s.storage.string
            },
            tamam: { t in
                if Claude.executable == nil { return L("Claude Code bağlı değil; düzeltme şimdilik çalışmıyor. Kurulum Sihirbazı'ndan bağlayabilirsin.") }
                return duzeldi(t.metin) ? L("işte: harfler yerine geldi.") : L("bu kez değişiklik olmadı; Claude'a ulaşılamamış olabilir.")
            },
            bekle: 3.6))

        a.append(Adim(
            baslik: L("fn Z · geri al"),
            metin: L("Bir düzeltmeyi beğenmezsen fn Z, Claude'un son düzeltmesini geri alır (⌘Z'ye dokunmaz). Sagitta bunu öğrenir ve aynı düzeltmeyi bir daha yapmaz. Dene: fn Z."),
            ipucu: { t in t.basildi(.fnZ) == nil ? L("fn Z bekleniyor…") : L("geri alınıyor…") },
            kosul: { t in t.basildi(.fnZ).map { Date().timeIntervalSince($0) > 1.4 } ?? false },
            tamam: { _ in L("geri alındı. Turdaki bu deneme sözlüğüne yazılmaz.") },
            bekle: 2.6))

        a.append(Adim(
            baslik: L("⌫ geri götürmez"),
            metin: L("Bir şeyi değiştirmek istersen geri dönmezsin: ⌫ bir not açar, not da ileride işlenir. Bir kelime daha yaz, sonra ⌫, içine x yaz, yine ⌫. ⟦x⟧ son kelimeyi siler; ⟦xx⟧ son cümleyi, ⟦p⟧ paragrafı. “mavi yerine lacivert” gibi notları Claude anlar."),
            ipucu: { t in
                Notes.scan(t.metin as NSString).open != nil ? L("notu yaz, ⌫ ile kapat") : L("⌫ ile bir not aç")
            },
            kosul: { t in t.editor?.typewriter == true && !Notes.scan(t.metin as NSString).closed.isEmpty },
            tamam: { _ in L("not bıraktın ve yoluna devam ettin.") },
            bekle: 1.4))

        a.append(Adim(
            baslik: L("Not da arkada hallolur"),
            metin: L("Notlar da düzeltmelerle birlikte, sen yazmaya devam ederken işlenir. Şimdi görmek için fn S. Bir not “kural: …” diye başlarsa kalıcı bir kural olur."),
            ipucu: { t in t.basildi(.fnS) == nil ? L("fn S bekleniyor…") : L("işleniyor…") },
            kosul: { t in
                guard t.basildi(.fnS) != nil, let s = t.oturum, !s.busy else { return false }
                return Notes.scan(t.metin as NSString).closed.isEmpty
            },
            tamam: { _ in L("not yerini buldu. ⟦?⟧ yazarsan “buraya dön” işareti olarak kalır.") },
            bekle: 2.6))

        a.append(Adim(
            baslik: L("fn D · serbest mod"),
            metin: L("Bazen gerçekten geri dönmek gerekir: fn D serbest moda geçer; imleç, silme, ⌘Z gelir. Dene: fn D."),
            ipucu: { _ in L("fn D bekleniyor…") },
            kosul: { t in t.editor?.typewriter == false },
            tamam: { _ in L("serbest moddasın.") },
            bekle: 1.6))

        a.append(Adim(
            baslik: L("Akışa dön"),
            metin: L("İşin bitince yine fn D: İleri moda, akışa dönersin. Sagitta hep İleri modda açılır."),
            ipucu: { _ in L("fn D bekleniyor…") },
            kosul: { t in t.editor?.typewriter == true },
            tamam: { _ in L("yine ileri.") },
            bekle: 1.6))

        a.append(Adim(
            baslik: L("fn I · ilham"),
            metin: L("Takıldığında fn I: Claude metnini okur ve kısa bir ilham verir; bir gözlem, birkaç soru. Asla senin yerine yazmaz. Kart Esc ya da tıklamayla kapanır."),
            ipucu: { t in t.basildi(.fnI) == nil ? L("fn I bekleniyor…") : L("ilham geliyor…") },
            kosul: { t in
                guard t.basildi(.fnI) != nil else { return false }
                if Claude.executable == nil { return true }
                guard let c = t.editor?.card else { return false }
                return c.isShown && !c.isThinking
            },
            tamam: { _ in Claude.executable == nil ? L("Claude Code bağlı değil; ilham şimdilik gelmez.") : L("kartı okuyunca Esc ile kapatabilirsin.") },
            bekle: 4.5))

        if Feature.iskelet.isOn { a.append(Adim(
            baslik: L("fn O · iskelet"),
            metin: L("fn O yazının iskeletini gösterir: her paragrafın ilk cümlesi ve uzunluğu. Bir satıra tıklarsan oraya yumuşakça kayar. fn O ya da Esc kapatır."),
            ipucu: { _ in Feature.iskelet.isOn ? L("fn O bekleniyor…") : L("İskelet Özellikler'de kapalı; Atla ile geç") },
            kosul: { _ in ReadingState.shared.listKind == .outline },
            tamam: { _ in L("yazının kemikleri. Kapatmak için Esc.") },
            bekle: 3.0)) }

        a.append(Adim(
            baslik: L("fn R · Okur Gözü"),
            metin: L("fn R metni salt okunur yapar ve başka bir yazı tipiyle gösterir: yazdığını okur gibi okursun. Bir yere tıklayıp ⌫ ile not bırakabilirsin; burada fn I, editörün sorusunu getirir. Çıkmak için yine fn R."),
            ipucu: { _ in Feature.okurGozu.isOn ? L("fn R bekleniyor…") : L("Okur Gözü Özellikler'de kapalı; Atla ile geç") },
            kosul: { t in t.editor?.readerActive == true },
            tamam: { _ in L("okur gözündesin. fn R ile dönersin.") },
            bekle: 3.0))

        if Feature.sesliOkuma.isOn { a.append(Adim(
            baslik: L("fn B · sesli okuma"),
            metin: L("fn B yazını yazı dilindeki bir sesle okur; okunan cümle hafifçe belirir. Boşluk duraklatır, fn B ya da Esc durdurur."),
            ipucu: { _ in
                if !Feature.sesliOkuma.isOn { return L("Sesli okuma Özellikler'de kapalı; Atla ile geç") }
                return ReadingState.yaziSesi() == nil ? L("Yazı dilinde ses yüklü değil; Atla ile geç") : L("fn B bekleniyor…")
            },
            kosul: { _ in ReadingState.shared.speaking },
            tamam: { _ in L("dinle. Durdurmak için fn B.") },
            bekle: 3.5)) }

        a.append(Adim(
            baslik: L("⌘, · Ayarlar"),
            metin: L("Tema, yazı tipi, tuş sesi ve bütün özellikler Ayarlar'da. ⌘ ile virgüle bas ya da düğmeyi kullan."),
            ipucu: { _ in L("⌘, bekleniyor…") },
            kosul: { t in t.ayarlarGoruldu || TanitimTuru.ayarlarAcik(t.editor) },
            tamam: { _ in L("her şey burada; istediğin zaman.") },
            bekle: 2.4,
            eylem: (L("Ayarları aç"), { t in t.ayarlarGoruldu = true; SettingsWindow.shared.show() })))

        a.append(Adim(
            baslik: L("Tur bitti"),
            metin: L("Gerisi Yardım → Sagitta Kılavuzu'nda (⌘?); kısayol kartı da orada. Bu deneme yazısı silinsin mi?"),
            ipucu: { _ in "" },
            eylem: (L("Deneme yazısını sil"), { $0.kapat(sil: true) })))
        return a
    }

    /// Ayarlar penceresi önde mi? (Başlığında ya da kimliğinde "ayar" geçen başka bir pencere.)
    private static func ayarlarAcik(_ ed: EditorController?) -> Bool {
        guard let w = NSApp.keyWindow, w !== ed?.window, !(w is PastelPencere), !(w is SessizPanel) else { return false }
        let ad = (w.title + " " + (w.identifier?.rawValue ?? "") + " " + String(describing: type(of: w))).lowercased()
        return ad.contains("ayar") || ad.contains("settings") || ad.contains("tercih") || ad.contains("parametr")
    }

    // MARK: Akış

    private var sonAdimda: Bool { sira == adimlar.count - 1 }

    private func adimiGoster() {
        guard adimlar.indices.contains(sira) else { return }
        let a = adimlar[sira]
        adimBasi = Date()
        bitti = false
        let sayac = sonAdimda || sira == 0 ? "" : "\(sira) / \(adimlar.count - 2)"
        kart.goster(sayac: sayac, baslik: a.baslik, metin: a.metin, ipucu: a.ipucu(self),
                    eylem: a.eylem.map { e in (e.0, { [weak self] in if let self { e.1(self) } }) },
                    atla: !sonAdimda && sira != 0,
                    bitirBasligi: sonAdimda ? L("Kalsın") : L("Turu bitir"))
        if sonAdimda { kart.onBitir = { [weak self] in self?.kapat(sil: false) } }
        else { kart.onBitir = { [weak self] in self?.sonaGit() } }
    }

    private func sonraki() {
        guard aktif else { return }
        if sira == 3 { dokunmayiTemizle() }   // fn Z adımından sonra
        sira = min(sira + 1, adimlar.count - 1)
        adimiGoster()
    }

    private func sonaGit() {
        guard aktif else { return }
        sira = adimlar.count - 1
        adimiGoster()
    }

    /// Durumu yoklar: adım tamamlandı mı, ipucu değişti mi.
    private func yokla() {
        guard aktif, adimlar.indices.contains(sira), !bitti else { return }
        let a = adimlar[sira]
        guard url == nil || denemede else {
            kart.ipucuYaz(L("deneme yazısı açık değil · kenar çubuğundan “%@” yazısını seç", Self.denemeBasligi))
            return
        }
        guard let k = a.kosul, k(self) else { kart.ipucuYaz(a.ipucu(self)); return }
        bitti = true
        let my = sira
        kart.tamamYaz(a.tamam(self))
        if sira == 3 { dokunmayiTemizle() }
        Tween.after(a.bekle) { [weak self] in
            guard let self, self.aktif, self.sira == my else { return }
            self.sonraki()
        }
    }

    /// Esc turu bitirir (önce açık kartlar kapanır); ⌘, Ayarlar adımını tamamlar.
    private func tus(_ e: NSEvent) -> NSEvent? {
        guard aktif, let ed = editor else { return e }
        let f = e.modifierFlags.intersection(.deviceIndependentFlagsMask)
        if f.contains(.command), e.charactersIgnoringModifiers == "," { ayarlarGoruldu = true; return e }
        guard e.keyCode == 53, f.isEmpty, e.window === ed.window else { return e }
        let r = ReadingState.shared
        if ed.card.isShown || r.listKind != nil || r.speaking { return e }
        if sonAdimda { kapat(sil: false) } else { sonaGit() }
        return nil
    }
}

// MARK: - Rehber kartı

/// Editörün üstünde, ortada duran yumuşak kart. Sagitta değişirken söner ve yeniden belirir.
final class TurKarti: NSView {
    private let sayac = NSTextField(labelWithString: "")
    private let baslik = NSTextField(labelWithString: "")
    private let metin = NSTextField(wrappingLabelWithString: "")
    private let ipucu = NSTextField(labelWithString: "")
    private let govde = NSStackView()
    private let dugmeler = NSStackView()
    private var eylemDugme: PastelDugme?
    private lazy var atlaDugme = PastelDugme(L("Atla"), tur: .sessiz) { [weak self] in self?.onAtla?() }
    private lazy var bitirDugme = PastelDugme(L("Turu bitir"), tur: .sessiz) { [weak self] in self?.onBitir?() }
    var onAtla: (() -> Void)?
    var onBitir: (() -> Void)?
    private var gosteriliyor = false
    private var sonIpucu = ""
    static let genislik: CGFloat = 470

    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
        layer?.cornerRadius = 18
        layer?.shadowOpacity = 0.12
        layer?.shadowRadius = 18
        layer?.shadowOffset = NSSize(width: 0, height: -4)
        alphaValue = 0
        isHidden = true
        translatesAutoresizingMaskIntoConstraints = false

        sayac.font = Pastel.ui(11)
        sayac.textColor = Theme.faint
        baslik.font = Pastel.font(18)
        baslik.textColor = Theme.ink
        metin.isSelectable = false
        metin.preferredMaxLayoutWidth = Self.genislik - 52
        ipucu.font = Pastel.font(13, italic: true)
        ipucu.textColor = Theme.faint
        ipucu.wantsLayer = true
        dugmeler.orientation = .horizontal
        dugmeler.spacing = 6
        govde.orientation = .vertical
        govde.alignment = .leading
        govde.spacing = 8
        govde.wantsLayer = true
        govde.translatesAutoresizingMaskIntoConstraints = false
        for v in [sayac, baslik, metin, ipucu, dugmeler] { govde.addArrangedSubview(v) }
        govde.setCustomSpacing(4, after: sayac)
        govde.setCustomSpacing(12, after: metin)
        govde.setCustomSpacing(14, after: ipucu)
        addSubview(govde)
        NSLayoutConstraint.activate([
            widthAnchor.constraint(equalToConstant: Self.genislik),
            govde.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 26),
            govde.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -26),
            govde.topAnchor.constraint(equalTo: topAnchor, constant: 18),
            govde.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -16),
            dugmeler.widthAnchor.constraint(equalTo: govde.widthAnchor),
            metin.widthAnchor.constraint(equalTo: govde.widthAnchor),
        ])
    }
    required init?(coder: NSCoder) { fatalError() }

    override var wantsUpdateLayer: Bool { true }
    override func updateLayer() {
        layer?.backgroundColor = Theme.card.cgColor
        layer?.shadowColor = Theme.ink.cgColor
    }
    // Kartın üstündeki tıklamalar alttaki metne geçmesin.
    override func mouseDown(with event: NSEvent) {}

    func yerlestir(in host: NSView) {
        guard superview !== host else { return }
        removeFromSuperview()
        host.addSubview(self)
        NSLayoutConstraint.activate([
            centerXAnchor.constraint(equalTo: host.centerXAnchor),
            topAnchor.constraint(equalTo: host.topAnchor, constant: 46),
        ])
    }

    func goster(sayac s: String, baslik b: String, metin m: String, ipucu i: String,
                eylem: (String, () -> Void)?, atla: Bool, bitirBasligi: String) {
        let doldur = { [self] in
            sayac.stringValue = s
            sayac.isHidden = s.isEmpty
            baslik.stringValue = b
            metin.attributedStringValue = NSAttributedString(string: m, attributes: [
                .font: Pastel.font(14.5), .foregroundColor: Theme.ink, .paragraphStyle: Pastel.paragraf(1.38)])
            nefes(false)
            sonIpucu = ""
            ipucuYaz(i)
            dugmeler.arrangedSubviews.forEach { $0.removeFromSuperview() }
            if let eylem {
                let d = PastelDugme(eylem.0, tur: .birincil, eylem: eylem.1)
                eylemDugme = d
                dugmeler.addArrangedSubview(d)
            }
            let bos = NSView()
            bos.setContentHuggingPriority(.init(1), for: .horizontal)
            dugmeler.addArrangedSubview(bos)
            if atla { dugmeler.addArrangedSubview(atlaDugme) }
            bitirDugme.baslikKoy(bitirBasligi)
            dugmeler.addArrangedSubview(bitirDugme)
            needsDisplay = true
        }
        if !gosteriliyor {
            doldur()
            gosteriliyor = true
            isHidden = false
            govde.alphaValue = 1
            Tween.fade(self, to: 1, duration: 0.8)
            return
        }
        // Önce yazı söner, sonra yenisi yavaşça gelir.
        Tween.fade(govde, to: 0, duration: 0.35) { [weak self] in
            doldur()
            guard let self else { return }
            Tween.fade(self.govde, to: 1, duration: 0.7)
        }
    }

    func ipucuYaz(_ s: String) {
        guard s != sonIpucu else { return }
        sonIpucu = s
        ipucu.attributedStringValue = NSAttributedString(string: s, attributes: [
            .font: Pastel.font(13, italic: true), .foregroundColor: Theme.faint])
        ipucu.isHidden = s.isEmpty
        nefes(s.hasSuffix("…"))
    }

    func tamamYaz(_ s: String) {
        sonIpucu = s
        nefes(false)
        Tween.fade(ipucu, to: 0, duration: 0.3) { [weak self] in
            guard let self else { return }
            self.ipucu.attributedStringValue = NSAttributedString(string: s, attributes: [
                .font: Pastel.font(13, italic: true), .foregroundColor: Theme.fresh])
            self.ipucu.isHidden = false
            Tween.fade(self.ipucu, to: 1, duration: 0.6)
        }
    }

    func gizle() {
        guard gosteriliyor else { return }
        gosteriliyor = false
        nefes(false)
        Tween.fade(self, to: 0, duration: 0.7) { [weak self] in
            guard let self, !self.gosteriliyor else { return }
            self.isHidden = true
        }
    }

    private func nefes(_ on: Bool) {
        guard let l = ipucu.layer else { return }
        if on {
            guard l.animation(forKey: "nefes") == nil else { return }
            let a = CABasicAnimation(keyPath: "opacity")
            a.fromValue = 1; a.toValue = 0.35
            a.duration = 1.3
            a.autoreverses = true
            a.repeatCount = .infinity
            a.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
            l.add(a, forKey: "nefes")
        } else {
            l.removeAnimation(forKey: "nefes")
        }
    }
}
