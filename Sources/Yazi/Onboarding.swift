import AppKit
import QuartzCore

/// İlk açılış: kurulum sihirbazı (hoş geldin, lisans, Claude Code, gizlilik, odak, görünüm,
/// klavye) ve tanıtım turu. Seçimler UserDefaults'ta: "kurulumTamam", "lisansSurumu".
enum Onboarding {
    /// Lisans metni değişirse bu sürüm artar; kullanıcı yeniden onaylar.
    static let lisansSurumu = "1.0"

    static var kurulumTamam: Bool {
        get { UserDefaults.standard.bool(forKey: "kurulumTamam") }
        set { UserDefaults.standard.set(newValue, forKey: "kurulumTamam") }
    }

    static var lisansKabulEdildi: Bool {
        UserDefaults.standard.string(forKey: "lisansSurumu") == lisansSurumu
    }

    static var editor: EditorController? { (NSApp.delegate as? AppDelegate)?.editor }

    /// Uygulama açılırken çağrılır; ilk kez açılıyorsa (ya da lisans yenilendiyse) sihirbazı gösterir.
    static func runIfNeeded(_ editor: EditorController) {
        guard !kurulumTamam || !lisansKabulEdildi else { return }
        let bas: KurulumPenceresi.Adim = kurulumTamam ? .lisans : .hosgeldin
        Tween.after(0.8) { KurulumPenceresi.shared.goster(baslangic: bas) }
    }

    static func showSetup() { KurulumPenceresi.shared.goster(baslangic: .hosgeldin) }
    static func showTutorial() { TanitimTuru.shared.baslat() }
    static func showLicense() { Help.showDocument("LISANS", baslik: L("Lisans Sözleşmesi")) }
}

// MARK: - Sihirbaz

final class KurulumPenceresi: NSObject, NSWindowDelegate {
    static let shared = KurulumPenceresi()

    enum Adim: Int, CaseIterable {
        case hosgeldin, lisans, claude, gizlilik, odak, gorunum, paketler, klavye, hazir
    }

    private var pencere: PastelPencere?
    private var adim: Adim = .hosgeldin
    private let sahne = NSView()
    private var sayfa: NSView?
    private let noktalar = SayfaNoktalari(sayi: Adim.allCases.count)
    private lazy var geri = PastelDugme(L("Geri"), tur: .sessiz) { [weak self] in self?.geriGit() }
    private lazy var ileri = PastelDugme(L("İleri"), tur: .birincil) { [weak self] in self?.ileriGit() }
    private var lisansOnay = false
    private var gecisToken = 0

    // Sayfaların değişen parçaları
    private weak var claudeKutusu: NSStackView?
    private weak var odakSonuc: NSTextField?
    private weak var onizleme: NSTextField?
    private weak var onizlemeKutu: PastelKutu?
    private var ornekler: [RenkOrnegi] = []

    static let genislik: CGFloat = 500

    func goster(baslangic: Adim) {
        if pencere == nil { kur() }
        guard let w = pencere else { return }
        w.kapatilabilir(Onboarding.lisansKabulEdildi)
        lisansOnay = Onboarding.lisansKabulEdildi
        Pastel.temayaUydur(w)
        if !w.isVisible || adim != baslangic || sayfa == nil {
            adim = baslangic
            sayfaKoy(animasyonlu: false, ileriYon: true)
        }
        w.belir()
    }

    func kapat() { pencere?.close() }

    private func kur() {
        let w = PastelPencere(boyut: NSSize(width: 680, height: 600), baslik: L("Sagitta'ya Hoş Geldin"), kapatilir: false)
        w.escKapatir = false
        w.delegate = self
        let kok = PaperView(color: Theme.paper)
        sahne.wantsLayer = true
        sahne.translatesAutoresizingMaskIntoConstraints = false
        noktalar.translatesAutoresizingMaskIntoConstraints = false
        kok.addSubview(sahne)
        kok.addSubview(geri)
        kok.addSubview(ileri)
        kok.addSubview(noktalar)
        NSLayoutConstraint.activate([
            sahne.leadingAnchor.constraint(equalTo: kok.leadingAnchor),
            sahne.trailingAnchor.constraint(equalTo: kok.trailingAnchor),
            sahne.topAnchor.constraint(equalTo: kok.topAnchor, constant: 40),
            sahne.bottomAnchor.constraint(equalTo: ileri.topAnchor, constant: -18),
            geri.leadingAnchor.constraint(equalTo: kok.leadingAnchor, constant: 34),
            geri.bottomAnchor.constraint(equalTo: kok.bottomAnchor, constant: -26),
            ileri.trailingAnchor.constraint(equalTo: kok.trailingAnchor, constant: -34),
            ileri.bottomAnchor.constraint(equalTo: kok.bottomAnchor, constant: -26),
            noktalar.centerXAnchor.constraint(equalTo: kok.centerXAnchor),
            noktalar.centerYAnchor.constraint(equalTo: ileri.centerYAnchor),
            noktalar.widthAnchor.constraint(equalToConstant: noktalar.genislik),
            noktalar.heightAnchor.constraint(equalToConstant: 10),
        ])
        w.contentView = kok
        pencere = w
    }

    func windowWillClose(_ n: Notification) {
        // Lisans onaylandıktan sonra kapatılırsa kurulum "sonra bakarım" sayılır; menüden yeniden açılır.
        if Onboarding.lisansKabulEdildi { Onboarding.kurulumTamam = true }
    }

    // MARK: Gezinme

    private func ileriGit() {
        switch adim {
        case .lisans:
            guard lisansOnay else { return }
            UserDefaults.standard.set(Onboarding.lisansSurumu, forKey: "lisansSurumu")
            pencere?.kapatilabilir(true)
        case .hazir: return
        default: break
        }
        guard let n = Adim(rawValue: adim.rawValue + 1) else { return }
        adim = n
        sayfaKoy(animasyonlu: true, ileriYon: true)
    }

    private func geriGit() {
        guard let p = Adim(rawValue: adim.rawValue - 1) else { return }
        adim = p
        sayfaKoy(animasyonlu: true, ileriYon: false)
    }

    /// Yeni sayfa yandan kayarak belirir, eskisi öbür yana kayarak söner.
    private func sayfaKoy(animasyonlu: Bool, ileriYon: Bool) {
        gecisToken += 1
        let eski = sayfa
        let yeni = sayfaYap(adim)
        yeni.autoresizingMask = [.width, .height]
        sahne.layoutSubtreeIfNeeded()
        let b = sahne.bounds
        sayfa = yeni
        dugmeleriAyarla()
        noktalar.sec(adim.rawValue)
        guard animasyonlu, let eski else {
            eski?.removeFromSuperview()
            yeni.frame = b
            sahne.addSubview(yeni)
            return
        }
        let kay: CGFloat = 46
        yeni.frame = b.offsetBy(dx: ileriYon ? kay : -kay, dy: 0)
        yeni.alphaValue = 0
        sahne.addSubview(yeni)
        NSAnimationContext.runAnimationGroup({ ctx in
            ctx.duration = 0.5
            ctx.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
            eski.animator().alphaValue = 0
            eski.animator().frame = b.offsetBy(dx: ileriYon ? -kay : kay, dy: 0)
            yeni.animator().alphaValue = 1
            yeni.animator().frame = b
        }, completionHandler: {
            eski.removeFromSuperview()
        })
    }

    private func dugmeleriAyarla() {
        Tween.fade(geri, to: adim == .hosgeldin ? 0 : 1, duration: 0.35)
        geri.isEnabled = adim != .hosgeldin
        let baslik: String
        switch adim {
        case .hosgeldin: baslik = L("Başlayalım")
        case .lisans: baslik = L("Kabul et, devam et")
        case .claude: baslik = Claude.executable == nil && KurulumPenceresi.claudeYolu() == nil ? L("Şimdilik atla") : L("İleri")
        case .odak: baslik = L("İleri")
        default: baslik = L("İleri")
        }
        ileri.baslikKoy(baslik)
        ileri.isHidden = adim == .hazir
        ileri.keyEquivalent = adim == .hazir ? "" : "\r"
        ileri.isEnabled = adim != .lisans || lisansOnay
    }

    // MARK: Sayfalar

    private func sayfaYap(_ a: Adim) -> NSView {
        let icerik: NSView
        switch a {
        case .hosgeldin: icerik = hosgeldinSayfasi()
        case .lisans: icerik = lisansSayfasi()
        case .claude: icerik = claudeSayfasi()
        case .gizlilik: icerik = gizlilikSayfasi()
        case .odak: icerik = odakSayfasi()
        case .gorunum: icerik = gorunumSayfasi()
        case .paketler: icerik = paketlerSayfasi()
        case .klavye: icerik = klavyeSayfasi()
        case .hazir: icerik = hazirSayfasi()
        }
        let s = NSView()
        s.wantsLayer = true
        s.addSubview(icerik)
        let ortala = a == .hosgeldin || a == .hazir
        NSLayoutConstraint.activate([
            icerik.centerXAnchor.constraint(equalTo: s.centerXAnchor),
            icerik.widthAnchor.constraint(equalToConstant: Self.genislik),
            ortala ? icerik.centerYAnchor.constraint(equalTo: s.centerYAnchor, constant: -10)
                   : icerik.topAnchor.constraint(equalTo: s.topAnchor, constant: 14),
        ])
        return s
    }

    private func baslik(_ s: String, ortala: Bool = false) -> NSTextField {
        Pastel.etiket(s, font: Pastel.font(26), align: ortala ? .center : .natural, lineHeight: 1.1, width: Self.genislik)
    }

    private func metin(_ s: String, ortala: Bool = false, boy: CGFloat = 15) -> NSTextField {
        Pastel.etiket(s, font: Pastel.font(boy), align: ortala ? .center : .natural, lineHeight: 1.42, width: Self.genislik)
    }

    private func soluk(_ s: String, ortala: Bool = false) -> NSTextField {
        Pastel.etiket(s, font: Pastel.ui(12), color: Theme.faint, align: ortala ? .center : .natural, width: Self.genislik)
    }

    /// Seçilebilir, tek aralıklı komut satırı (kart zeminli).
    private func komut(_ s: String) -> NSView {
        let k = PastelKutu(renk: Theme.card, kose: 10)
        let t = NSTextField(labelWithString: s)
        t.font = Pastel.mono(12.5)
        t.textColor = Theme.ink
        t.isSelectable = true
        k.icine(t, bosluk: 12)
        k.widthAnchor.constraint(equalToConstant: Self.genislik).isActive = true
        return k
    }

    /// Madde işaretli satırlar.
    private func maddeler(_ list: [String], boy: CGFloat = 14.5) -> NSTextField {
        let s = NSMutableAttributedString()
        let p = Pastel.paragraf(1.38, spacing: 7)
        p.headIndent = 18
        p.tabStops = [NSTextTab(textAlignment: .left, location: 18)]
        for (i, m) in list.enumerated() {
            s.append(NSAttributedString(string: "•\t", attributes: [.font: Pastel.font(boy), .foregroundColor: Theme.lavender, .paragraphStyle: p]))
            let satir = NSMutableAttributedString()
            MarkdownCizer.satirIci(m, [.font: Pastel.font(boy), .foregroundColor: Theme.ink, .paragraphStyle: p], satir)
            s.append(satir)
            if i < list.count - 1 { s.append(NSAttributedString(string: "\n", attributes: [.paragraphStyle: p])) }
        }
        let l = NSTextField(wrappingLabelWithString: "")
        l.attributedStringValue = s
        l.isSelectable = false
        l.translatesAutoresizingMaskIntoConstraints = false
        l.preferredMaxLayoutWidth = Self.genislik
        l.widthAnchor.constraint(equalToConstant: Self.genislik).isActive = true
        return l
    }

    // a. Hoş geldin
    private func hosgeldinSayfasi() -> NSView {
        // Dinî paket seçiliyse bismillah, değilse uygulamanın simgesi.
        let b: NSView
        if Paket.dini.isOn {
            let l = NSTextField(labelWithString: Theme.bismillah)
            l.font = NSFont(name: "DiwanMishafi", size: 34) ?? NSFont(name: "GeezaPro", size: 28) ?? .systemFont(ofSize: 28)
            l.textColor = Theme.lavender
            l.alignment = .center
            b = l
        } else {
            let iv = NSImageView(image: NSApp.applicationIconImage ?? NSImage())
            iv.widthAnchor.constraint(equalToConstant: 72).isActive = true
            iv.heightAnchor.constraint(equalToConstant: 72).isActive = true
            b = iv
        }
        b.translatesAutoresizingMaskIntoConstraints = false
        Pastel.belirt(b, after: 0.3, duration: 2.0)
        let t = baslik(L("Sagitta'ya hoş geldin"), ortala: true)
        let m1 = metin(L("Sagitta, Türkçe yazanlar için sakin bir yazı masası. Sen yaz; Sagitta, yazım hatalarını ve eksik harfleri arkadan sessizce düzeltir."), ortala: true)
        let m2 = metin(L("Sagitta senin yerine asla yazmaz: cümleni tamamlamaz, metin önermez. Yalnızca harflerini düzeltir, istersen bir soru sorar ve kenara çekilir."), ortala: true)
        let s = soluk(L("Birkaç küçük adımda her şeyi hazırlayalım."), ortala: true)
        [t, m1, m2, s].forEach { Pastel.belirt($0, after: 0.15, duration: 0.9) }
        let y = Pastel.yigin([b, t, m1, m2, s], spacing: 14, alignment: .centerX)
        y.setCustomSpacing(26, after: b)
        y.setCustomSpacing(20, after: m2)
        return y
    }

    // b. Lisans
    private func lisansSayfasi() -> NSView {
        let t = baslik(L("Lisans Sözleşmesi"))
        let m = soluk(L("Sagitta'yı kullanmadan önce lütfen oku. Metne her zaman Sagitta menüsünden dönebilirsin."))
        let kutu = PastelKutu(renk: Theme.sidebar, kose: 14)
        let belge = BelgeMetni()
        belge.backgroundColor = .clear
        belge.drawsBackground = false
        belge.sutun = Self.genislik - 40
        belge.yanBosluk = 18
        belge.ustBosluk = 14
        let kaynak = Belgeler.oku("LISANS") ?? L("Lisans metni bulunamadı. Uygulamayı yeniden kurmayı dene.")
        belge.yukle(MarkdownCizer.ciz(kaynak, govde: 12.5).0)
        kutu.addSubview(belge)
        NSLayoutConstraint.activate([
            kutu.widthAnchor.constraint(equalToConstant: Self.genislik),
            kutu.heightAnchor.constraint(equalToConstant: 268),
            belge.leadingAnchor.constraint(equalTo: kutu.leadingAnchor, constant: 2),
            belge.trailingAnchor.constraint(equalTo: kutu.trailingAnchor, constant: -2),
            belge.topAnchor.constraint(equalTo: kutu.topAnchor, constant: 4),
            belge.bottomAnchor.constraint(equalTo: kutu.bottomAnchor, constant: -4),
        ])
        let onay = NSButton(checkboxWithTitle: "", target: self, action: #selector(lisansDegisti(_:)))
        onay.attributedTitle = NSAttributedString(string: L("  Sözleşmeyi okudum ve kabul ediyorum"), attributes: [
            .font: Pastel.font(14), .foregroundColor: Theme.ink])
        onay.state = lisansOnay ? .on : .off
        onay.translatesAutoresizingMaskIntoConstraints = false
        let red = PastelDugme(L("Kabul etmiyorum"), tur: .sessiz) { [weak self] in self?.lisansReddi() }
        let bos = NSView()
        bos.setContentHuggingPriority(.init(1), for: .horizontal)
        let sira = Pastel.sira([onay, bos, red])
        sira.widthAnchor.constraint(equalToConstant: Self.genislik).isActive = true
        let y = Pastel.yigin([t, m, kutu, sira], spacing: 12)
        y.setCustomSpacing(16, after: m)
        y.setCustomSpacing(16, after: kutu)
        return y
    }

    @objc private func lisansDegisti(_ b: NSButton) {
        lisansOnay = b.state == .on
        ileri.isEnabled = lisansOnay
    }

    private func lisansReddi() {
        guard let w = pencere else { return }
        let a = NSAlert()
        a.messageText = L("Sagitta kapansın mı?")
        a.informativeText = L("Sözleşmeyi kabul etmeden Sagitta kullanılamıyor. Fikrini değiştirirsen, bir dahaki açılışta sözleşme yeniden karşına gelir.")
        a.addButton(withTitle: L("Sagitta'dan Çık"))
        a.addButton(withTitle: L("Geri dön"))
        a.beginSheetModal(for: w) { r in
            guard r == .alertFirstButtonReturn else { return }
            UserDefaults.standard.removeObject(forKey: "lisansSurumu")
            w.close()
            Tween.after(0.4) { NSApp.terminate(nil) }
        }
    }

    // c. Claude Code
    /// Claude'un aradığı yerlerde claude var mı (Claude.executable açılışta bir kez bakar).
    static func claudeYolu() -> String? {
        let home = FileManager.default.homeDirectoryForCurrentUser.path
        let yerler = ["\(home)/.local/bin/claude", "/opt/homebrew/bin/claude",
                      "/usr/local/bin/claude", "\(home)/.claude/local/claude"]
        return yerler.first { FileManager.default.isExecutableFile(atPath: $0) }
    }

    static let kurulumKomutu = "curl -fsSL https://claude.ai/install.sh | bash"

    private func claudeSayfasi() -> NSView {
        let t = baslik("Claude Code")
        let m = metin(L("Düzeltme ve ilham için Sagitta, bu Mac'teki Claude Code'u görünmeden çalıştırır. Kendi Claude aboneliğin kullanılır; Sagitta ayrıca ücret almaz, API anahtarı istemez."))
        let durum = Pastel.yigin([], spacing: 12)
        claudeKutusu = durum
        let s = soluk(L("Atlarsan Sagitta yine çalışır; yalnızca düzeltme ve ilham yerine köşede kısa bir durum yazısı görürsün. Bu adıma Yardım → Kurulum Sihirbazı'ndan dönebilirsin."))
        let y = Pastel.yigin([t, m, durum, s], spacing: 14)
        y.setCustomSpacing(20, after: durum)
        claudeDurumunuYaz()
        return y
    }

    private func claudeDurumunuYaz() {
        guard let k = claudeKutusu else { return }
        k.arrangedSubviews.forEach { $0.removeFromSuperview() }
        let yol = Self.claudeYolu()
        let kisa = yol.map { $0.replacingOccurrences(of: FileManager.default.homeDirectoryForCurrentUser.path, with: "~") }
        if let kisa {
            k.addArrangedSubview(durumSatiri(iyi: true, L("Claude Code bulundu: %@", kisa)))
            if Claude.executable == nil {
                k.addArrangedSubview(metin(L("Sagitta açıldıktan sonra kurulmuş. Kullanabilmesi için Sagitta'yı bir kez kapatıp yeniden aç."), boy: 14))
            } else {
                let sonuc = Pastel.etiket(L("Bağlantıyı dene: Claude'a üç kelimelik küçük bir istek gider (en hafif model)."),
                                          font: Pastel.ui(12), color: Theme.faint, width: Self.genislik - 150)
                var dene: PastelDugme!
                dene = PastelDugme(L("Bağlantıyı dene"), tur: .ikincil) { [weak self] in
                    self?.baglantiyiDene(sonuc, dugme: dene)
                }
                k.addArrangedSubview(Pastel.sira([dene, sonuc], spacing: 14))
            }
            k.addArrangedSubview(soluk(L("Giriş yapmadıysan Terminal'de bir kez claude yazıp hesabınla giriş yap.")))
        } else {
            k.addArrangedSubview(durumSatiri(iyi: false, L("Claude Code bu Mac'te bulunamadı")))
            k.addArrangedSubview(metin(L("Kurmak için Terminal'i aç, şu komutu yapıştırıp Enter'a bas:"), boy: 14))
            k.addArrangedSubview(komut(Self.kurulumKomutu))
            k.addArrangedSubview(metin(L("Kurulum bitince Terminal'de claude yaz ve Claude hesabınla giriş yap. Sonra buraya dönüp yeniden kontrol et."), boy: 14))
            let kopyala = PastelDugme(L("Komutu kopyala"), tur: .ikincil) {
                NSPasteboard.general.clearContents()
                NSPasteboard.general.setString(Self.kurulumKomutu, forType: .string)
            }
            let terminal = PastelDugme(L("Terminal'i aç"), tur: .ikincil) {
                if let u = NSWorkspace.shared.urlForApplication(withBundleIdentifier: "com.apple.Terminal") {
                    NSWorkspace.shared.openApplication(at: u, configuration: NSWorkspace.OpenConfiguration())
                }
            }
            let tekrar = PastelDugme(L("Yeniden kontrol et"), tur: .birincil) { [weak self] in
                self?.claudeDurumunuYaz()
                self?.dugmeleriAyarla()
            }
            k.addArrangedSubview(Pastel.sira([kopyala, terminal, tekrar]))
        }
        k.arrangedSubviews.forEach { Pastel.belirt($0, duration: 0.6) }
    }

    private func durumSatiri(iyi: Bool, _ s: String) -> NSView {
        let nokta = PastelKutu(renk: iyi ? Theme.fresh : Theme.lavender, kose: 5)
        nokta.widthAnchor.constraint(equalToConstant: 10).isActive = true
        nokta.heightAnchor.constraint(equalToConstant: 10).isActive = true
        let l = NSTextField(labelWithString: s)
        l.font = Pastel.font(15)
        l.textColor = Theme.ink
        l.lineBreakMode = .byTruncatingMiddle
        return Pastel.sira([nokta, l], spacing: 10)
    }

    /// En ucuz modelle tek, minicik bir istek. Başarısızsa nedenini yalın Türkçeyle söyler.
    private func baglantiyiDene(_ sonuc: NSTextField, dugme: PastelDugme) {
        dugme.isEnabled = false
        sonuc.stringValue = L("deneniyor…")
        sonuc.textColor = Theme.faint
        nefes(sonuc, true)
        func bitti(_ s: String, iyi: Bool) {
            nefes(sonuc, false)
            dugme.isEnabled = true
            sonuc.alphaValue = 0
            sonuc.stringValue = s
            sonuc.textColor = iyi ? Theme.ink : Theme.faint
            Tween.fade(sonuc, to: 1, duration: 0.6)
        }
        func dene(_ effort: String?, tekrar: Bool) {
            Claude.run(model: "haiku", system: "Kısa yanıt ver.", input: "Yalnızca tamam yaz.", effort: effort, timeout: 60) { r in
                switch r {
                case .success(let rep):
                    Claude.logUsage(kind: "baglanti_testi", rep)
                    bitti(L("Bağlantı kuruldu. Claude yanıt verdi."), iyi: true)
                case .failure(let e):
                    // Bazı sürümler bu modelde çaba ayarını kabul etmeyebilir: bir kez ayarsız dene.
                    if tekrar { dene(nil, tekrar: false); return }
                    var neden = L("Bağlantı kurulamadı. Terminal'de claude yazıp giriş yaptığından emin ol.")
                    if case Claude.Failure.notFound = e { neden = L("Claude Code bulunamadı.") }
                    if case Claude.Failure.failed(let m) = e {
                        let k = m.lowercased()
                        if k.contains("login") || k.contains("auth") || k.contains("credential") || k.contains("api key") {
                            neden = L("Claude Code'a giriş yapılmamış görünüyor: Terminal'de claude yazıp giriş yap.")
                        } else if k.contains("limit") || k.contains("quota") {
                            neden = L("Claude kullanım sınırına ulaşılmış görünüyor; biraz sonra yeniden dene.")
                        }
                    }
                    bitti(neden, iyi: false)
                }
            }
        }
        dene("low", tekrar: true)
    }

    private func nefes(_ v: NSView, _ on: Bool) {
        v.wantsLayer = true
        guard let l = v.layer else { return }
        if on {
            let a = CABasicAnimation(keyPath: "opacity")
            a.fromValue = 1; a.toValue = 0.3
            a.duration = 1.2
            a.autoreverses = true
            a.repeatCount = .infinity
            a.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
            l.add(a, forKey: "nefes")
        } else {
            l.removeAnimation(forKey: "nefes")
        }
    }

    // d. Gizlilik
    private func gizlilikSayfasi() -> NSView {
        let t = baslik(L("Gizlilik"))
        let m = maddeler([
            L("Yazıların bu Mac'te, kendi klasöründe düz metin olarak durur. Her kayıt o klasördeki yerel bir **git** geçmişine işlenir; hiçbir yere yüklenmez."),
            L("Düzeltme için yalnızca **son kontrolden beri yeni yazdığın kısım** (ve anlam için hemen öncesinden kısa bir parça) senin Claude Code'un üzerinden Anthropic'e gider."),
            L("İlham ya da editörün sorusu yalnızca sen istediğinde (fn I) gider; o zaman imlecin çevresi ya da Okur Gözü'nde yazının tamamı gönderilir."),
            L("Gönderilenler Anthropic'in kendi koşullarına ve gizlilik politikasına tabidir. Sagitta'nın Anthropic'le bir bağı yoktur."),
            L("Sagitta başka hiçbir şey toplamaz: telemetri yok, analiz yok, reklam yok, hesap yok. Token sayıları yalnızca kendi klasöründe tutulur."),
        ])
        let tamami = PastelDugme(L("Gizlilik metninin tamamı"), tur: .ikincil) { Help.showDocument("GIZLILIK", baslik: L("Gizlilik")) }
        let y = Pastel.yigin([t, m, tamami], spacing: 16)
        y.setCustomSpacing(22, after: m)
        return y
    }

    // e. Odak
    private func odakSayfasi() -> NSView {
        let t = baslik(L("Odak"))
        let m = metin(L("fn T ile Sagitta tam ekrana geçer, kenar çubuğu çekilir ve Rahatsız Etme açılır; çıkınca kendiliğinden kapanır. macOS bunu uygulamalara doğrudan açtırmıyor; bu yüzden iki küçük kestirme gerekiyor."))
        let adimlar = maddeler([
            L("Kestirmeler'de yeni bir kestirme oluştur, adını tam olarak **%@** koy. İçine **Odağı Ayarla** eylemini ekle: Rahatsız Etme → Aç.", Focus.onName),
            L("İkinci bir kestirme: **%@**, aynı eylem, bu kez Kapat.", Focus.offName),
            L("Rahatsız Etme'de izin verilen kişi ve uygulama olmasın; istersen tekrarlanan aramalara izni de kapat."),
        ], boy: 14)
        let ac = PastelDugme(L("Kestirmeler'i aç"), tur: .ikincil) {
            if let u = NSWorkspace.shared.urlForApplication(withBundleIdentifier: "com.apple.shortcuts") {
                NSWorkspace.shared.openApplication(at: u, configuration: NSWorkspace.OpenConfiguration())
            }
        }
        let sonuc = Pastel.etiket("", font: Pastel.ui(12), color: Theme.faint, width: Self.genislik - 290)
        odakSonuc = sonuc
        let dene = PastelDugme(L("Dene"), tur: .birincil) { [weak self] in self?.odagiDene() }
        let sira = Pastel.sira([ac, dene, sonuc], spacing: 12)
        let s = soluk(L("İstemezsen bu adımı geçebilirsin; tam ekran yine çalışır."))
        let y = Pastel.yigin([t, m, adimlar, sira, s], spacing: 14)
        y.setCustomSpacing(20, after: adimlar)
        return y
    }

    private func odagiDene() {
        guard let l = odakSonuc else { return }
        l.stringValue = L("deneniyor…")
        nefes(l, true)
        Focus.set(true) { [weak self] ok in
            guard let self else { return }
            self.nefes(l, false)
            if ok {
                l.stringValue = L("Rahatsız Etme açıldı; birkaç saniye sonra kapanacak.")
                Tween.after(4) {
                    Focus.set(false) { ok2 in
                        l.stringValue = ok2 ? L("Kapandı. Her şey yolunda.") : L("Açıldı ama “%@” çalışmadı.", Focus.offName)
                    }
                }
            } else {
                l.stringValue = L("“%@” kestirmesi bulunamadı ya da çalışmadı.", Focus.onName)
            }
        }
    }

    // f. Görünüm
    private func gorunumSayfasi() -> NSView {
        let t = baslik(L("Görünüm"))
        let m = soluk(L("Seçtiğin her şey hemen uygulanır; sonra Görünüm menüsünden ya da Ayarlar'dan değiştirebilirsin."))

        // Renk örnekleri: Otomatik + bütün paletler (yenileri eklenirse kendiliğinden gelir).
        ornekler = [RenkOrnegi(palet: nil)] + Theme.palettes.map { RenkOrnegi(palet: $0) }
        for o in ornekler { o.secildi = { [weak self] ad in self?.temaSec(ad) } }
        var satirlar: [NSView] = []
        var i = 0
        while i < ornekler.count {
            satirlar.append(Pastel.sira(Array(ornekler[i..<min(i + 8, ornekler.count)]), spacing: 6))
            i += 8
        }
        let temalar = Pastel.yigin(satirlar, spacing: 8)

        let yazi = NSPopUpButton(frame: .zero, pullsDown: false)
        for f in Theme.fonts {
            yazi.addItem(withTitle: f.ad)
            yazi.lastItem?.representedObject = f.title
            if let font = f.make(14) { yazi.lastItem?.attributedTitle = NSAttributedString(string: f.ad, attributes: [.font: font]) }
        }
        if let it = yazi.itemArray.first(where: { ($0.representedObject as? String) == Theme.fontTitle }) { yazi.select(it) }
        yazi.target = self
        yazi.action = #selector(yaziSecildi(_:))

        let ses = NSPopUpButton(frame: .zero, pullsDown: false)
        ses.addItem(withTitle: L("Kapalı"))
        ses.lastItem?.representedObject = KeySound.off
        for p in KeySound.packs {
            ses.addItem(withTitle: p.title)
            ses.lastItem?.representedObject = p.id
        }
        if let it = ses.itemArray.first(where: { ($0.representedObject as? String) == KeySound.shared.packID }) { ses.select(it) }
        ses.target = self
        ses.action = #selector(sesSecildi(_:))

        let duzey = NSPopUpButton(frame: .zero, pullsDown: false)
        for (v, _) in KeySound.volumes {
            duzey.addItem(withTitle: KeySound.duzeyAdi(v))
            duzey.lastItem?.representedObject = v
        }
        if let it = duzey.itemArray.first(where: { ($0.representedObject as? String) == KeySound.shared.volumeName }) { duzey.select(it) }
        duzey.target = self
        duzey.action = #selector(duzeySecildi(_:))

        func etiketli(_ e: String, _ v: NSView) -> NSView {
            let l = Pastel.etiket(e, font: Pastel.ui(12), color: Theme.faint, width: 86)
            return Pastel.sira([l, v], spacing: 8)
        }

        // Canlı önizleme: kâğıt, mürekkep, düzeltme rengi ve bir not.
        let kutu = PastelKutu(renk: Theme.paper, kose: 14, kenar: Theme.faint.withAlphaComponent(0.5))
        let ornek = NSTextField(wrappingLabelWithString: "")
        ornek.isSelectable = false
        ornek.preferredMaxLayoutWidth = Self.genislik - 44
        kutu.icine(ornek, bosluk: 22)
        kutu.widthAnchor.constraint(equalToConstant: Self.genislik).isActive = true
        onizleme = ornek
        onizlemeKutu = kutu
        onizlemeyiYaz()

        let y = Pastel.yigin([t, m, temalar, etiketli(L("Yazı tipi"), yazi),
                              Pastel.sira([etiketli(L("Tuş sesi"), ses), duzey], spacing: 10), kutu], spacing: 14)
        y.setCustomSpacing(18, after: m)
        y.setCustomSpacing(18, after: temalar)
        y.setCustomSpacing(18, after: y.arrangedSubviews[4])
        return y
    }

    private func onizlemeyiYaz() {
        guard let l = onizleme else { return }
        let f = Theme.bodyFont
        let govde = NSFont(descriptor: f.fontDescriptor, size: min(19, f.pointSize)) ?? f
        let not = NSFontManager.shared.convert(NSFont(descriptor: govde.fontDescriptor, size: govde.pointSize - 1.5) ?? govde,
                                               toHaveTrait: .italicFontMask)
        let p = Pastel.paragraf(1.4)
        let s = NSMutableAttributedString()
        s.append(NSAttributedString(string: L("Bugün çok "), attributes: [.font: govde, .foregroundColor: Theme.ink, .paragraphStyle: p]))
        s.append(NSAttributedString(string: L("güzel"), attributes: [.font: govde, .foregroundColor: Theme.fresh, .paragraphStyle: p]))
        s.append(NSAttributedString(string: L(" bir gün; kalem kâğıda yavaşça dokunuyor. "), attributes: [.font: govde, .foregroundColor: Theme.ink, .paragraphStyle: p]))
        s.append(NSAttributedString(string: L("⟦yavaşça yerine usulca⟧"), attributes: [.font: not, .foregroundColor: Theme.lavender, .paragraphStyle: p]))
        l.attributedStringValue = s
    }

    private func gorunumuUygula() {
        Onboarding.editor?.applyAppearance()
        if let w = pencere { Pastel.temayaUydur(w) }
        onizlemeyiYaz()
        ornekler.forEach { $0.needsDisplay = true }
    }

    private func temaSec(_ ad: String) {
        Theme.themeName = ad
        gorunumuUygula()
    }

    @objc private func yaziSecildi(_ p: NSPopUpButton) {
        guard let t = p.selectedItem?.representedObject as? String else { return }
        Theme.fontTitle = t
        gorunumuUygula()
    }

    @objc private func sesSecildi(_ p: NSPopUpButton) {
        guard let id = p.selectedItem?.representedObject as? String else { return }
        KeySound.shared.packID = id
        KeySound.shared.preview()
    }

    @objc private func duzeySecildi(_ p: NSPopUpButton) {
        guard let v = p.selectedItem?.representedObject as? String else { return }
        KeySound.shared.volumeName = v
        KeySound.shared.preview()
    }

    // f2. Paketler: kişisel tercihe bağlı gruplar. Hiçbiri önceden işaretli gelmez (eski kurulumda
    // dinî öğeler zaten açıktı, orada açık görünür).
    private func paketlerSayfasi() -> NSView {
        let t = baslik(L("Paketler"))
        let m = metin(L("İstersen Sagitta'ya kişisel bir katman ekleyebilirsin. Hiçbiri zorunlu değil; sonra Ayarlar → Özellikler'den açıp kapatırsın."), boy: 14.5)
        var satirlar: [NSView] = []
        for (i, p) in Paket.allCases.enumerated() {
            let b = NSButton(checkboxWithTitle: "", target: self, action: #selector(paketDegisti(_:)))
            b.attributedTitle = NSAttributedString(string: "  " + p.title, attributes: [
                .font: Pastel.font(15), .foregroundColor: Theme.ink])
            b.state = p.isOn ? .on : .off
            b.tag = i
            b.translatesAutoresizingMaskIntoConstraints = false
            let d = soluk(p.detail)
            satirlar.append(Pastel.yigin([b, d], spacing: 4))
        }
        let y = Pastel.yigin([t, m] + satirlar, spacing: 14)
        y.setCustomSpacing(22, after: m)
        return y
    }

    @objc private func paketDegisti(_ b: NSButton) {
        Paket.allCases[b.tag].isOn = b.state == .on
    }

    // g. Klavye
    private func klavyeSayfasi() -> NSView {
        let t = baslik(L("Klavye"))
        let m = metin(L("Sagitta'nın kısayolları fn tuşuyla çalışır: fn'i basılı tut, harfe bas. ⌘ kısayollarına dokunmaz."), boy: 14.5)
        let liste = Kisayollar.fn
        let yari = (liste.count + 1) / 2
        let sol = Pastel.yigin(liste.prefix(yari).map { KisayolPaneli.satir($0, kapakGenisligi: 52) }, spacing: 6)
        let sag = Pastel.yigin(liste.dropFirst(yari).map { KisayolPaneli.satir($0, kapakGenisligi: 52) }, spacing: 6)
        let sutun = NSStackView(views: [sol, sag])
        sutun.orientation = .horizontal
        sutun.alignment = .top
        sutun.spacing = 24
        let oneri = metin(L("fn'e tek başına basınca macOS emoji ya da dikte penceresi açabilir. Bunu kapatmanı öneririz: Sistem Ayarları → Klavye → “🌐 tuşuna basınca” → Hiçbir şey yapma."), boy: 14)
        let ac = PastelDugme(L("Klavye ayarlarını aç"), tur: .ikincil) {
            let adresler = ["x-apple.systempreferences:com.apple.Keyboard-Settings.extension",
                            "x-apple.systempreferences:com.apple.preference.keyboard"]
            for a in adresler { if let u = URL(string: a), NSWorkspace.shared.open(u) { break } }
        }
        let y = Pastel.yigin([t, m, sutun, oneri, ac], spacing: 14)
        y.setCustomSpacing(20, after: sutun)
        return y
    }

    // h. Hazır
    private func hazirSayfasi() -> NSView {
        let t = baslik(L("Hazırsın"), ortala: true)
        let m = metin(L("İstersen küçük bir turla her şeyi birlikte deneyelim. Tur ayrı bir deneme yazısında olur; gerçek yazılarına dokunmaz ve sonunda istersen silinir."), ortala: true)
        let tur = PastelDugme(L("Tanıtım turunu başlat"), tur: .birincil) { [weak self] in self?.bitir(tur: true) }
        tur.keyEquivalent = "\r"
        let yaz = PastelDugme(L("Yazmaya başla"), tur: .ikincil) { [weak self] in self?.bitir(tur: false) }
        let s = soluk(L("Bu sihirbaza ve tura her zaman Yardım menüsünden dönebilirsin. Kılavuz: ⌘?"), ortala: true)
        let y = Pastel.yigin([t, m, Pastel.sira([yaz, tur], spacing: 12), s], spacing: 16, alignment: .centerX)
        y.setCustomSpacing(26, after: m)
        y.setCustomSpacing(26, after: y.arrangedSubviews[2])
        return y
    }

    private func bitir(tur: Bool) {
        // Paket seçimi açıkça yazılsın: "kurulum tamam" olunca varsayılan değişmesin.
        for p in Paket.allCases { p.isOn = p.isOn }
        Onboarding.kurulumTamam = true
        pencere?.close()
        if tur { Tween.after(0.45) { Onboarding.showTutorial() } }
        else {
            Tween.after(0.35) {
                Onboarding.editor?.window?.makeKeyAndOrderFront(nil)
                Onboarding.editor?.placeCursorAtEnd()
            }
        }
    }
}

// MARK: - Sayfa noktaları

/// Alttaki sayfa noktaları: o anki adım uzun, lavanta bir hap; ötekiler soluk.
final class SayfaNoktalari: NSView {
    let sayi: Int
    private var secili = 0
    var genislik: CGFloat { CGFloat(sayi - 1) * 14 + 22 }

    init(sayi: Int) {
        self.sayi = sayi
        super.init(frame: .zero)
        wantsLayer = true
    }
    required init?(coder: NSCoder) { fatalError() }

    func sec(_ i: Int) {
        guard i != secili else { return }
        secili = i
        let t = CATransition()
        t.type = .fade
        t.duration = 0.4
        layer?.add(t, forKey: "nokta")
        needsDisplay = true
    }

    override func draw(_ dirtyRect: NSRect) {
        var x: CGFloat = 0
        let lav = Theme.lavender, faint = Theme.faint
        for i in 0..<sayi {
            let w: CGFloat = i == secili ? 18 : 6
            let r = NSRect(x: x, y: (bounds.height - 6) / 2, width: w, height: 6)
            (i == secili ? lav.withAlphaComponent(0.85) : faint.withAlphaComponent(i < secili ? 0.55 : 0.3)).setFill()
            NSBezierPath(roundedRect: r, xRadius: 3, yRadius: 3).fill()
            x += w + 8
        }
    }
}

// MARK: - Renk örneği

/// Görünüm adımında tıklanabilir tema örneği: yuvarlak kâğıt, ortasında vurgu rengi.
final class RenkOrnegi: NSView {
    let palet: Palette?
    var secildi: ((String) -> Void)?
    var ad: String { palet?.name ?? Theme.automatic }
    /// Arayüz dilinde görünen ad; seçim ve karşılaştırma `ad` ile.
    var gorunenAd: String { Theme.gorunenAd(ad) }

    init(palet: Palette?) {
        self.palet = palet
        super.init(frame: .zero)
        translatesAutoresizingMaskIntoConstraints = false
        widthAnchor.constraint(equalToConstant: 54).isActive = true
        heightAnchor.constraint(equalToConstant: 60).isActive = true
        toolTip = gorunenAd
    }
    required init?(coder: NSCoder) { fatalError() }

    override func draw(_ dirtyRect: NSRect) {
        let c = NSRect(x: (bounds.width - 32) / 2, y: bounds.height - 38, width: 32, height: 32)
        let yol = NSBezierPath(ovalIn: c)
        if let p = palet {
            Theme.hex(p.paper).setFill(); yol.fill()
            Theme.hex(p.accent).setFill()
            NSBezierPath(ovalIn: c.insetBy(dx: 10, dy: 10)).fill()
        } else {
            // Otomatik: yarısı açık, yarısı koyu.
            let acik = Theme.palettes.first { !$0.dark } ?? Theme.palettes[0]
            let koyu = Theme.palettes.first { $0.dark } ?? Theme.palettes[Theme.palettes.count - 1]
            Theme.hex(acik.paper).setFill(); yol.fill()
            NSGraphicsContext.saveGraphicsState()
            yol.addClip()
            Theme.hex(koyu.paper).setFill()
            NSRect(x: c.midX, y: c.minY, width: c.width / 2, height: c.height).fill()
            NSGraphicsContext.restoreGraphicsState()
        }
        Theme.faint.withAlphaComponent(0.6).setStroke()
        yol.lineWidth = 0.7
        yol.stroke()
        if Theme.themeName == ad {
            Theme.lavender.setStroke()
            let halka = NSBezierPath(ovalIn: c.insetBy(dx: -3.5, dy: -3.5))
            halka.lineWidth = 1.6
            halka.stroke()
        }
        let p = NSMutableParagraphStyle()
        p.alignment = .center
        let s = NSAttributedString(string: gorunenAd, attributes: [
            .font: Pastel.ui(10.5), .foregroundColor: Theme.themeName == ad ? Theme.ink : Theme.faint, .paragraphStyle: p])
        s.draw(in: NSRect(x: -4, y: 0, width: bounds.width + 8, height: 15))
    }

    override func mouseDown(with event: NSEvent) { secildi?(ad) }
    override func resetCursorRects() { addCursorRect(bounds, cursor: .pointingHand) }
}
