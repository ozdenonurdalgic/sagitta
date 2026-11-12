import AppKit

final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    var editor: EditorController!
    private var monitor: Any?

    func applicationDidFinishLaunching(_ n: Notification) {
        Store.shared.prepare()
        _ = KeySound.shared
        buildMenu()
        editor = EditorController()
        editor.showWindow(nil)
        NSApp.activate(ignoringOtherApps: true)
        installKeys()
        Onboarding.runIfNeeded(editor)
    }

    // Ortak iskelet: menüler bu eylemleri çağırır (ajanlar içini doldurur).
    @objc func openSettings(_ sender: Any?) { SettingsWindow.shared.show() }
    @objc func openGuide(_ sender: Any?) { Help.showGuide() }
    @objc func openShortcuts(_ sender: Any?) { Help.showShortcuts() }
    @objc func openTutorial(_ sender: Any?) { Onboarding.showTutorial() }
    @objc func openSetup(_ sender: Any?) { Onboarding.showSetup() }
    @objc func openLicense(_ sender: Any?) { Onboarding.showLicense() }

    func applicationShouldTerminateAfterLastWindowClosed(_ s: NSApplication) -> Bool { true }

    func applicationShouldTerminate(_ s: NSApplication) -> NSApplication.TerminateReply {
        editor.finishAll { NSApp.reply(toApplicationShouldTerminate: true) }
        return .terminateLater
    }

    /// fn + S / I / Z / T / D. Standart ⌘ kısayollarına dokunmaz.
    private func installKeys() {
        monitor = NSEvent.addLocalMonitorForEvents(matching: [.keyDown, .keyUp]) { [weak self] e in
            guard let ed = self?.editor else { return e }
            let f = e.modifierFlags.intersection(.deviceIndependentFlagsMask)
            if !f.contains(.command) { KeySound.shared.handle(e) }
            guard e.type == .keyDown else { return e }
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
            default: return e
            }
        }
    }

    @objc func chooseKeySound(_ sender: NSMenuItem) {
        guard let id = sender.representedObject as? String else { return }
        KeySound.shared.packID = id
        KeySound.shared.preview()
    }

    @objc func chooseKeyVolume(_ sender: NSMenuItem) {
        guard let v = sender.representedObject as? String else { return }
        KeySound.shared.volumeName = v
        KeySound.shared.preview()
    }

    /// Kurallar menüsü her açılışta güncel listeden kurulur.
    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()
        if menu.title == "Dokunma sözlüğü" { buildTouchMenu(menu); return }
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
        let hint = menu.addItem(withTitle: "Yeni kural: daktiloda ⌫ ile not aç → “kural: /bs yazınca …”", action: nil, keyEquivalent: "")
        hint.isEnabled = false
        // Hazır kalıplar: silinemez, Özellikler'den kapatılır.
        menu.addItem(.separator())
        let ph = menu.addItem(withTitle: Feature.kaliplar.isOn ? "Hazır kalıplar" : "Hazır kalıplar (kapalı)", action: nil, keyEquivalent: "")
        ph.isEnabled = false
        for p in Phrases.items {
            let it = menu.addItem(withTitle: "   " + p.title, action: nil, keyEquivalent: "")
            it.isEnabled = false
        }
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
    }

    @objc func removeTouch(_ sender: NSMenuItem) {
        guard Touch.all.indices.contains(sender.tag) else { return }
        let a = NSAlert()
        a.messageText = "Sözlükten silinsin mi?"
        a.informativeText = Touch.all[sender.tag].title
        a.addButton(withTitle: "Sil")
        a.addButton(withTitle: "Vazgeç")
        if a.runModal() == .alertFirstButtonReturn { Touch.remove(at: sender.tag) }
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
        if item.action == #selector(toggleFeature(_:)) {
            item.state = (item.representedObject as? String).flatMap(Feature.init(rawValue:))?.isOn == true ? .on : .off
        } else if item.action == #selector(chooseKeySound(_:)) {
            item.state = (item.representedObject as? String) == KeySound.shared.packID ? .on : .off
        } else if item.action == #selector(chooseKeyVolume(_:)) {
            item.state = (item.representedObject as? String) == KeySound.shared.volumeName ? .on : .off
        }
        return true
    }

    private func buildMenu() {
        let main = NSMenu()

        let appItem = NSMenuItem()
        let appMenu = NSMenu()
        appMenu.addItem(withTitle: "Yazı Hakkında", action: #selector(NSApplication.orderFrontStandardAboutPanel(_:)), keyEquivalent: "")
        appMenu.addItem(.separator())
        appMenu.addItem(withTitle: "Ayarlar…", action: #selector(openSettings(_:)), keyEquivalent: ",").target = self
        appMenu.addItem(withTitle: "Lisans Sözleşmesi", action: #selector(openLicense(_:)), keyEquivalent: "").target = self
        appMenu.addItem(.separator())
        appMenu.addItem(withTitle: "Yazı'yı Gizle", action: #selector(NSApplication.hide(_:)), keyEquivalent: "h")
        appMenu.addItem(.separator())
        appMenu.addItem(withTitle: "Yazı'dan Çık", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        appItem.submenu = appMenu
        main.addItem(appItem)

        let fileItem = NSMenuItem()
        let fileMenu = NSMenu(title: "Dosya")
        fileMenu.addItem(withTitle: "Yeni Yazı", action: #selector(EditorController.newDocument(_:)), keyEquivalent: "n")
        fileMenu.addItem(.separator())
        fileMenu.addItem(withTitle: "Pencereyi Kapat", action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w")
        fileItem.submenu = fileMenu
        main.addItem(fileItem)

        let editItem = NSMenuItem()
        let editMenu = NSMenu(title: "Düzen")
        editMenu.addItem(withTitle: "Geri Al", action: Selector(("undo:")), keyEquivalent: "z")
        let redo = editMenu.addItem(withTitle: "Yinele", action: Selector(("redo:")), keyEquivalent: "z")
        redo.keyEquivalentModifierMask = [.command, .shift]
        editMenu.addItem(.separator())
        editMenu.addItem(withTitle: "Kes", action: #selector(NSText.cut(_:)), keyEquivalent: "x")
        editMenu.addItem(withTitle: "Kopyala", action: #selector(NSText.copy(_:)), keyEquivalent: "c")
        editMenu.addItem(withTitle: "Yapıştır", action: #selector(NSText.paste(_:)), keyEquivalent: "v")
        editMenu.addItem(withTitle: "Tümünü Seç", action: #selector(NSText.selectAll(_:)), keyEquivalent: "a")
        editMenu.addItem(.separator())
        let find = editMenu.addItem(withTitle: "Bul…", action: #selector(NSTextView.performFindPanelAction(_:)), keyEquivalent: "f")
        find.tag = Int(NSFindPanelAction.showFindPanel.rawValue)
        editItem.submenu = editMenu
        main.addItem(editItem)

        let writeItem = NSMenuItem()
        let writeMenu = NSMenu(title: "Yazı")
        writeMenu.addItem(withTitle: "Şimdi Düzelt          fn S", action: #selector(EditorController.checkNow(_:)), keyEquivalent: "")
        writeMenu.addItem(withTitle: "İlham Ver               fn I", action: #selector(EditorController.inspire(_:)), keyEquivalent: "")
        writeMenu.addItem(withTitle: "Claude'un Düzeltmesini Geri Al   fn Z", action: #selector(EditorController.undoClaude(_:)), keyEquivalent: "")
        writeMenu.addItem(.separator())
        writeMenu.addItem(withTitle: "Odak: Tam Ekran + Rahatsız Etme   fn T", action: #selector(EditorController.toggleFocusMode(_:)), keyEquivalent: "")
        writeMenu.addItem(withTitle: "Daktilo Modu (yalnızca ileri)   fn D", action: #selector(EditorController.toggleTypewriter(_:)), keyEquivalent: "")
        writeMenu.addItem(withTitle: "İskelet   fn O", action: #selector(EditorController.toggleOutline(_:)), keyEquivalent: "")
        writeMenu.addItem(withTitle: "Okur Gözü   fn R", action: #selector(EditorController.toggleReader(_:)), keyEquivalent: "")
        writeMenu.addItem(withTitle: "Sesli Oku   fn B", action: #selector(EditorController.toggleSpeech(_:)), keyEquivalent: "")
        writeMenu.addItem(withTitle: "Kesikler Defteri", action: #selector(EditorController.showCuts(_:)), keyEquivalent: "")
        writeMenu.addItem(withTitle: "Yazıyı Bitir (Temmet)", action: #selector(EditorController.finishPiece(_:)), keyEquivalent: "")
        writeMenu.addItem(.separator())
        let featItem = writeMenu.addItem(withTitle: "Özellikler", action: nil, keyEquivalent: "")
        let featMenu = NSMenu(title: "Özellikler")
        for (i, (g, list)) in Feature.groups.enumerated() {
            if i > 0 { featMenu.addItem(.separator()) }
            let h = featMenu.addItem(withTitle: g, action: nil, keyEquivalent: "")
            h.isEnabled = false
            for f in list {
                let it = featMenu.addItem(withTitle: f.title, action: #selector(toggleFeature(_:)), keyEquivalent: "")
                it.representedObject = f.rawValue
                it.target = self
            }
        }
        featItem.submenu = featMenu
        let rulesItem = writeMenu.addItem(withTitle: "Kurallar", action: nil, keyEquivalent: "")
        let rulesMenu = NSMenu(title: "Kurallar")
        rulesMenu.delegate = self
        rulesItem.submenu = rulesMenu
        let touchItem = writeMenu.addItem(withTitle: "Dokunma sözlüğü", action: nil, keyEquivalent: "")
        let touchMenu = NSMenu(title: "Dokunma sözlüğü")
        touchMenu.delegate = self
        touchItem.submenu = touchMenu
        writeMenu.addItem(.separator())
        let soundItem = writeMenu.addItem(withTitle: "Tuş Sesi", action: nil, keyEquivalent: "")
        let soundMenu = NSMenu(title: "Tuş Sesi")
        let offItem = soundMenu.addItem(withTitle: "Kapalı", action: #selector(chooseKeySound(_:)), keyEquivalent: "")
        offItem.representedObject = KeySound.off
        offItem.target = self
        soundMenu.addItem(.separator())
        for p in KeySound.packs {
            let it = soundMenu.addItem(withTitle: p.title, action: #selector(chooseKeySound(_:)), keyEquivalent: "")
            it.representedObject = p.id
            it.target = self
        }
        soundMenu.addItem(.separator())
        for (v, _) in KeySound.volumes {
            let it = soundMenu.addItem(withTitle: v, action: #selector(chooseKeyVolume(_:)), keyEquivalent: "")
            it.representedObject = v
            it.target = self
        }
        soundItem.submenu = soundMenu
        writeItem.submenu = writeMenu
        main.addItem(writeItem)

        let viewItem = NSMenuItem()
        let viewMenu = NSMenu(title: "Görünüm")
        let themeItem = viewMenu.addItem(withTitle: "Tema", action: nil, keyEquivalent: "")
        let themeMenu = NSMenu(title: "Tema")
        let auto = themeMenu.addItem(withTitle: "Otomatik (açık/koyu sisteme uyar)", action: #selector(EditorController.chooseTheme(_:)), keyEquivalent: "")
        auto.representedObject = Theme.automatic
        themeMenu.addItem(.separator())
        for p in Theme.palettes {
            let it = themeMenu.addItem(withTitle: p.name, action: #selector(EditorController.chooseTheme(_:)), keyEquivalent: "")
            it.representedObject = p.name
            it.image = Theme.swatch(p)
        }
        themeItem.submenu = themeMenu
        let fontItem = viewMenu.addItem(withTitle: "Yazı Tipi", action: nil, keyEquivalent: "")
        let fontMenu = NSMenu(title: "Yazı Tipi")
        for f in Theme.fonts {
            let it = fontMenu.addItem(withTitle: f.title, action: #selector(EditorController.chooseFont(_:)), keyEquivalent: "")
            it.representedObject = f.title
            if let font = f.make(14) { it.attributedTitle = NSAttributedString(string: f.title, attributes: [.font: font]) }
        }
        fontItem.submenu = fontMenu
        viewMenu.addItem(.separator())
        viewMenu.addItem(withTitle: "Büyüt", action: #selector(EditorController.biggerText(_:)), keyEquivalent: "+")
        viewMenu.addItem(withTitle: "Küçült", action: #selector(EditorController.smallerText(_:)), keyEquivalent: "-")
        viewMenu.addItem(withTitle: "Gerçek Boyut", action: #selector(EditorController.resetTextSize(_:)), keyEquivalent: "0")
        viewMenu.addItem(.separator())
        let side2 = viewMenu.addItem(withTitle: "Kenar Çubuğu", action: #selector(EditorController.toggleSidebarAnimated(_:)), keyEquivalent: "s")
        side2.keyEquivalentModifierMask = [.command, .control]
        viewItem.submenu = viewMenu
        main.addItem(viewItem)

        let winItem = NSMenuItem()
        let winMenu = NSMenu(title: "Pencere")
        winMenu.addItem(withTitle: "Küçült", action: #selector(NSWindow.performMiniaturize(_:)), keyEquivalent: "m")
        winItem.submenu = winMenu
        main.addItem(winItem)
        NSApp.windowsMenu = winMenu

        let helpItem = NSMenuItem()
        let helpMenu = NSMenu(title: "Yardım")
        helpMenu.addItem(withTitle: "Yazı Kılavuzu", action: #selector(openGuide(_:)), keyEquivalent: "?").target = self
        helpMenu.addItem(withTitle: "Klavye Kısayolları", action: #selector(openShortcuts(_:)), keyEquivalent: "").target = self
        helpMenu.addItem(.separator())
        helpMenu.addItem(withTitle: "Tanıtım Turu", action: #selector(openTutorial(_:)), keyEquivalent: "").target = self
        helpMenu.addItem(withTitle: "Kurulum Sihirbazı…", action: #selector(openSetup(_:)), keyEquivalent: "").target = self
        helpItem.submenu = helpMenu
        main.addItem(helpItem)
        NSApp.helpMenu = helpMenu

        NSApp.mainMenu = main
    }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.regular)
app.run()
