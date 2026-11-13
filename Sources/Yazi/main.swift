import AppKit

final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    /// Uygulamanın eski adıyla (Yazı, com.kemal.yazi) kaydedilmiş ayarları bir kez yeni alana taşır.
    /// Yazılar klasörü ve .yazi/ olduğu gibi kalır.
    static func eskiAyarlariTasi() {
        let d = UserDefaults.standard
        guard !d.bool(forKey: "tasindi"), Bundle.main.bundleIdentifier != "com.kemal.yazi" else { return }
        if let eski = UserDefaults.standard.persistentDomain(forName: "com.kemal.yazi") {
            for (k, v) in eski where d.object(forKey: k) == nil && !k.hasPrefix("NS") { d.set(v, forKey: k) }
        }
        d.set(true, forKey: "tasindi")
    }

    var editor: EditorController!
    private var monitor: Any?

    func applicationWillFinishLaunching(_ n: Notification) {
        Self.eskiAyarlariTasi()
        // Sistemin kendiliğinden eklediği Düzen öğelerini kapat; kendi Türkçe öğelerimizi koyuyoruz.
        UserDefaults.standard.register(defaults: [
            "NSDisabledDictationMenuItem": true,
            "NSDisabledCharacterPaletteMenuItem": true,
            "daktilo": true,   // İleri mod varsayılan açık (anahtar eski adıyla kalır)
        ])
    }

    func applicationDidFinishLaunching(_ n: Notification) {
        signal(SIGPIPE, SIG_IGN)   // alt süreç (claude, git) erken kapanırsa uygulama düşmesin
        Store.shared.prepare()
        _ = KeySound.shared
        buildMenu()
        editor = EditorController()
        editor.showWindow(nil)
        NSApp.activate(ignoringOtherApps: true)
        installKeys()
        Muzik.shared.hazirla()
        Onboarding.runIfNeeded(editor)
    }

    // Ortak iskelet: menüler bu eylemleri çağırır (ajanlar içini doldurur).
    @objc func openSettings(_ sender: Any?) { SettingsWindow.shared.show() }
    @objc func openAbout(_ sender: Any?) { AboutWindow.shared.show() }
    @objc func openGuide(_ sender: Any?) { Help.showGuide() }
    @objc func openShortcuts(_ sender: Any?) { Help.showShortcuts() }
    @objc func openTutorial(_ sender: Any?) { Onboarding.showTutorial() }
    @objc func openSetup(_ sender: Any?) { Onboarding.showSetup() }
    @objc func openLicense(_ sender: Any?) { Onboarding.showLicense() }
    @objc func revealFolder(_ sender: Any?) {
        NSWorkspace.shared.activateFileViewerSelecting([Store.shared.root])
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ s: NSApplication) -> Bool { true }

    func applicationShouldTerminate(_ s: NSApplication) -> NSApplication.TerminateReply {
        editor.finishAll { NSApp.reply(toApplicationShouldTerminate: true) }
        return .terminateLater
    }

    @objc func toggleMusic(_ sender: Any?) {
        let m = Muzik.shared
        m.degistir()
        let ne = m.mod == "otomatik" ? "otomatik" : (Duygu(rawValue: m.mod)?.baslik.lowercased() ?? "")
        editor?.status.show(m.acik ? "müzik: \(ne) · fn M kapatır" : "müzik kapandı", for: 3)
    }

    @objc func chooseMusicMode(_ sender: NSMenuItem) {
        guard let v = sender.representedObject as? String else { return }
        Muzik.shared.mod = v
        if !Muzik.shared.acik { toggleMusic(nil) }
    }

    @objc func chooseMusicVolume(_ sender: NSMenuItem) {
        guard let v = sender.representedObject as? String else { return }
        Muzik.shared.duzeyAdi = v
    }

    @objc func toggleMusicClaude(_ sender: NSMenuItem) { Muzik.shared.claudeDuygu.toggle() }
    @objc func toggleMusicRain(_ sender: NSMenuItem) { Muzik.shared.yagmur.toggle() }
    @objc func toggleMusicLocal(_ sender: NSMenuItem) { Muzik.shared.yerelModel.toggle() }
    @objc func showMusicCode(_ sender: Any?) { MuzikKodPenceresi.shared.goster() }
    @objc func toggleOwnCode(_ sender: NSMenuItem) {
        Muzik.shared.kendiKod.toggle()
        if Muzik.shared.kendiKod, !Muzik.shared.acik { toggleMusic(nil) }
    }
    @objc func openMusicCode(_ sender: Any?) {
        Muzik.shared.kodDosyasiHazirla()
        NSWorkspace.shared.open(Muzik.shared.kodDosyasi)
    }

    /// fn + S / I / Z / T / D / O / R / B / M. Standart ⌘ kısayollarına dokunmaz.
    private func installKeys() {
        monitor = NSEvent.addLocalMonitorForEvents(matching: [.keyDown, .keyUp]) { [weak self] e in
            guard let ed = self?.editor else { return e }
            let f = e.modifierFlags.intersection(.deviceIndependentFlagsMask)
            if !f.contains(.command) { KeySound.shared.handle(e) }
            guard e.type == .keyDown else { return e }
            // Zemin yazıya tepki versin (dalga kabarır, su halkası, mürekkep damlası); oklar ve kısayollar sayılmaz.
            if f.intersection([.command, .control, .function]).isEmpty, e.window === ed.window {
                ed.zemin.nudge()
                Muzik.shared.yazildi(e)
            }
            if e.keyCode == 53, f.isEmpty, ed.dismissCard() { return nil }   // Esc: ilham kartını kapat
            if e.keyCode == 49, f.isEmpty, ed.pauseSpeech() { return nil }   // boşluk: sesli okumayı duraklat
            guard f.contains(.function), f.intersection([.command, .control, .option]).isEmpty else { return e }
            switch e.keyCode {
            case 1:  ed.checkNow();        return nil   // S
            case 34: ed.inspire();         return nil   // I
            case 6:  ed.undoClaude();      return nil   // Z
            case 17: ed.toggleFocusMode(); return nil   // T
            case 2:  ed.toggleTypewriter(); return nil   // D
            case 31: ed.toggleOutline();   return nil   // O
            case 15: ed.toggleReader();    return nil   // R
            case 11: ed.toggleSpeech();    return nil   // B
            case 46: self?.toggleMusic(nil); return nil  // M
            default: return e
            }
        }
    }

    @objc func chooseKeySound(_ sender: NSMenuItem) {
        guard let id = sender.representedObject as? String else { return }
        KeySound.shared.packID = id
        KeySound.shared.preview()
    }

    @objc func chooseZemin(_ sender: NSMenuItem) {
        guard let id = sender.representedObject as? String else { return }
        Zemin.secili = Zemin(rawValue: id)
    }

    @objc func toggleUniformSound(_ sender: NSMenuItem) {
        KeySound.shared.uniform.toggle()
        KeySound.shared.preview()
    }

    @objc func chooseKeyVolume(_ sender: NSMenuItem) {
        guard let v = sender.representedObject as? String else { return }
        KeySound.shared.volumeName = v
        KeySound.shared.preview()
    }

    // MARK: - Kurallar ve dokunma sözlüğü (her açılışta güncel listeden kurulur)

    private static let rulesMenuID = NSUserInterfaceItemIdentifier("kurallar")
    private static let touchMenuID = NSUserInterfaceItemIdentifier("dokunma")

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()
        if menu.identifier == Self.touchMenuID { buildTouchMenu(menu); return }
        if Rules.all.isEmpty {
            let it = menu.addItem(withTitle: "Henüz kural yok", action: nil, keyEquivalent: "")
            it.isEnabled = false
        }
        for (i, r) in Rules.all.enumerated() {
            let it = menu.addItem(withTitle: r.title, action: #selector(removeRule(_:)), keyEquivalent: "")
            it.tag = i
            it.target = self
            it.toolTip = "Silmek için tıkla"
        }
        menu.addItem(.separator())
        let hint = menu.addItem(withTitle: "Yeni kural: İleri modda ⌫ ile not aç → “kural: /sy yazınca …”", action: nil, keyEquivalent: "")
        hint.isEnabled = false
        // Hazır kalıplar: silinemez, Özellikler'den kapatılır.
        menu.addItem(.separator())
        menu.addItem(.sectionHeader(title: Paket.dini.isOn ? "Hazır kalıplar (Dinî paket)" : "Hazır kalıplar (Dinî paket kapalı)"))
        for p in Phrases.items {
            let it = menu.addItem(withTitle: p.title, action: nil, keyEquivalent: "")
            it.indentationLevel = 1
            it.isEnabled = false
        }
        menu.addItem(.separator())
        menu.addItem(withTitle: "Ayarlarda Düzenle…", action: #selector(openSettingsRules(_:)), keyEquivalent: "").target = self
    }

    /// Dokunma sözlüğü: fn+Z ile geri alınan düzeltmeler; tıklayınca silinir.
    private func buildTouchMenu(_ menu: NSMenu) {
        if Touch.all.isEmpty {
            let it = menu.addItem(withTitle: "Henüz yok (fn Z ile geri alınanlar buraya yazılır)", action: nil, keyEquivalent: "")
            it.isEnabled = false
        }
        for (i, p) in Touch.all.enumerated() {
            let it = menu.addItem(withTitle: p.title, action: #selector(removeTouch(_:)), keyEquivalent: "")
            it.tag = i
            it.target = self
            it.toolTip = "Silmek için tıkla: Claude bunu yine düzeltebilir"
        }
        if !Feature.dokunma.isOn {
            menu.addItem(.separator())
            let off = menu.addItem(withTitle: "Özellik kapalı: liste şu an uygulanmıyor", action: nil, keyEquivalent: "")
            off.isEnabled = false
        }
        menu.addItem(.separator())
        menu.addItem(withTitle: "Ayarlarda Düzenle…", action: #selector(openSettingsRules(_:)), keyEquivalent: "").target = self
    }

    @objc func openSettingsRules(_ sender: Any?) { SettingsWindow.shared.show(tab: .claude) }
    @objc func openSettingsAppearance(_ sender: Any?) { SettingsWindow.shared.show(tab: .gorunum) }

    @objc func removeTouch(_ sender: NSMenuItem) {
        guard Touch.all.indices.contains(sender.tag) else { return }
        let a = NSAlert()
        a.messageText = "Sözlükten silinsin mi?"
        a.informativeText = Touch.all[sender.tag].title
        a.addButton(withTitle: "Sil")
        a.addButton(withTitle: "Vazgeç")
        if a.runModal() == .alertFirstButtonReturn { Touch.remove(at: sender.tag) }
    }

    @objc func togglePaket(_ sender: NSMenuItem) {
        guard let raw = sender.representedObject as? String, let p = Paket(rawValue: raw) else { return }
        p.isOn.toggle()
    }

    @objc func toggleFeature(_ sender: NSMenuItem) {
        guard let raw = sender.representedObject as? String, let f = Feature(rawValue: raw) else { return }
        f.isOn.toggle()
    }

    @objc func removeRule(_ sender: NSMenuItem) {
        guard Rules.all.indices.contains(sender.tag) else { return }
        let a = NSAlert()
        a.messageText = "Bu kural silinsin mi?"
        a.informativeText = Rules.all[sender.tag].title
        a.addButton(withTitle: "Sil")
        a.addButton(withTitle: "Vazgeç")
        if a.runModal() == .alertFirstButtonReturn { Rules.remove(at: sender.tag) }
    }

    func validateMenuItem(_ item: NSMenuItem) -> Bool {
        if item.action == #selector(togglePaket(_:)) {
            item.state = (item.representedObject as? String).flatMap(Paket.init(rawValue:))?.isOn == true ? .on : .off
        } else if item.action == #selector(toggleFeature(_:)) {
            item.state = (item.representedObject as? String).flatMap(Feature.init(rawValue:))?.isOn == true ? .on : .off
        } else if item.action == #selector(chooseKeySound(_:)) {
            item.state = (item.representedObject as? String) == KeySound.shared.packID ? .on : .off
        } else if item.action == #selector(chooseZemin(_:)) {
            item.state = (item.representedObject as? String) == Zemin.seciliID ? .on : .off
        } else if item.action == #selector(toggleUniformSound(_:)) {
            item.state = KeySound.shared.uniform ? .on : .off
        } else if item.action == #selector(chooseKeyVolume(_:)) {
            item.state = (item.representedObject as? String) == KeySound.shared.volumeName ? .on : .off
        } else if item.action == #selector(toggleMusic(_:)) {
            item.state = Muzik.shared.acik ? .on : .off
        } else if item.action == #selector(chooseMusicMode(_:)) {
            item.state = (item.representedObject as? String) == Muzik.shared.mod ? .on : .off
        } else if item.action == #selector(chooseMusicVolume(_:)) {
            item.state = (item.representedObject as? String) == Muzik.shared.duzeyAdi ? .on : .off
        } else if item.action == #selector(toggleMusicClaude(_:)) {
            item.state = Muzik.shared.claudeDuygu ? .on : .off
        } else if item.action == #selector(toggleMusicRain(_:)) {
            item.state = Muzik.shared.yagmur ? .on : .off
        } else if item.action == #selector(toggleMusicLocal(_:)) {
            item.state = Muzik.shared.yerelModel && MuzikBesteci.shared.kullanilabilir ? .on : .off
            return MuzikBesteci.shared.kullanilabilir
        } else if item.action == #selector(toggleOwnCode(_:)) {
            item.state = Muzik.shared.kendiKod ? .on : .off
        }
        return true
    }

    // MARK: - Menü çubuğu

    /// Sağa yaslı kısayol ipucu ("fn S") olan menü öğesi; ipucu düz metin değil, sekme durağıyla hizalanır.
    private final class HintItem: NSMenuItem {
        var hint = ""
    }

    private func item(_ title: String, _ action: Selector?, key: String = "",
                      mods: NSEvent.ModifierFlags = .command, target: AnyObject? = nil) -> NSMenuItem {
        let it = NSMenuItem(title: title, action: action, keyEquivalent: key)
        if !key.isEmpty { it.keyEquivalentModifierMask = mods }
        it.target = target
        return it
    }

    private func hinted(_ title: String, _ hint: String, _ action: Selector) -> NSMenuItem {
        let it = HintItem(title: title, action: action, keyEquivalent: "")
        it.hint = hint
        return it
    }

    /// Menüdeki bütün ipuçlarını aynı sağ kenara hizalar (en uzun başlığa göre).
    private func alignHints(in menu: NSMenu) {
        let font = NSFont.menuFont(ofSize: 0)
        let hints = menu.items.compactMap { $0 as? HintItem }
        guard !hints.isEmpty else { return }
        func width(_ s: String) -> CGFloat { (s as NSString).size(withAttributes: [.font: font]).width }
        let titleW = menu.items.filter { !$0.isSeparatorItem }.map { width($0.title) }.max() ?? 0
        let hintW = hints.map { width($0.hint) }.max() ?? 0
        let stop = ceil(titleW + 44 + hintW)
        let p = NSMutableParagraphStyle()
        p.tabStops = [NSTextTab(textAlignment: .right, location: stop)]
        for it in hints {
            let s = NSMutableAttributedString(string: it.title + "\t", attributes: [.font: font, .paragraphStyle: p])
            // Renk verilmiyor: seçiliyken menü ipucunu da başlıkla birlikte çevirir (yerel kısayollar gibi).
            s.append(NSAttributedString(string: it.hint, attributes: [
                .font: font, .paragraphStyle: p, .kern: 0.4,
            ]))
            it.attributedTitle = s
        }
    }

    private func submenu(_ title: String, in parent: NSMenu, _ fill: (NSMenu) -> Void) {
        let it = parent.addItem(withTitle: title, action: nil, keyEquivalent: "")
        let m = NSMenu(title: title)
        fill(m)
        it.submenu = m
    }

    private func buildMenu() {
        let main = NSMenu()
        func top(_ title: String, _ fill: (NSMenu) -> Void) -> NSMenu {
            let it = NSMenuItem()
            let m = NSMenu(title: title)
            fill(m)
            it.submenu = m
            main.addItem(it)
            return m
        }

        // Sagitta (uygulama menüsü)
        _ = top("Sagitta") { m in
            m.addItem(item("Sagitta Hakkında", #selector(openAbout(_:)), target: self))
            m.addItem(.separator())
            m.addItem(item("Ayarlar…", #selector(openSettings(_:)), key: ",", target: self))
            m.addItem(item("Lisans Sözleşmesi", #selector(openLicense(_:)), target: self))
            m.addItem(.separator())
            let services = NSMenu(title: "Hizmetler")
            m.addItem(withTitle: "Hizmetler", action: nil, keyEquivalent: "").submenu = services
            NSApp.servicesMenu = services
            m.addItem(.separator())
            m.addItem(item("Sagitta'yı Gizle", #selector(NSApplication.hide(_:)), key: "h"))
            m.addItem(item("Diğerlerini Gizle", #selector(NSApplication.hideOtherApplications(_:)), key: "h", mods: [.command, .option]))
            m.addItem(item("Tümünü Göster", #selector(NSApplication.unhideAllApplications(_:))))
            m.addItem(.separator())
            m.addItem(item("Sagitta'dan Çık", #selector(NSApplication.terminate(_:)), key: "q"))
        }

        // Dosya
        _ = top("Dosya") { m in
            m.addItem(item("Yeni Yazı", #selector(EditorController.newDocument(_:)), key: "n"))
            m.addItem(.separator())
            m.addItem(item("Yazılar Klasörünü Finder'da Göster", #selector(revealFolder(_:)), target: self))
            m.addItem(.separator())
            m.addItem(item("Dışa Aktar…", #selector(EditorController.exportPiece(_:)), key: "e", mods: [.command, .shift]))
            m.addItem(item("Yazdır…", #selector(EditorController.printPiece(_:)), key: "p"))
            m.addItem(.separator())
            m.addItem(item("Yazıyı Bitir (Temmet)", #selector(EditorController.finishPiece(_:))))
            m.addItem(.separator())
            m.addItem(item("Kapat", #selector(NSWindow.performClose(_:)), key: "w"))
        }

        // Düzen (Yazım ve Dilbilgisi bilerek yok: düzeltmeyi Claude yapar)
        _ = top("Düzen") { m in
            m.addItem(item("Geri Al", #selector(YaziTextView.undo(_:)), key: "z"))
            m.addItem(item("Yinele", #selector(YaziTextView.redo(_:)), key: "z", mods: [.command, .shift]))
            m.addItem(.separator())
            m.addItem(item("Kes", #selector(NSText.cut(_:)), key: "x"))
            m.addItem(item("Kopyala", #selector(NSText.copy(_:)), key: "c"))
            m.addItem(item("Yapıştır", #selector(NSText.paste(_:)), key: "v"))
            m.addItem(item("Sil", #selector(NSText.delete(_:))))
            m.addItem(item("Tümünü Seç", #selector(NSText.selectAll(_:)), key: "a"))
            m.addItem(.separator())
            submenu("Bul", in: m) { f in
                func finder(_ t: String, _ a: NSTextFinder.Action, _ k: String, _ mods: NSEvent.ModifierFlags = .command) {
                    let it = item(t, #selector(NSResponder.performTextFinderAction(_:)), key: k, mods: mods)
                    it.tag = a.rawValue
                    f.addItem(it)
                }
                finder("Bul…", .showFindInterface, "f")
                finder("Bul ve Değiştir…", .showReplaceInterface, "f", [.command, .option])
                finder("Sonrakini Bul", .nextMatch, "g")
                finder("Öncekini Bul", .previousMatch, "g", [.command, .shift])
                finder("Seçimi Bulmak İçin Kullan", .setSearchString, "e")
                f.addItem(item("Seçime Git", #selector(NSText.centerSelectionInVisibleArea(_:)), key: "j"))
            }
            m.addItem(.separator())
            m.addItem(item("Emoji ve Simgeler", #selector(NSApplication.orderFrontCharacterPalette(_:)), key: " ", mods: [.command, .control]))
        }

        // Görünüm
        _ = top("Görünüm") { m in
            submenu("Tema", in: m) { t in
                let auto = t.addItem(withTitle: "Otomatik (açık/koyu sisteme uyar)", action: #selector(EditorController.chooseTheme(_:)), keyEquivalent: "")
                auto.representedObject = Theme.automatic
                for (title, group) in [("Açık", Theme.lightPalettes), ("Koyu", Theme.darkPalettes)] {
                    t.addItem(.separator())
                    t.addItem(.sectionHeader(title: title))
                    for p in group {
                        let it = t.addItem(withTitle: p.name, action: #selector(EditorController.chooseTheme(_:)), keyEquivalent: "")
                        it.representedObject = p.name
                        it.image = Theme.swatch(p)
                    }
                }
            }
            submenu("Yazı Tipi", in: m) { fm in
                for f in Theme.fonts {
                    let it = fm.addItem(withTitle: f.title, action: #selector(EditorController.chooseFont(_:)), keyEquivalent: "")
                    it.representedObject = f.title
                    if let font = f.make(14) { it.attributedTitle = NSAttributedString(string: f.title, attributes: [.font: font]) }
                }
            }
            submenu("Zemin", in: m) { z in
                let off = z.addItem(withTitle: "Kapalı", action: #selector(chooseZemin(_:)), keyEquivalent: "")
                off.representedObject = Zemin.kapali
                off.target = self
                z.addItem(.separator())
                for v in Zemin.allCases {
                    let it = z.addItem(withTitle: v.title, action: #selector(chooseZemin(_:)), keyEquivalent: "")
                    it.representedObject = v.rawValue
                    it.target = self
                    it.toolTip = v.note
                }
                z.addItem(.separator())
                z.addItem(item("Zemin Ayarları…", #selector(openSettingsAppearance(_:)), target: self))
            }
            m.addItem(.separator())
            m.addItem(item("Büyüt", #selector(EditorController.biggerText(_:)), key: "+"))
            // ABD klavyesinde ⌘= de büyütsün (görünmez öğe).
            let eq = item("Büyüt", #selector(EditorController.biggerText(_:)), key: "=")
            eq.isHidden = true
            eq.allowsKeyEquivalentWhenHidden = true
            m.addItem(eq)
            m.addItem(item("Küçült", #selector(EditorController.smallerText(_:)), key: "-"))
            m.addItem(item("Gerçek Boyut", #selector(EditorController.resetTextSize(_:)), key: "0"))
            m.addItem(.separator())
            m.addItem(item("Kenar Çubuğu", #selector(EditorController.toggleSidebarAnimated(_:)), key: "s", mods: [.command, .control]))
            m.addItem(.separator())
            m.addItem(item("Tam Ekran", #selector(NSWindow.toggleFullScreen(_:)), key: "f", mods: [.command, .control]))
        }

        // Yaz: fn kısayollu yazı eylemleri
        _ = top("Yaz") { m in
            m.addItem(.sectionHeader(title: "Claude"))
            m.addItem(hinted("Şimdi Düzelt", "fn S", #selector(EditorController.checkNow(_:))))
            m.addItem(hinted("İlham Ver", "fn I", #selector(EditorController.inspire(_:))))
            m.addItem(hinted("Düzeltmeyi Geri Al", "fn Z", #selector(EditorController.undoClaude(_:))))
            m.addItem(.separator())
            m.addItem(.sectionHeader(title: "Modlar"))
            m.addItem(hinted("İleri Mod", "fn D", #selector(EditorController.toggleTypewriter(_:))))
            m.addItem(hinted("Okur Gözü", "fn R", #selector(EditorController.toggleReader(_:))))
            m.addItem(hinted("Odak: Tam Ekran ve Rahatsız Etme", "fn T", #selector(EditorController.toggleFocusMode(_:))))
            m.addItem(.separator())
            m.addItem(.sectionHeader(title: "Gözden geçirme"))
            m.addItem(hinted("İskelet", "fn O", #selector(EditorController.toggleOutline(_:))))
            m.addItem(hinted("Sesli Oku", "fn B", #selector(EditorController.toggleSpeech(_:))))
            m.addItem(item("Kesikler Defteri", #selector(EditorController.showCuts(_:))))
            m.addItem(.separator())
            m.addItem(.sectionHeader(title: "Sözlükler"))
            let rules = m.addItem(withTitle: "Kurallar", action: nil, keyEquivalent: "")
            let rulesMenu = NSMenu(title: "Kurallar")
            rulesMenu.identifier = Self.rulesMenuID
            rulesMenu.delegate = self
            rules.submenu = rulesMenu
            let touch = m.addItem(withTitle: "Dokunma Sözlüğü", action: nil, keyEquivalent: "")
            let touchMenu = NSMenu(title: "Dokunma Sözlüğü")
            touchMenu.identifier = Self.touchMenuID
            touchMenu.delegate = self
            touch.submenu = touchMenu
            m.addItem(.separator())
            submenu("Tuş Sesi", in: m) { s in
                let off = s.addItem(withTitle: "Kapalı", action: #selector(chooseKeySound(_:)), keyEquivalent: "")
                off.representedObject = KeySound.off
                off.target = self
                s.addItem(.separator())
                for p in KeySound.packs {
                    let it = s.addItem(withTitle: p.title, action: #selector(chooseKeySound(_:)), keyEquivalent: "")
                    it.representedObject = p.id
                    it.target = self
                }
                s.addItem(.separator())
                s.addItem(.sectionHeader(title: "Ses düzeyi"))
                for (v, _) in KeySound.volumes {
                    let it = s.addItem(withTitle: v, action: #selector(chooseKeyVolume(_:)), keyEquivalent: "")
                    it.representedObject = v
                    it.target = self
                }
                s.addItem(.separator())
                s.addItem(withTitle: "Her tuşta aynı ses", action: #selector(toggleUniformSound(_:)), keyEquivalent: "").target = self
            }
            submenu("Müzik", in: m) { s in
                let ac = hinted("Müzik Çal", "fn M", #selector(toggleMusic(_:)))
                ac.target = self
                s.addItem(ac)
                s.addItem(.separator())
                s.addItem(.sectionHeader(title: "Ruh hâli"))
                let oto = s.addItem(withTitle: "Otomatik (yazma hızı ve duygudan)", action: #selector(chooseMusicMode(_:)), keyEquivalent: "")
                oto.representedObject = "otomatik"
                oto.target = self
                for d in Duygu.allCases {
                    let it = s.addItem(withTitle: d.baslik, action: #selector(chooseMusicMode(_:)), keyEquivalent: "")
                    it.representedObject = d.rawValue
                    it.target = self
                }
                s.addItem(.separator())
                s.addItem(.sectionHeader(title: "Ses düzeyi"))
                for (v, _) in Muzik.duzeyler {
                    let it = s.addItem(withTitle: v, action: #selector(chooseMusicVolume(_:)), keyEquivalent: "")
                    it.representedObject = v
                    it.target = self
                }
                s.addItem(.separator())
                s.addItem(withTitle: "Yağmur dokusu", action: #selector(toggleMusicRain(_:)), keyEquivalent: "").target = self
                s.addItem(withTitle: "Yerel model ezgi önersin (cihaz içi)", action: #selector(toggleMusicLocal(_:)), keyEquivalent: "").target = self
                s.addItem(withTitle: "Duyguyu Claude seçsin (haiku, birkaç dakikada bir)", action: #selector(toggleMusicClaude(_:)), keyEquivalent: "").target = self
                s.addItem(.separator())
                s.addItem(.sectionHeader(title: "Tidal kodu"))
                s.addItem(withTitle: "Çalan Kodu Göster", action: #selector(showMusicCode(_:)), keyEquivalent: "").target = self
                s.addItem(withTitle: "Kendi Kodumu Çal", action: #selector(toggleOwnCode(_:)), keyEquivalent: "").target = self
                s.addItem(withTitle: "Kod Dosyasını Aç…", action: #selector(openMusicCode(_:)), keyEquivalent: "").target = self
                alignHints(in: s)
            }
            submenu("Özellikler", in: m) { fm in
                fm.addItem(.sectionHeader(title: "Paketler"))
                for p in Paket.allCases {
                    let it = fm.addItem(withTitle: p.title, action: #selector(togglePaket(_:)), keyEquivalent: "")
                    it.representedObject = p.rawValue
                    it.target = self
                }
                for (g, list) in Feature.groups {
                    fm.addItem(.separator())
                    fm.addItem(.sectionHeader(title: g))
                    for f in list {
                        let it = fm.addItem(withTitle: f.title, action: #selector(toggleFeature(_:)), keyEquivalent: "")
                        it.representedObject = f.rawValue
                        it.target = self
                    }
                }
            }
            alignHints(in: m)
        }

        // Pencere
        let winMenu = top("Pencere") { m in
            m.addItem(item("Küçült", #selector(NSWindow.performMiniaturize(_:)), key: "m"))
            m.addItem(item("Yakınlaştır", #selector(NSWindow.performZoom(_:))))
            m.addItem(.separator())
            m.addItem(item("Tümünü Öne Getir", #selector(NSApplication.arrangeInFront(_:))))
        }
        NSApp.windowsMenu = winMenu

        // Yardım
        let helpMenu = top("Yardım") { m in
            m.addItem(item("Sagitta Kılavuzu", #selector(openGuide(_:)), key: "?", target: self))
            m.addItem(item("Klavye Kısayolları", #selector(openShortcuts(_:)), target: self))
            m.addItem(.separator())
            m.addItem(item("Tanıtım Turu", #selector(openTutorial(_:)), target: self))
            m.addItem(item("Kurulum Sihirbazı…", #selector(openSetup(_:)), target: self))
        }
        NSApp.helpMenu = helpMenu

        NSApp.mainMenu = main
    }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.regular)
app.run()
