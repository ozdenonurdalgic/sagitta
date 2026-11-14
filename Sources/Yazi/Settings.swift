import AppKit

// MARK: - Sekmeler

enum SettingsTab: String, CaseIterable {
    case genel, gorunum, claude, sesler, ozellikler, kisayollar

    var title: String {
        switch self {
        case .genel: return L("Genel")
        case .gorunum: return L("Görünüm")
        case .claude: return L("Yazım & Claude")
        case .sesler: return L("Sesler")
        case .ozellikler: return L("Özellikler")
        case .kisayollar: return L("Kısayollar")
        }
    }

    var symbol: String {
        switch self {
        case .genel: return "gearshape"
        case .gorunum: return "paintpalette"
        case .claude: return "sparkles"
        case .sesler: return "speaker.wave.2"
        case .ozellikler: return "switch.2"
        case .kisayollar: return "keyboard"
        }
    }

    var id: NSToolbarItem.Identifier { NSToolbarItem.Identifier("ayar." + rawValue) }
}

/// Ayarlar penceresi (⌘,). Menüdeki seçimlerle aynı UserDefaults anahtarlarını kullanır;
/// biri değişince öteki de kendini günceller.
final class SettingsWindow: NSObject, NSWindowDelegate, NSToolbarDelegate {
    static let shared = SettingsWindow()

    static let width: CGFloat = 620
    private static let maxHeight: CGFloat = 660
    private static let tabKey = "ayarlarSekme"

    private var window: YumusakPencere?
    private let container = PaperView(color: Theme.paper)
    private var panes: [SettingsTab: SettingsPane] = [:]
    private(set) var tab: SettingsTab = .genel
    private var signature = ""
    private var refreshQueued = false

    var editor: EditorController? { (NSApp.delegate as? AppDelegate)?.editor }

    private override init() {
        super.init()
        NotificationCenter.default.addObserver(forName: UserDefaults.didChangeNotification, object: nil,
                                               queue: .main) { [weak self] _ in self?.queueRefresh() }
        NotificationCenter.default.addObserver(forName: Feature.changed, object: nil,
                                               queue: .main) { [weak self] _ in self?.queueRefresh() }
        NotificationCenter.default.addObserver(forName: Paket.changed, object: nil,
                                               queue: .main) { [weak self] _ in self?.queueRefresh() }
    }

    func show(tab wanted: SettingsTab? = nil) {
        if window == nil { build() }
        guard let w = window else { return }
        let t = wanted ?? SettingsTab(rawValue: UserDefaults.standard.string(forKey: Self.tabKey) ?? "") ?? .genel
        applyAppearance(animated: false)
        if !w.isVisible {
            select(t, animated: false)
            w.center()
            w.alphaValue = 0
            w.makeKeyAndOrderFront(nil)
            NSAnimationContext.runAnimationGroup { ctx in
                ctx.duration = 0.35
                ctx.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
                w.animator().alphaValue = 1
            }
        } else {
            select(t, animated: true)
            w.makeKeyAndOrderFront(nil)
        }
        panes[tab]?.refresh()
    }

    private func build() {
        let w = YumusakPencere(contentRect: NSRect(x: 0, y: 0, width: Self.width, height: 420),
                             styleMask: [.titled, .closable], backing: .buffered, defer: false)
        w.isReleasedWhenClosed = false
        w.identifier = NSUserInterfaceItemIdentifier("ayarlar")   // tanıtım turu bu pencereyi tanır
        w.titlebarAppearsTransparent = true
        w.toolbarStyle = .preference
        w.delegate = self
        let tb = NSToolbar(identifier: "YaziAyarlar")
        tb.delegate = self
        tb.displayMode = .iconAndLabel
        tb.allowsUserCustomization = false
        w.toolbar = tb
        container.wantsLayer = true
        w.contentView = container
        window = w
        signature = Self.currentSignature()
    }

    // MARK: Sekme geçişi: içerik söner/belirir, pencere boyu yumuşakça uyar.

    @objc private func toolbarClicked(_ sender: NSToolbarItem) {
        guard let t = SettingsTab.allCases.first(where: { $0.id == sender.itemIdentifier }) else { return }
        select(t, animated: true)
    }

    func select(_ t: SettingsTab, animated: Bool) {
        guard let w = window else { return }
        let pane = panes[t] ?? t.makePane(self)
        panes[t] = pane
        let old = container.subviews.first
        guard old !== pane.view else { return }
        tab = t
        UserDefaults.standard.set(t.rawValue, forKey: Self.tabKey)
        w.toolbar?.selectedItemIdentifier = t.id
        w.title = t.title
        pane.refresh()

        if animated {
            let tr = CATransition()
            tr.type = .fade
            tr.duration = 0.3
            tr.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
            container.layer?.add(tr, forKey: "sekme")
        }
        old?.removeFromSuperview()
        pane.view.translatesAutoresizingMaskIntoConstraints = false
        container.addSubview(pane.view)
        NSLayoutConstraint.activate([
            pane.view.leadingAnchor.constraint(equalTo: container.leadingAnchor),
            pane.view.trailingAnchor.constraint(equalTo: container.trailingAnchor),
            pane.view.topAnchor.constraint(equalTo: container.topAnchor),
            pane.view.bottomAnchor.constraint(equalTo: container.bottomAnchor),
        ])
        resize(to: pane.contentHeight, animated: animated)
    }

    /// Pencereyi üst kenarı yerinde kalarak yeni içerik boyuna getirir.
    func resize(to height: CGFloat, animated: Bool) {
        guard let w = window else { return }
        let h = min(Self.maxHeight, max(260, height))
        // Başlık çubuğu + araç çubuğu payı: çerçeve ile içerik arasındaki fark.
        let chrome = w.frame.height - (w.contentView?.frame.height ?? 0)
        var f = w.frame
        f.size = NSSize(width: w.frame.width, height: h + chrome)
        f.origin.x = w.frame.minX
        f.origin.y = w.frame.maxY - f.height
        guard abs(f.height - w.frame.height) > 0.5 else { return }
        if animated {
            NSAnimationContext.runAnimationGroup { ctx in
                ctx.duration = 0.35
                ctx.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
                w.animator().setFrame(f, display: true)
            }
        } else {
            w.setFrame(f, display: true)
        }
    }

    // MARK: Menülerle eşitleme

    private static func currentSignature() -> String {
        let d = UserDefaults.standard
        var parts = [Theme.themeName, Theme.fontTitle, "\(Theme.fontSize)",
                     KeySound.shared.packID, KeySound.shared.volumeName, d.string(forKey: Store.folderKey) ?? "",
                     Theme.autoLightName, Theme.autoDarkName, Theme.arabicFontTitle,
                     Zemin.seciliID, "\(Zemin.yogunluk)", "\(Zemin.hiz)",
                     Dil.seciliArayuz.rawValue, Dil.yazi.rawValue]
        parts += Feature.allCases.map { $0.isOn ? "1" : "0" }
        parts += Paket.allCases.map { $0.isOn ? "1" : "0" }
        return parts.joined(separator: "|")
    }

    private func queueRefresh() {
        guard !refreshQueued, window?.isVisible == true else { return }
        refreshQueued = true
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            self.refreshQueued = false
            let sig = Self.currentSignature()
            guard sig != self.signature else { return }
            let themeChanged = sig.split(separator: "|").first != self.signature.split(separator: "|").first
            self.signature = sig
            if themeChanged { self.applyAppearance(animated: true) }
            self.panes.values.forEach { $0.refresh() }
        }
    }

    /// Ayarlar penceresi de seçili temaya bürünür.
    func applyAppearance(animated: Bool) {
        guard let w = window else { return }
        if animated, let l = w.contentView?.layer {
            let tr = CATransition()
            tr.type = .fade
            tr.duration = 0.6
            tr.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
            l.add(tr, forKey: "tema")
        }
        w.appearance = Theme.windowAppearance
        w.backgroundColor = Theme.paper
        func refresh(_ v: NSView) { v.needsDisplay = true; v.subviews.forEach(refresh) }
        if let cv = w.contentView { refresh(cv) }
    }

    /// Görünüm değiştiren her seçimden sonra: editöre uygula, penceremizi de güncelle.
    func appearanceChanged() {
        editor?.applyAppearance()
        signature = Self.currentSignature()
        applyAppearance(animated: true)
        panes.values.forEach { $0.refresh() }
    }

    func windowDidBecomeKey(_ n: Notification) { panes[tab]?.refresh() }

    // MARK: NSToolbarDelegate

    func toolbarAllowedItemIdentifiers(_ t: NSToolbar) -> [NSToolbarItem.Identifier] { SettingsTab.allCases.map(\.id) }
    func toolbarDefaultItemIdentifiers(_ t: NSToolbar) -> [NSToolbarItem.Identifier] { SettingsTab.allCases.map(\.id) }
    func toolbarSelectableItemIdentifiers(_ t: NSToolbar) -> [NSToolbarItem.Identifier] { SettingsTab.allCases.map(\.id) }

    func toolbar(_ t: NSToolbar, itemForItemIdentifier id: NSToolbarItem.Identifier,
                 willBeInsertedIntoToolbar flag: Bool) -> NSToolbarItem? {
        guard let tab = SettingsTab.allCases.first(where: { $0.id == id }) else { return nil }
        let it = NSToolbarItem(itemIdentifier: id)
        it.label = tab.title
        it.image = NSImage(systemSymbolName: tab.symbol, accessibilityDescription: tab.title)
        it.target = self
        it.action = #selector(toolbarClicked(_:))
        return it
    }
}

private extension SettingsTab {
    func makePane(_ owner: SettingsWindow) -> SettingsPane {
        switch self {
        case .genel: return AyarGenelSekme(owner)
        case .gorunum: return AyarGorunumSekme(owner)
        case .claude: return AyarClaudeSekme(owner)
        case .sesler: return AyarSesSekme(owner)
        case .ozellikler: return AyarOzellikSekme(owner)
        case .kisayollar: return AyarKisayolSekme(owner)
        }
    }
}

// MARK: - Ortak yapı taşları

/// Bir sekmenin içeriği: kaydırılabilir dikey yığın.
class SettingsPane: NSObject {
    unowned let owner: SettingsWindow
    let view = NSScrollView()
    let stack = NSStackView()
    static let inset: CGFloat = 28
    static var contentWidth: CGFloat { SettingsWindow.width - 2 * inset }
    static var boxWidth: CGFloat { contentWidth - 2 * AyarKutu.pad }

    init(_ owner: SettingsWindow) {
        self.owner = owner
        super.init()
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.spacing = 10
        stack.edgeInsets = NSEdgeInsets(top: 22, left: Self.inset, bottom: 26, right: Self.inset)
        stack.translatesAutoresizingMaskIntoConstraints = false
        let doc = FlippedView()
        doc.translatesAutoresizingMaskIntoConstraints = false
        doc.addSubview(stack)
        view.drawsBackground = false
        view.hasVerticalScroller = true
        view.autohidesScrollers = true
        view.borderType = .noBorder
        view.documentView = doc
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: doc.leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: doc.trailingAnchor),
            stack.topAnchor.constraint(equalTo: doc.topAnchor),
            stack.bottomAnchor.constraint(equalTo: doc.bottomAnchor),
            doc.leadingAnchor.constraint(equalTo: view.contentView.leadingAnchor),
            doc.topAnchor.constraint(equalTo: view.contentView.topAnchor),
            doc.widthAnchor.constraint(equalToConstant: SettingsWindow.width),
        ])
        build()
    }

    func build() {}
    func refresh() {}

    var contentHeight: CGFloat {
        stack.layoutSubtreeIfNeeded()
        return stack.fittingSize.height
    }

    /// Yığına tam genişlikte ekler.
    func add(_ v: NSView, after spacing: CGFloat? = nil) {
        stack.addArrangedSubview(v)
        v.widthAnchor.constraint(equalToConstant: Self.contentWidth).isActive = true
        if let spacing { stack.setCustomSpacing(spacing, after: v) }
    }

    func section(_ title: String) {
        if let last = stack.arrangedSubviews.last { stack.setCustomSpacing(24, after: last) }
        let l = AyarUI.header(title)
        stack.addArrangedSubview(l)
        stack.setCustomSpacing(8, after: l)
    }

    /// İçerik boyu değiştiyse (liste silme gibi) pencere yumuşakça uysun.
    func relayout() {
        guard owner.tab.makePaneType == type(of: self) else { return }
        owner.resize(to: contentHeight, animated: true)
    }
}

private extension SettingsTab {
    var makePaneType: SettingsPane.Type {
        switch self {
        case .genel: return AyarGenelSekme.self
        case .gorunum: return AyarGorunumSekme.self
        case .claude: return AyarClaudeSekme.self
        case .sesler: return AyarSesSekme.self
        case .ozellikler: return AyarOzellikSekme.self
        case .kisayollar: return AyarKisayolSekme.self
        }
    }
}

/// Soluk, yuvarlak köşeli kutu (kenar çubuğu rengi).
final class AyarKutu: NSView {
    static let pad: CGFloat = 18
    let stack = NSStackView()

    init(_ views: [NSView] = [], spacing: CGFloat = 10) {
        super.init(frame: .zero)
        wantsLayer = true
        layer?.cornerRadius = 12
        layer?.borderWidth = 0.5
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.spacing = spacing
        stack.translatesAutoresizingMaskIntoConstraints = false
        addSubview(stack)
        let p = Self.pad
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: leadingAnchor, constant: p),
            stack.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -p),
            stack.topAnchor.constraint(equalTo: topAnchor, constant: p - 4),
            stack.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -(p - 4)),
        ])
        views.forEach(add)
    }
    required init?(coder: NSCoder) { fatalError() }

    func add(_ v: NSView) { stack.addArrangedSubview(v) }

    override var wantsUpdateLayer: Bool { true }
    override func updateLayer() {
        effectiveAppearance.performAsCurrentDrawingAppearance {
            layer?.backgroundColor = Theme.sidebar.cgColor
            layer?.borderColor = Theme.faint.withAlphaComponent(0.35).cgColor
        }
    }
}

enum AyarUI {
    static func header(_ s: String) -> NSTextField {
        let l = NSTextField(labelWithString: s)
        l.font = .systemFont(ofSize: 13, weight: .semibold)
        l.textColor = Theme.ink
        return l
    }

    static func text(_ s: String, width: CGFloat = SettingsPane.boxWidth, size: CGFloat = 12.5) -> NSTextField {
        let l = NSTextField(wrappingLabelWithString: s)
        l.font = .systemFont(ofSize: size)
        l.textColor = Theme.ink
        l.preferredMaxLayoutWidth = width
        l.isSelectable = false
        return l
    }

    static func note(_ s: String, width: CGFloat = SettingsPane.boxWidth) -> NSTextField {
        let l = text(s, width: width, size: 11.5)
        l.textColor = Theme.faint
        return l
    }

    static func button(_ title: String, _ target: AnyObject, _ action: Selector) -> NSButton {
        let b = NSButton(title: title, target: target, action: action)
        b.bezelStyle = .rounded
        b.controlSize = .regular
        return b
    }

    static func row(_ views: [NSView], spacing: CGFloat = 8) -> NSStackView {
        let s = NSStackView(views: views)
        s.orientation = .horizontal
        s.alignment = .centerY
        s.spacing = spacing
        return s
    }

    /// Küçük durum noktası (adaçayı: hazır, gül: eksik, soluk: bekliyor).
    static func dot(_ c: NSColor) -> NSView {
        let v = AyarNokta()
        v.color = c
        return v
    }

    static let good = Theme.hex(0x8FBFA0), bad = Theme.hex(0xD49AA6), wait = Theme.hex(0xB9BBB4)

    /// Anahtar/değer satırı: soluk sol sütun, mürekkep sağ sütun.
    static func pair(_ key: String, _ value: String) -> NSView {
        let k = NSTextField(labelWithString: key)
        k.font = .systemFont(ofSize: 12)
        k.textColor = Theme.faint
        k.alignment = .right
        k.widthAnchor.constraint(equalToConstant: 132).isActive = true
        let v = text(value, width: SettingsPane.boxWidth - 146, size: 12.5)
        let r = NSStackView(views: [k, v])
        r.alignment = .firstBaseline
        r.spacing = 14
        return r
    }

    /// Anahtar + başlık + açıklama satırı (özellikler için).
    static func switchRow(_ title: String, _ desc: String, on: Bool, tag: Int,
                          target: AnyObject, action: Selector) -> (NSView, NSSwitch) {
        let sw = NSSwitch()
        sw.controlSize = .small
        sw.state = on ? .on : .off
        sw.tag = tag
        sw.target = target
        sw.action = action
        let t = NSTextField(labelWithString: title)
        t.font = .systemFont(ofSize: 13)
        t.textColor = Theme.ink
        let col = NSStackView(views: [t])
        col.orientation = .vertical
        col.alignment = .leading
        col.spacing = 2
        if !desc.isEmpty { col.addArrangedSubview(note(desc, width: SettingsPane.boxWidth - 60)) }
        let r = NSStackView(views: [col, sw])
        r.orientation = .horizontal
        r.alignment = .centerY
        r.distribution = .fill
        col.setContentHuggingPriority(.defaultLow, for: .horizontal)
        col.widthAnchor.constraint(equalToConstant: SettingsPane.boxWidth - 60).isActive = true
        return (r, sw)
    }
}

final class AyarNokta: NSView {
    var color: NSColor = .clear { didSet { needsDisplay = true } }
    override var intrinsicContentSize: NSSize { NSSize(width: 9, height: 9) }
    override func draw(_ r: NSRect) {
        color.setFill()
        NSBezierPath(ovalIn: bounds.insetBy(dx: 0.5, dy: 0.5)).fill()
    }
}

/// Tıklanabilir, seçilebilir yumuşak döşeme (tema, yazı tipi, ses paketi).
class AyarSecim: NSView {
    var onClick: (() -> Void)?
    var isSelected = false { didSet { if isSelected != oldValue { fadeRedraw() } } }
    var isHovered = false { didSet { needsDisplay = true } }
    private var area: NSTrackingArea?

    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
        setAccessibilityRole(.button)
    }
    required init?(coder: NSCoder) { fatalError() }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        if let area { removeTrackingArea(area) }
        let a = NSTrackingArea(rect: bounds, options: [.mouseEnteredAndExited, .activeInKeyWindow, .inVisibleRect],
                               owner: self, userInfo: nil)
        addTrackingArea(a)
        area = a
    }
    override func mouseEntered(with e: NSEvent) { isHovered = true }
    override func mouseExited(with e: NSEvent) { isHovered = false }
    override func mouseDown(with e: NSEvent) {}
    override func mouseUp(with e: NSEvent) {
        if bounds.contains(convert(e.locationInWindow, from: nil)) { onClick?() }
    }
    override func accessibilityPerformPress() -> Bool { onClick?(); return true }

    func fadeRedraw() {
        let t = CATransition()
        t.type = .fade
        t.duration = 0.25
        layer?.add(t, forKey: "secim")
        needsDisplay = true
    }

    /// Seçili/üzerinde hâlleri için ortak çerçeve.
    func drawRing(_ path: NSBezierPath) {
        if isSelected {
            Theme.lavender.setStroke(); path.lineWidth = 2.2; path.stroke()
        } else {
            Theme.faint.withAlphaComponent(isHovered ? 0.8 : 0.35).setStroke()
            path.lineWidth = isHovered ? 1.2 : 0.7; path.stroke()
        }
    }
}

// MARK: - Genel

final class AyarGenelSekme: SettingsPane {
    private let folderLabel = NSTextField(labelWithString: "")
    private let pendingNote = AyarUI.note("")
    private var resetButton: NSButton!
    private var restartButton: NSButton!
    private var switches: [Feature: NSSwitch] = [:]
    private let focusDot = AyarNokta()
    private let focusLabel = NSTextField(labelWithString: "")
    private let uiLang = NSPopUpButton()
    private let writeLang = NSPopUpButton()
    private let langNote = AyarUI.note("")
    private var langRestart: NSButton!

    override func build() {
        section(L("Dil"))
        for (p, sel) in [(uiLang, #selector(uiLangChanged)), (writeLang, #selector(writeLangChanged))] {
            p.removeAllItems(); p.addItems(withTitles: Dil.allCases.map(\.ad)); p.target = self; p.action = sel
        }
        langRestart = AyarUI.button(L("Şimdi Yeniden Başlat"), self, #selector(restartNow))
        add(AyarKutu([AyarUI.row([AyarUI.text(L("Arayüz dili")), uiLang], spacing: 12),
                       AyarUI.row([AyarUI.text(L("Yazı dili")), writeLang], spacing: 12),
                       AyarUI.note(L("Arayüz dili menüleri, ayarları ve kılavuzu değiştirir; Sagitta yeniden açılınca geçerli olur. Yazı dili, Claude'un hangi dilin kurallarıyla düzelttiğini belirler ve hemen geçerlidir.")),
                       langNote, langRestart]))

        section(L("Yazılar klasörü"))
        folderLabel.font = .monospacedSystemFont(ofSize: 12, weight: .regular)
        folderLabel.textColor = Theme.ink
        folderLabel.lineBreakMode = .byTruncatingMiddle
        folderLabel.widthAnchor.constraint(lessThanOrEqualToConstant: Self.boxWidth).isActive = true
        resetButton = AyarUI.button(L("Varsayılana Dön"), self, #selector(resetFolder))
        restartButton = AyarUI.button(L("Şimdi Yeniden Başlat"), self, #selector(restartNow))
        let buttons = AyarUI.row([AyarUI.button(L("Değiştir…"), self, #selector(chooseFolder)),
                              AyarUI.button(L("Finder'da Göster"), self, #selector(reveal)), resetButton])
        add(AyarKutu([folderLabel, buttons,
                       AyarUI.note(L("Her yazı bu klasörde düz bir .txt dosyasıdır; klasör aynı zamanda sessiz bir git deposudur. Klasörü değiştirince Sagitta yeniden başlar; eski yazılar oldukları yerde kalır, taşınmaz.")),
                       pendingNote, restartButton]))

        section(L("Kaydetme"))
        add(AyarKutu([AyarUI.text(L("Yazdıkların, yazmayı bıraktıktan bir iki saniye sonra kendiliğinden kaydedilir. Düzeltme turlarında, başka yazıya geçince ve çıkışta klasöre bir git kaydı (commit) düşülür; böylece her yazının eski hâllerine dönülebilir.")),
                       AyarUI.note(L("Kaydet düğmesi yok, gerek de yok."))]))

        section(L("Açılış ve kapanış"))
        let box = AyarKutu(spacing: 12)
        for f in [Feature.esik, .yarinSatiri] {
            let info = AyarOzellikSekme.info(f)
            let (r, sw) = AyarUI.switchRow(info.0, info.1, on: f.isOn, tag: Feature.allCases.firstIndex(of: f)!,
                                       target: self, action: #selector(toggle(_:)))
            switches[f] = sw
            box.add(r)
        }
        add(box)

        section(L("Odak: tam ekran ve Rahatsız Etme"))
        focusLabel.font = .systemFont(ofSize: 13)
        focusLabel.textColor = Theme.ink
        add(AyarKutu([AyarUI.row([focusDot, focusLabel]),
                       AyarUI.note(L("fn T ya da ⌃⌘F ile tam ekrana geçince Rahatsız Etme, Kestirmeler'deki “%@” ve “%@” ile açılıp kapanır. macOS'ta bunun başka yolu yok; iki küçük kestirme yeter.", Focus.onName, Focus.offName)),
                       AyarUI.row([AyarUI.button(L("Kestirmeleri Aç"), self, #selector(openShortcutsApp)),
                               AyarUI.button(L("Yeniden Denetle"), self, #selector(checkFocus)),
                               AyarUI.button(L("Kurulum Sihirbazı…"), self, #selector(openSetup))])]))
        checkFocus()
    }

    override func refresh() {
        let configured = Store.configuredRoot
        folderLabel.stringValue = (configured.path as NSString).abbreviatingWithTildeInPath
        resetButton.isHidden = configured.standardizedFileURL == Store.defaultRoot.standardizedFileURL
        let pending = configured.standardizedFileURL != Store.shared.root.standardizedFileURL
        pendingNote.stringValue = pending ? L("Yeni klasör Sagitta yeniden açılınca kullanılacak. Şu an açık olan: %@", (Store.shared.root.path as NSString).abbreviatingWithTildeInPath) : ""
        pendingNote.isHidden = !pending
        restartButton.isHidden = !pending
        for (f, sw) in switches { sw.state = f.isOn ? .on : .off }
        uiLang.selectItem(at: Dil.allCases.firstIndex(of: Dil.seciliArayuz) ?? 0)
        writeLang.selectItem(at: Dil.allCases.firstIndex(of: Dil.yazi) ?? 0)
        let bekleyen = Dil.seciliArayuz != Dil.arayuz
        langNote.stringValue = bekleyen ? L("Yeni arayüz dili Sagitta yeniden açılınca geçerli olur.") : ""
        langNote.isHidden = !bekleyen
        langRestart.isHidden = !bekleyen
    }

    @objc private func uiLangChanged() {
        Dil.seciliArayuz = Dil.allCases[max(0, uiLang.indexOfSelectedItem)]
        refresh()
    }

    @objc private func writeLangChanged() {
        Dil.yazi = Dil.allCases[max(0, writeLang.indexOfSelectedItem)]
    }

    @objc private func toggle(_ sw: NSSwitch) {
        Feature.allCases[sw.tag].isOn = sw.state == .on
    }

    @objc private func reveal() { NSWorkspace.shared.activateFileViewerSelecting([Store.shared.root]) }

    @objc private func chooseFolder() {
        guard let w = view.window else { return }
        let p = NSOpenPanel()
        p.canChooseDirectories = true
        p.canChooseFiles = false
        p.canCreateDirectories = true
        p.allowsMultipleSelection = false
        p.prompt = L("Bu Klasörü Kullan")
        p.message = L("Yazıların duracağı klasörü seç.")
        p.directoryURL = Store.configuredRoot.deletingLastPathComponent()
        p.beginSheetModal(for: w) { [weak self] r in
            guard r == .OK, let url = p.url else { return }
            self?.setFolder(url)
        }
    }

    @objc private func resetFolder() { setFolder(Store.defaultRoot) }

    private func setFolder(_ url: URL) {
        let d = UserDefaults.standard
        let previous = d.string(forKey: Store.folderKey)
        if url.standardizedFileURL == Store.configuredRoot.standardizedFileURL { return }
        if url.standardizedFileURL == Store.defaultRoot.standardizedFileURL {
            d.removeObject(forKey: Store.folderKey)
        } else {
            d.set(url.path, forKey: Store.folderKey)
        }
        refresh()
        guard url.standardizedFileURL != Store.shared.root.standardizedFileURL else { return }
        let a = NSAlert()
        a.messageText = L("Sagitta yeniden başlatılsın mı?")
        a.informativeText = L("Yazılar bundan sonra “%@” klasöründen açılacak. Şimdiki yazıların kaydedilir ve eski klasörde kalır.", (url.path as NSString).abbreviatingWithTildeInPath)
        a.addButton(withTitle: L("Yeniden Başlat"))
        a.addButton(withTitle: L("Sonra"))
        a.addButton(withTitle: L("Vazgeç"))
        guard let w = view.window else { return }
        a.beginSheetModal(for: w) { [weak self] r in
            switch r {
            case .alertFirstButtonReturn: Self.relaunch()
            case .alertThirdButtonReturn:
                if let previous { d.set(previous, forKey: Store.folderKey) } else { d.removeObject(forKey: Store.folderKey) }
                self?.refresh()
            default: break
            }
        }
    }

    @objc private func restartNow() { Self.relaunch() }

    /// Uygulama her zamanki gibi kapanır (kaydet, son tur, commit); bitince kendini yeniden açar.
    static func relaunch() {
        let path = Bundle.main.bundlePath
        if path.hasSuffix(".app") {
            let pid = ProcessInfo.processInfo.processIdentifier
            let p = Process()
            p.executableURL = URL(fileURLWithPath: "/bin/sh")
            p.arguments = ["-c", "while /bin/kill -0 \(pid) 2>/dev/null; do /bin/sleep 0.3; done; /usr/bin/open \"$0\"", path]
            try? p.run()
        }
        NSApp.terminate(nil)
    }

    @objc private func openShortcutsApp() {
        if let u = NSWorkspace.shared.urlForApplication(withBundleIdentifier: "com.apple.shortcuts") {
            NSWorkspace.shared.openApplication(at: u, configuration: NSWorkspace.OpenConfiguration())
        }
    }

    @objc private func openSetup() { Onboarding.showSetup() }

    /// `shortcuts list` ile iki kestirmenin varlığına bakar (arka planda).
    @objc private func checkFocus() {
        focusDot.color = AyarUI.wait
        focusLabel.stringValue = L("Kestirmelere bakılıyor…")
        DispatchQueue.global(qos: .utility).async { [weak self] in
            let p = Process()
            p.executableURL = URL(fileURLWithPath: "/usr/bin/shortcuts")
            p.arguments = ["list"]
            let out = Pipe()
            p.standardOutput = out
            p.standardError = FileHandle.nullDevice
            var names: Set<String> = []
            var ran = false
            if (try? p.run()) != nil {
                let data = out.fileHandleForReading.readDataToEndOfFile()
                p.waitUntilExit()
                ran = p.terminationStatus == 0
                let s = String(data: data, encoding: .utf8) ?? ""
                names = Set(s.split(separator: "\n").map { $0.trimmingCharacters(in: .whitespaces).precomposedStringWithCanonicalMapping })
            }
            let on = Focus.listed(Focus.onName, in: names)
            let off = Focus.listed(Focus.offName, in: names)
            DispatchQueue.main.async { [weak self] in
                guard let self else { return }
                switch (ran, on, off) {
                case (false, _, _):
                    self.focusDot.color = AyarUI.wait
                    self.focusLabel.stringValue = L("Kestirmeler denetlenemedi")
                case (true, true, true):
                    self.focusDot.color = AyarUI.good
                    self.focusLabel.stringValue = L("Kestirmeler hazır: tam ekranda Rahatsız Etme kendiliğinden açılır")
                case (true, true, false):
                    self.focusDot.color = AyarUI.bad
                    self.focusLabel.stringValue = L("“%@” kestirmesi eksik", Focus.offName)
                case (true, false, true):
                    self.focusDot.color = AyarUI.bad
                    self.focusLabel.stringValue = L("“%@” kestirmesi eksik", Focus.onName)
                default:
                    self.focusDot.color = AyarUI.bad
                    self.focusLabel.stringValue = L("Kestirmeler henüz kurulmamış")
                }
            }
        }
    }
}

// MARK: - Görünüm

final class AyarTemaKarosu: AyarSecim {
    let name: String
    var palette: Palette { didSet { needsDisplay = true } }
    var second: Palette? { didSet { needsDisplay = true } }   // Otomatik: açık + koyu yan yana

    init(name: String, palette: Palette, second: Palette? = nil) {
        self.name = name
        self.palette = palette
        self.second = second
        super.init(frame: .zero)
        setAccessibilityLabel(L(name))
        translatesAutoresizingMaskIntoConstraints = false
        widthAnchor.constraint(equalToConstant: 126).isActive = true
        heightAnchor.constraint(equalToConstant: 96).isActive = true
    }
    required init?(coder: NSCoder) { fatalError() }

    /// Küçük sayfa: kenar çubuğu şeridi, birkaç satır, lavanta imleç.
    private func mini(_ p: Palette, _ r: NSRect) {
        Theme.hex(p.paper).setFill(); r.fill()
        Theme.hex(p.sidebar).setFill()
        NSRect(x: r.minX, y: r.minY, width: 22, height: r.height).fill()
        let x0 = r.minX + 34
        let lines: [(CGFloat, UInt32)] = [(0.62, p.ink), (0.78, p.ink), (0.55, p.faint), (0.70, p.ink)]
        for (i, (w, c)) in lines.enumerated() {
            Theme.hex(c).withAlphaComponent(0.75).setFill()
            let y = r.maxY - 16 - CGFloat(i) * 10
            NSBezierPath(roundedRect: NSRect(x: x0, y: y, width: (r.maxX - x0 - 12) * w, height: 3.2), xRadius: 1.6, yRadius: 1.6).fill()
        }
        Theme.hex(p.accent).setFill()
        NSBezierPath(roundedRect: NSRect(x: x0 + (r.maxX - x0 - 12) * 0.70 + 3, y: r.maxY - 16 - 30 - 3, width: 1.8, height: 9), xRadius: 0.9, yRadius: 0.9).fill()
        Theme.hex(p.fresh).withAlphaComponent(0.8).setFill()
        NSBezierPath(ovalIn: NSRect(x: r.minX + 7, y: r.maxY - 14, width: 8, height: 8)).fill()
    }

    override func draw(_ dirty: NSRect) {
        let thumb = NSRect(x: 3, y: 24, width: bounds.width - 6, height: bounds.height - 27)
        let path = NSBezierPath(roundedRect: thumb, xRadius: 10, yRadius: 10)
        NSGraphicsContext.saveGraphicsState()
        path.addClip()
        mini(palette, thumb)
        if let second {
            let tri = NSBezierPath()
            tri.move(to: NSPoint(x: thumb.minX + thumb.width * 0.62, y: thumb.maxY))
            tri.line(to: NSPoint(x: thumb.maxX, y: thumb.maxY))
            tri.line(to: NSPoint(x: thumb.maxX, y: thumb.minY))
            tri.line(to: NSPoint(x: thumb.minX + thumb.width * 0.38, y: thumb.minY))
            tri.close()
            tri.addClip()
            mini(second, thumb)
        }
        NSGraphicsContext.restoreGraphicsState()
        drawRing(path)
        let p = NSMutableParagraphStyle()
        p.alignment = .center
        let attrs: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: 11.5, weight: isSelected ? .semibold : .regular),
            .foregroundColor: isSelected ? Theme.ink : Theme.ink.withAlphaComponent(0.8), .paragraphStyle: p,
        ]
        (L(name) as NSString).draw(in: NSRect(x: 0, y: 3, width: bounds.width, height: 16), withAttributes: attrs)
    }
}

final class AyarFontKarosu: AyarSecim {
    let choice: FontChoice

    init(_ c: FontChoice, width: CGFloat) {
        choice = c
        super.init(frame: .zero)
        setAccessibilityLabel(c.title)
        translatesAutoresizingMaskIntoConstraints = false
        widthAnchor.constraint(equalToConstant: width).isActive = true
        heightAnchor.constraint(equalToConstant: 42).isActive = true
    }
    required init?(coder: NSCoder) { fatalError() }

    override func draw(_ dirty: NSRect) {
        let r = bounds.insetBy(dx: 1.5, dy: 1.5)
        let path = NSBezierPath(roundedRect: r, xRadius: 9, yRadius: 9)
        if isSelected { Theme.selection.setFill(); path.fill() }
        else if isHovered { Theme.selection.withAlphaComponent(0.5).setFill(); path.fill() }
        if isSelected || isHovered { drawRing(path) }
        let font = choice.make(17) ?? .systemFont(ofSize: 16)
        let s = NSAttributedString(string: choice.title, attributes: [.font: font, .foregroundColor: Theme.ink])
        let sz = s.size()
        s.draw(at: NSPoint(x: 16, y: (bounds.height - sz.height) / 2))
        let sample = NSAttributedString(string: L("Ağaç, gölge"), attributes: [
            .font: choice.make(13) ?? .systemFont(ofSize: 12), .foregroundColor: Theme.faint])
        let ss = sample.size()
        sample.draw(at: NSPoint(x: bounds.width - ss.width - 16, y: (bounds.height - ss.height) / 2))
    }
}

/// Canlı önizleme: seçili tema, yazı tipi ve boyutla küçük bir sayfa.
final class AyarOnizleme: NSView {
    static let sample = L("Sabahın ilk ışığında masaya oturdum. Çayın buğusu cama vurdu; kalem, söyleyeceklerini benden önce biliyor gibiydi. Yazmak, biraz da beklemeyi öğrenmekmiş.")

    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
        layer?.cornerRadius = 12
        translatesAutoresizingMaskIntoConstraints = false
    }
    required init?(coder: NSCoder) { fatalError() }

    private var text: NSAttributedString {
        let s = NSMutableAttributedString(string: Theme.bismillah + "\n", attributes: {
            var a = Theme.arabicAttributes
            a[.font] = NSFont(descriptor: Theme.arabicFont.fontDescriptor, size: min(30, Theme.fontSize * 1.4)) ?? Theme.arabicFont
            if let p = (a[.paragraphStyle] as? NSParagraphStyle)?.mutableCopy() as? NSMutableParagraphStyle {
                p.paragraphSpacing = 14; p.paragraphSpacingBefore = 0
                a[.paragraphStyle] = p
            }
            return a
        }())
        var body = Theme.bodyAttributes
        body[.font] = Theme.bodyFont
        s.append(NSAttributedString(string: Self.sample, attributes: body))
        return s
    }

    private var textWidth: CGFloat { SettingsPane.contentWidth - 64 }

    override var intrinsicContentSize: NSSize {
        let h = text.boundingRect(with: NSSize(width: textWidth, height: 2000),
                                  options: [.usesLineFragmentOrigin, .usesFontLeading]).height
        return NSSize(width: NSView.noIntrinsicMetric, height: ceil(h) + 48)
    }

    override var isFlipped: Bool { true }
    override var wantsUpdateLayer: Bool { false }

    override func draw(_ dirty: NSRect) {
        let path = NSBezierPath(roundedRect: bounds, xRadius: 12, yRadius: 12)
        Theme.paper.setFill(); path.fill()
        Theme.faint.withAlphaComponent(0.35).setStroke(); path.lineWidth = 0.6; path.stroke()
        text.draw(with: NSRect(x: 32, y: 24, width: textWidth, height: bounds.height - 48),
                  options: [.usesLineFragmentOrigin, .usesFontLeading])
    }

    func update() {
        let t = CATransition()
        t.type = .fade
        t.duration = 0.35
        layer?.add(t, forKey: "onizleme")
        invalidateIntrinsicContentSize()
        needsDisplay = true
    }
}

/// Zemin döşemesi: temanın renkleriyle çizilmiş küçük bir kare ve adı.
final class AyarZeminKarosu: AyarSecim {
    let id: String
    let title: String
    var image: CGImage? { didSet { needsDisplay = true } }
    static let size = NSSize(width: 100, height: 84)
    static var thumbRect: NSRect { NSRect(x: 3, y: 22, width: size.width - 6, height: size.height - 25) }

    init(id: String, title: String, note: String) {
        self.id = id
        self.title = title
        super.init(frame: .zero)
        setAccessibilityLabel(title)
        toolTip = note
        translatesAutoresizingMaskIntoConstraints = false
        widthAnchor.constraint(equalToConstant: Self.size.width).isActive = true
        heightAnchor.constraint(equalToConstant: Self.size.height).isActive = true
    }
    required init?(coder: NSCoder) { fatalError() }

    override func draw(_ dirty: NSRect) {
        let thumb = Self.thumbRect
        let path = NSBezierPath(roundedRect: thumb, xRadius: 9, yRadius: 9)
        NSGraphicsContext.saveGraphicsState()
        path.addClip()
        Theme.paper.setFill(); thumb.fill()
        if let image, let cg = NSGraphicsContext.current?.cgContext {
            cg.interpolationQuality = .high
            cg.draw(image, in: thumb)
        }
        NSGraphicsContext.restoreGraphicsState()
        drawRing(path)
        let p = NSMutableParagraphStyle()
        p.alignment = .center
        p.lineBreakMode = .byTruncatingTail
        let attrs: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: 11, weight: isSelected ? .semibold : .regular),
            .foregroundColor: isSelected ? Theme.ink : Theme.ink.withAlphaComponent(0.8), .paragraphStyle: p,
        ]
        (title as NSString).draw(in: NSRect(x: 0, y: 3, width: bounds.width, height: 15), withAttributes: attrs)
    }
}

final class AyarGorunumSekme: SettingsPane {
    private var themeTiles: [AyarTemaKarosu] = []
    private var fontTiles: [AyarFontKarosu] = []
    private var zeminTiles: [AyarZeminKarosu] = []
    private let slider = NSSlider()
    private let sizeLabel = NSTextField(labelWithString: "")
    private let preview = AyarOnizleme()
    private let autoLight = NSPopUpButton()
    private let autoDark = NSPopUpButton()
    private let arabic = NSPopUpButton()
    private let arabicNote = AyarUI.note("", width: SettingsPane.contentWidth - 200)
    private let zeminNote = AyarUI.note("", width: SettingsPane.contentWidth)
    private let strength = NSSlider()
    private let speed = NSSlider()
    /// Önizlemeler hangi renk ve yoğunlukla çizildi (değişmediyse yeniden çizilmez).
    private var thumbKey: (ZeminRenk, Double)?

    /// Küçük, soluk alt başlık (grup adları için).
    private func subhead(_ s: String, top: CGFloat) {
        if let last = stack.arrangedSubviews.last { stack.setCustomSpacing(top, after: last) }
        let l = NSTextField(labelWithString: s)
        l.font = .systemFont(ofSize: 11, weight: .medium)
        l.textColor = Theme.faint
        stack.addArrangedSubview(l)
        stack.setCustomSpacing(6, after: l)
    }

    private func popup(_ p: NSPopUpButton, _ titles: [String], _ action: Selector) {
        p.removeAllItems()
        // Başlık arayüz dilinde; saklanan ad (anahtar) representedObject'te.
        for t in titles {
            p.addItem(withTitle: L(t))
            p.lastItem?.representedObject = t
        }
        p.target = self
        p.action = action
    }

    private func select(_ p: NSPopUpButton, _ key: String) {
        let i = p.indexOfItem(withRepresentedObject: key)
        if i >= 0 { p.selectItem(at: i) }
    }

    private func label(_ s: String, width: CGFloat) -> NSTextField {
        let l = NSTextField(labelWithString: s)
        l.font = .systemFont(ofSize: 12)
        l.textColor = Theme.ink
        l.widthAnchor.constraint(equalToConstant: width).isActive = true
        return l
    }

    override func build() {
        section(L("Tema"))
        let light = Theme.palette(named: Theme.autoLightName) ?? Theme.lightPalettes[0]
        let dark = Theme.palette(named: Theme.autoDarkName) ?? Theme.darkPalettes[0]
        let auto = AyarTemaKarosu(name: Theme.automatic, palette: light, second: dark)
        popup(autoLight, Theme.lightPalettes.map(\.name), #selector(autoLightChanged))
        popup(autoDark, Theme.darkPalettes.map(\.name), #selector(autoDarkChanged))
        let pickers = NSStackView(views: [
            AyarUI.note(L("Otomatik, sistemin açık/koyu görünümüne uyar. Hangi iki temanın kullanılacağını seç:"), width: 380),
            AyarUI.row([label(L("Açıkken"), width: 64), autoLight], spacing: 8),
            AyarUI.row([label(L("Koyuken"), width: 64), autoDark], spacing: 8),
        ])
        pickers.orientation = .vertical
        pickers.alignment = .leading
        pickers.spacing = 8
        add(AyarUI.row([auto, pickers], spacing: 20))
        let lightTiles = Theme.lightPalettes.map { AyarTemaKarosu(name: $0.name, palette: $0) }
        let darkTiles = Theme.darkPalettes.map { AyarTemaKarosu(name: $0.name, palette: $0) }
        themeTiles = [auto] + lightTiles + darkTiles
        for t in themeTiles {
            let name = t.name
            t.onClick = { [weak self] in self?.chooseTheme(name) }
        }
        subhead(L("Açık"), top: 16)
        add(grid(lightTiles, columns: 4, spacing: 20))
        subhead(L("Koyu"), top: 16)
        add(grid(darkTiles, columns: 4, spacing: 20))

        section(L("Zemin"))
        zeminTiles = [AyarZeminKarosu(id: Zemin.kapali, title: L("Kapalı"), note: L("Düz kâğıt; hiçbir şey kıpırdamaz."))]
            + Zemin.allCases.map { AyarZeminKarosu(id: $0.rawValue, title: $0.title, note: $0.note) }
        for t in zeminTiles {
            let id = t.id
            t.onClick = { [weak self] in self?.chooseZemin(id) }
        }
        add(grid(zeminTiles, columns: 5, spacing: 16, rowSpacing: 8))
        add(zeminNote)
        for (sl, lo, hi, act) in [(strength, 0.3, 1.6, #selector(strengthChanged)), (speed, 0.3, 2.5, #selector(speedChanged))] {
            sl.minValue = lo
            sl.maxValue = hi
            sl.isContinuous = true
            sl.target = self
            sl.action = act
            sl.widthAnchor.constraint(equalToConstant: 300).isActive = true
        }
        add(AyarUI.row([label(L("Yoğunluk"), width: 70), strength,
                        AyarUI.button(L("Varsayılan"), self, #selector(resetStrength))], spacing: 10))
        add(AyarUI.row([label(L("Hız"), width: 70), speed,
                        AyarUI.button(L("Varsayılan"), self, #selector(resetSpeed))], spacing: 10))
        add(AyarUI.note(L("Zemin, pencere arka plandayken durur; “Hareketi azalt” açıksa neredeyse durağandır, Okur Gözü'nde solar. Görünüm → Zemin menüsünden de seçilir."),
                        width: Self.contentWidth))

        section(L("Yazı tipi"))
        let w = (Self.contentWidth - 12) / 2
        fontTiles = Theme.fonts.map { AyarFontKarosu($0, width: w) }
        for t in fontTiles {
            let title = t.choice.title
            t.onClick = { [weak self] in self?.chooseFont(title) }
        }
        var groups: [String] = []
        for f in Theme.fonts where !groups.contains(f.group) { groups.append(f.group) }
        var first = true
        for g in groups {
            for kind in FontKind.allCases {
                let tiles = fontTiles.filter { $0.choice.group == g && $0.choice.kind == kind }
                guard !tiles.isEmpty else { continue }
                subhead("\(L(g)) · \(L(kind.rawValue))", top: first ? 4 : 14)
                first = false
                add(grid(tiles, columns: 2, spacing: 12, rowSpacing: 6))
            }
        }

        section(L("Bismillah yazı tipi · Dinî paket"))
        popup(arabic, Theme.arabicFonts.map(\.title), #selector(arabicChanged))
        add(AyarUI.row([arabic, arabicNote], spacing: 12))

        section(L("Boyut"))
        slider.minValue = 14
        slider.maxValue = 30
        slider.numberOfTickMarks = 17
        slider.allowsTickMarkValuesOnly = true
        slider.isContinuous = true
        slider.target = self
        slider.action = #selector(sizeChanged)
        slider.widthAnchor.constraint(equalToConstant: 300).isActive = true
        sizeLabel.font = .monospacedDigitSystemFont(ofSize: 12, weight: .regular)
        sizeLabel.textColor = Theme.ink
        sizeLabel.widthAnchor.constraint(equalToConstant: 48).isActive = true
        let small = NSTextField(labelWithString: "A")
        small.font = .systemFont(ofSize: 11); small.textColor = Theme.faint
        let big = NSTextField(labelWithString: "A")
        big.font = .systemFont(ofSize: 17); big.textColor = Theme.faint
        add(AyarUI.row([small, slider, big, sizeLabel, AyarUI.button(L("Varsayılan"), self, #selector(resetSize))], spacing: 10))
        add(AyarUI.note(L("Menüden de değişir: ⌘+ büyüt, ⌘- küçült, ⌘0 gerçek boyut."), width: Self.contentWidth))

        section(L("Önizleme"))
        add(preview)
    }

    private func grid(_ tiles: [NSView], columns: Int, spacing: CGFloat, rowSpacing: CGFloat = 12) -> NSView {
        let v = NSStackView()
        v.orientation = .vertical
        v.alignment = .leading
        v.spacing = rowSpacing
        var i = 0
        while i < tiles.count {
            let r = NSStackView(views: Array(tiles[i..<min(i + columns, tiles.count)]))
            r.spacing = spacing
            v.addArrangedSubview(r)
            i += columns
        }
        return v
    }

    override func refresh() {
        for t in themeTiles { t.isSelected = t.name == Theme.themeName }
        if let auto = themeTiles.first {
            auto.palette = Theme.palette(named: Theme.autoLightName) ?? Theme.lightPalettes[0]
            auto.second = Theme.palette(named: Theme.autoDarkName) ?? Theme.darkPalettes[0]
        }
        select(autoLight, Theme.autoLightName)
        select(autoDark, Theme.autoDarkName)
        select(arabic, Theme.arabicFontTitle)
        arabic.isEnabled = Paket.dini.isOn
        arabicNote.stringValue = L((Theme.arabicFonts.first { $0.title == Theme.arabicFontTitle } ?? Theme.arabicFonts[0]).note)
        let zid = Zemin.seciliID
        for t in zeminTiles { t.isSelected = t.id == zid }
        zeminNote.stringValue = Zemin.secili.map { "\($0.title): \($0.note)" } ?? L("Zemin kapalı: düz kâğıt.")
        strength.doubleValue = Zemin.yogunluk
        speed.doubleValue = Zemin.hiz
        strength.isEnabled = Zemin.secili != nil
        speed.isEnabled = Zemin.secili != nil
        // Kaydırıcı sürüklenirken önizlemeler yeniden çizilmez (bırakınca çizilir).
        if NSApp.currentEvent?.type != .leftMouseDragged { updateThumbs() }
        for t in fontTiles { t.isSelected = t.choice.title == Theme.fontTitle }
        slider.doubleValue = Double(Theme.fontSize)
        sizeLabel.stringValue = "\(Int(Theme.fontSize)) pt"
        preview.update()
    }

    private func chooseTheme(_ name: String) {
        guard name != Theme.themeName else { return }
        Theme.themeName = name
        owner.appearanceChanged()
    }

    private func chooseFont(_ title: String) {
        guard title != Theme.fontTitle else { return }
        Theme.fontTitle = title
        owner.appearanceChanged()
    }

    @objc private func autoLightChanged() {
        guard let t = autoLight.selectedItem?.representedObject as? String, t != Theme.autoLightName else { return }
        Theme.autoLightName = t
        owner.appearanceChanged()
    }

    @objc private func autoDarkChanged() {
        guard let t = autoDark.selectedItem?.representedObject as? String, t != Theme.autoDarkName else { return }
        Theme.autoDarkName = t
        owner.appearanceChanged()
    }

    @objc private func arabicChanged() {
        guard let t = arabic.selectedItem?.representedObject as? String, t != Theme.arabicFontTitle else { return }
        Theme.arabicFontTitle = t
        owner.appearanceChanged()
    }

    // MARK: Zemin

    private func chooseZemin(_ id: String) {
        guard id != Zemin.seciliID else { return }
        Zemin.secili = Zemin(rawValue: id)
        refresh()
    }

    @objc private func strengthChanged() {
        Zemin.yogunluk = strength.doubleValue
        // Önizlemeler sürükleme bitince yeniden çizilir.
        if NSApp.currentEvent?.type != .leftMouseDragged { updateThumbs() }
    }

    @objc private func speedChanged() { Zemin.hiz = speed.doubleValue }

    @objc private func resetStrength() { Zemin.yogunluk = 1; refresh() }
    @objc private func resetSpeed() { Zemin.hiz = 1; refresh() }

    /// Küçük önizlemeler: temanın renkleriyle, birkaç saniye ileri sarılmış tek kare.
    private func updateThumbs() {
        let renk = ZeminRenk.current(in: view)
        let k = Zemin.yogunluk
        if let key = thumbKey, key.0 == renk, key.1 == k { return }
        thumbKey = (renk, k)
        let r = AyarZeminKarosu.thumbRect
        let px = CGSize(width: r.width * 2, height: r.height * 2)
        for t in zeminTiles {
            t.image = Zemin(rawValue: t.id).flatMap { ZeminCizici.onizleme($0, renk: renk, k: k, pixels: px) }
        }
    }

    @objc private func sizeChanged() {
        let v = CGFloat(slider.doubleValue.rounded())
        sizeLabel.stringValue = "\(Int(v)) pt"
        let dragging = NSApp.currentEvent?.type == .leftMouseDragged
        if v != Theme.fontSize {
            Theme.fontSize = v
            preview.update()
            relayout()
        }
        // Sürüklerken yalnızca önizleme; bırakınca editöre de uygulanır.
        if !dragging { owner.appearanceChanged() }
    }

    @objc private func resetSize() {
        Theme.fontSize = Theme.defaultSize
        owner.appearanceChanged()
        relayout()
    }
}

// MARK: - Yazım & Claude

/// kullanim.jsonl'den yerel özet: tur sayıları ve token toplamları.
enum KullanimOzeti {
    struct Period { var corrections = 0, inspirations = 0, input = 0, output = 0, usd = 0.0 }

    static func compute() -> (week: Period, month: Period) {
        let url = Store.shared.meta.appendingPathComponent("kullanim.jsonl")
        guard let s = try? String(contentsOf: url, encoding: .utf8) else { return (Period(), Period()) }
        var cal = Calendar(identifier: .gregorian)
        cal.locale = Locale(identifier: "tr_TR")
        cal.firstWeekday = 2
        let now = Date()
        let weekStart = cal.dateInterval(of: .weekOfYear, for: now)?.start ?? now
        let monthStart = cal.dateInterval(of: .month, for: now)?.start ?? now
        let iso = ISO8601DateFormatter()
        var w = Period(), m = Period()
        func int(_ v: Any?) -> Int { (v as? NSNumber)?.intValue ?? 0 }
        for line in s.split(separator: "\n") {
            guard let d = line.data(using: .utf8),
                  let o = try? JSONSerialization.jsonObject(with: d) as? [String: Any],
                  let kind = o["tur"] as? String,
                  let t = (o["tarih"] as? String).flatMap(iso.date(from:)), t >= min(weekStart, monthStart) else { continue }
            var p = Period()
            if kind == "ilham" || kind == "editor" { p.inspirations = 1 } else { p.corrections = 1 }
            p.input = int(o["girdi"]) + int(o["cache_yazma"]) + int(o["cache_okuma"])
            p.output = int(o["cikti"])
            p.usd = (o["usd_karsiligi"] as? NSNumber)?.doubleValue ?? 0
            func add(_ a: inout Period) {
                a.corrections += p.corrections; a.inspirations += p.inspirations
                a.input += p.input; a.output += p.output; a.usd += p.usd
            }
            if t >= weekStart { add(&w) }
            if t >= monthStart { add(&m) }
        }
        return (w, m)
    }

    static func number(_ n: Int) -> String {
        let f = NumberFormatter()
        f.locale = Dil.arayuz.locale
        f.numberStyle = .decimal
        return f.string(from: NSNumber(value: n)) ?? "\(n)"
    }
}

/// Silinebilir küçük liste (kurallar, dokunma sözlüğü). Uzarsa kendi içinde kayar.
final class AyarSilinirListe: NSView {
    private let scroll = NSScrollView()
    private let list = NSStackView()
    private var height: NSLayoutConstraint!
    var onDelete: ((Int) -> Void)?

    init(width: CGFloat) {
        super.init(frame: .zero)
        translatesAutoresizingMaskIntoConstraints = false
        list.orientation = .vertical
        list.alignment = .leading
        list.spacing = 2
        list.translatesAutoresizingMaskIntoConstraints = false
        let doc = FlippedView()
        doc.translatesAutoresizingMaskIntoConstraints = false
        doc.addSubview(list)
        scroll.documentView = doc
        scroll.drawsBackground = false
        scroll.hasVerticalScroller = true
        scroll.autohidesScrollers = true
        scroll.translatesAutoresizingMaskIntoConstraints = false
        addSubview(scroll)
        height = heightAnchor.constraint(equalToConstant: 30)
        NSLayoutConstraint.activate([
            widthAnchor.constraint(equalToConstant: width), height,
            scroll.leadingAnchor.constraint(equalTo: leadingAnchor), scroll.trailingAnchor.constraint(equalTo: trailingAnchor),
            scroll.topAnchor.constraint(equalTo: topAnchor), scroll.bottomAnchor.constraint(equalTo: bottomAnchor),
            doc.leadingAnchor.constraint(equalTo: scroll.contentView.leadingAnchor),
            doc.topAnchor.constraint(equalTo: scroll.contentView.topAnchor),
            doc.widthAnchor.constraint(equalToConstant: width),
            list.leadingAnchor.constraint(equalTo: doc.leadingAnchor), list.trailingAnchor.constraint(equalTo: doc.trailingAnchor),
            list.topAnchor.constraint(equalTo: doc.topAnchor), list.bottomAnchor.constraint(equalTo: doc.bottomAnchor),
        ])
    }
    required init?(coder: NSCoder) { fatalError() }

    private var titles: [String] = []

    func set(_ items: [String], empty: String) {
        guard items != titles || list.arrangedSubviews.isEmpty else { return }
        titles = items
        list.arrangedSubviews.forEach { $0.removeFromSuperview() }
        if items.isEmpty {
            list.addArrangedSubview(AyarUI.note(empty, width: bounds.width > 0 ? bounds.width : SettingsPane.boxWidth))
        }
        for (i, t) in items.enumerated() {
            let l = NSTextField(labelWithString: t)
            l.font = .systemFont(ofSize: 12.5)
            l.textColor = Theme.ink
            l.lineBreakMode = .byTruncatingTail
            l.toolTip = t
            l.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
            let b = NSButton(image: NSImage(systemSymbolName: "xmark.circle.fill", accessibilityDescription: L("Sil"))!,
                             target: self, action: #selector(del(_:)))
            b.isBordered = false
            b.contentTintColor = Theme.faint
            b.tag = i
            b.toolTip = L("Sil")
            let spacer = NSView()
            spacer.setContentHuggingPriority(.init(1), for: .horizontal)
            let r = NSStackView(views: [l, spacer, b])
            r.spacing = 8
            r.edgeInsets = NSEdgeInsets(top: 3, left: 0, bottom: 3, right: 4)
            list.addArrangedSubview(r)
            r.widthAnchor.constraint(equalTo: list.widthAnchor).isActive = true
        }
        list.layoutSubtreeIfNeeded()
        height.constant = min(190, max(22, list.fittingSize.height))
    }

    @objc private func del(_ b: NSButton) { onDelete?(b.tag) }

    /// Satırı söndürür, sonra iş görür (liste ardından yeniden kurulur).
    func fadeRow(_ i: Int, then done: @escaping () -> Void) {
        guard !titles.isEmpty, list.arrangedSubviews.indices.contains(i) else { done(); return }
        let row = list.arrangedSubviews[i]
        Tween.fade(row, to: 0, duration: 0.35) { [weak self] in
            self?.titles = ["\u{0}"]   // bir sonraki set() mutlaka yeniden kursun
            done()
        }
    }
}

final class AyarClaudeSekme: SettingsPane {
    private let statusDot = AyarNokta()
    private let statusLabel = NSTextField(labelWithString: "")
    private let pathLabel = NSTextField(labelWithString: "")
    private var setupButton: NSButton!
    private let freqLabel = AyarUI.text("", width: SettingsPane.boxWidth - 146)
    private var usageGrid: NSGridView!
    private let usageNote = AyarUI.note("")
    private let rules = AyarSilinirListe(width: SettingsPane.boxWidth)
    private let touches = AyarSilinirListe(width: SettingsPane.boxWidth)
    private let touchOffNote = AyarUI.note(L("Dokunma sözlüğü şu an kapalı: liste saklanıyor ama uygulanmıyor (Özellikler)."))
    private let phrasesNote = AyarUI.note("")

    override func build() {
        section("Claude Code")
        statusLabel.font = .systemFont(ofSize: 13)
        statusLabel.textColor = Theme.ink
        pathLabel.font = .monospacedSystemFont(ofSize: 11, weight: .regular)
        pathLabel.textColor = Theme.faint
        pathLabel.lineBreakMode = .byTruncatingMiddle
        setupButton = AyarUI.button(L("Kurulum Sihirbazı…"), self, #selector(openSetup))
        add(AyarKutu([AyarUI.row([statusDot, statusLabel]), pathLabel,
                       AyarUI.note(L("Sagitta, düzeltme ve ilham için bilgisayarındaki Claude Code'u kendi oturumunla çağırır; ayrı bir API anahtarı gerekmez.")),
                       setupButton]))

        section(L("Nasıl çalışır"))
        let freq = NSStackView(views: [])
        freq.alignment = .firstBaseline
        let k = NSTextField(labelWithString: L("Sıklık"))
        k.font = .systemFont(ofSize: 12); k.textColor = Theme.faint; k.alignment = .right
        k.widthAnchor.constraint(equalToConstant: 132).isActive = true
        freq.addArrangedSubview(k); freq.addArrangedSubview(freqLabel)
        freq.spacing = 14
        add(AyarKutu([
            AyarUI.pair(L("Düzeltme"), L("Sonnet, düşük çaba: yalnızca yeni yazılan kısım")),
            AyarUI.pair(L("Notlar ve kurallar"), L("Sonnet, düşük çaba: ⟦…⟧ notlarını uygular")),
            AyarUI.pair(L("İlham  fn I"), L("Opus: imlecin çevresine bakıp kısa bir ilham")),
            AyarUI.pair(L("Editörün sorusu"), L("Opus: Okur Gözü'nde fn I")),
            freq,
        ], spacing: 8))

        section(L("Kullanım"))
        usageGrid = NSGridView(numberOfColumns: 5, rows: 0)
        usageGrid.columnSpacing = 22
        usageGrid.rowSpacing = 7
        add(AyarKutu([usageGrid, usageNote]))

        section(L("Kurallar"))
        rules.onDelete = { [weak self] i in guard let self else { return }; self.confirmDelete(self.rules, i, L("Bu kural silinsin mi?"), (Rules.all.indices.contains(i) ? Rules.all[i].title : nil)) { Rules.remove(at: i) } }
        add(AyarKutu([rules, phrasesNote,
                       AyarUI.note(L("Yeni kural: İleri modda ⌫ ile bir not aç ve “kural: /sy yazınca Saygılarımla” yaz."))]))

        section(L("Dokunma sözlüğü"))
        touches.onDelete = { [weak self] i in guard let self else { return }; self.confirmDelete(self.touches, i, L("Sözlükten silinsin mi?"), (Touch.all.indices.contains(i) ? Touch.all[i].title : nil)) { Touch.remove(at: i) } }
        add(AyarKutu([touches, touchOffNote,
                       AyarUI.note(L("fn Z ile geri aldığın düzeltmeler buraya yazılır; Claude onları bir daha yapmaz. Silersen yine düzeltebilir."))]))

        section(L("Gizlilik"))
        add(AyarKutu([
            AyarUI.text(L("Yazıların yalnızca senin bilgisayarında, seçtiğin klasörde durur. Düzeltme için yalnızca son turdan beri yeni yazılan kısım, onu anlamaya yetecek kısa bir bağlamla, senin kendi Claude Code oturumun üzerinden Claude'a gider. İlham isteyince imlecin çevresi, Okur Gözü'nde editörün sorusunu isteyince yazının tamamı gönderilir.")),
            AyarUI.note(L("Sagitta'nın kendine ait bir sunucusu yoktur; hiçbir şey toplamaz, saymaz, göndermez. Claude Code'un kendi kullanım koşulları geçerlidir.")),
        ]))
    }

    override func refresh() {
        if let exe = Claude.executable {
            statusDot.color = AyarUI.good
            statusLabel.stringValue = L("Claude Code bulundu")
            pathLabel.stringValue = (exe as NSString).abbreviatingWithTildeInPath
            setupButton.isHidden = true
        } else {
            statusDot.color = AyarUI.bad
            statusLabel.stringValue = L("Claude Code bulunamadı")
            pathLabel.stringValue = L("Kurulu olmalı ve oturum açılmış olmalı (claude komutu).")
            setupButton.isHidden = false
        }

        let mins = Int(EditorController.interval / 60)
        freqLabel.stringValue = Feature.turEsigi.isOn
            ? L("Yazarken %d dakikada bir, yeterince yeni metin biriktiyse (yaklaşık 400 harf ya da bir paragraf sonu). fn S ile hemen; yazı değiştirirken ve çıkışta da.", mins)
            : L("Yazarken %d dakikada bir, yeni metin varsa. fn S ile hemen; yazı değiştirirken ve çıkışta da.", mins)

        rules.set(Rules.all.map(\.title), empty: L("Henüz kural yok."))
        phrasesNote.stringValue = Paket.dini.isOn
            ? L("Hazır kalıplar (%d tane) Dinî paketle gelir, silinmez; Paketler'den kapatılabilir.", Phrases.items.count)
            : L("Hazır kalıplar (%d tane) Dinî paketle gelir, silinmez; Paketler'den açılabilir (şu an kapalı).", Phrases.items.count)
        touches.set(Touch.all.map(\.title), empty: L("Henüz boş."))
        touchOffNote.isHidden = Feature.dokunma.isOn

        DispatchQueue.global(qos: .utility).async { [weak self] in
            let u = KullanimOzeti.compute()
            DispatchQueue.main.async { [weak self] in self?.showUsage(u.week, u.month) }
        }
    }

    private func showUsage(_ w: KullanimOzeti.Period, _ m: KullanimOzeti.Period) {
        while usageGrid.numberOfRows > 0 { usageGrid.removeRow(at: 0) }
        func cell(_ s: String, head: Bool = false, faint: Bool = false) -> NSTextField {
            let l = NSTextField(labelWithString: s)
            l.font = head ? .systemFont(ofSize: 11, weight: .medium) : .monospacedDigitSystemFont(ofSize: 12.5, weight: .regular)
            l.textColor = head || faint ? Theme.faint : Theme.ink
            return l
        }
        usageGrid.addRow(with: [cell("", head: true), cell(L("Düzeltme"), head: true), cell(L("İlham"), head: true),
                                cell(L("Giden token"), head: true), cell(L("Gelen token"), head: true)])
        for (name, p) in [(L("Bu hafta"), w), (L("Bu ay"), m)] {
            usageGrid.addRow(with: [cell(name, faint: true), cell(KullanimOzeti.number(p.corrections)),
                                    cell(KullanimOzeti.number(p.inspirations)), cell(KullanimOzeti.number(p.input)),
                                    cell(KullanimOzeti.number(p.output))])
        }
        for c in 1..<5 { usageGrid.column(at: c).xPlacement = .trailing }
        let usd = String(format: "%.2f", locale: Dil.arayuz.locale, m.usd)
        usageNote.stringValue = L("Bilgisayarındaki kullanım kaydından hesaplanır; internete bağlanılmaz. Bu ayın API fiyatıyla karşılığı yaklaşık %@ $ (bilgi amaçlı; aboneliğinle kullanıyorsan ayrıca ödenmez).", usd)
        relayout()
    }

    /// Önce sorar; onaylanırsa satır yavaşça söner, sonra silinir.
    private func confirmDelete(_ list: AyarSilinirListe, _ i: Int, _ q: String, _ title: String?,
                               _ action: @escaping () -> Void) {
        guard let title, let w = view.window else { refresh(); return }
        let a = NSAlert()
        a.messageText = q
        a.informativeText = title
        a.addButton(withTitle: L("Sil"))
        a.addButton(withTitle: L("Vazgeç"))
        a.beginSheetModal(for: w) { [weak self] r in
            guard r == .alertFirstButtonReturn else { return }
            list.fadeRow(i) {
                action()
                self?.refresh()
            }
        }
    }

    @objc private func openSetup() { Onboarding.showSetup() }
}

// MARK: - Sesler

final class AyarSesSatiri: AyarSecim {
    let id: String
    private let name: String, desc: String

    init(id: String, title: String, width: CGFloat) {
        self.id = id
        // "EG Oreo — tok, derin" → ad + açıklama
        let parts = title.components(separatedBy: " — ")
        name = parts[0]
        desc = parts.dropFirst().joined(separator: " — ")
        super.init(frame: .zero)
        setAccessibilityLabel(title)
        translatesAutoresizingMaskIntoConstraints = false
        widthAnchor.constraint(equalToConstant: width).isActive = true
        heightAnchor.constraint(equalToConstant: 34).isActive = true
    }
    required init?(coder: NSCoder) { fatalError() }

    override func draw(_ dirty: NSRect) {
        let r = bounds.insetBy(dx: 1, dy: 1)
        let path = NSBezierPath(roundedRect: r, xRadius: 8, yRadius: 8)
        if isSelected { Theme.selection.setFill(); path.fill(); drawRing(path) }
        else if isHovered { Theme.selection.withAlphaComponent(0.5).setFill(); path.fill() }
        // Seçim noktası
        let dot = NSRect(x: 14, y: bounds.midY - 4.5, width: 9, height: 9)
        if isSelected { Theme.lavender.setFill(); NSBezierPath(ovalIn: dot).fill() }
        else { Theme.faint.withAlphaComponent(0.6).setStroke(); let p = NSBezierPath(ovalIn: dot); p.lineWidth = 1; p.stroke() }
        let n = NSAttributedString(string: name, attributes: [.font: NSFont.systemFont(ofSize: 13, weight: isSelected ? .medium : .regular),
                                                              .foregroundColor: Theme.ink])
        let ns = n.size()
        n.draw(at: NSPoint(x: 34, y: (bounds.height - ns.height) / 2))
        if !desc.isEmpty {
            let d = NSAttributedString(string: desc, attributes: [.font: NSFont.systemFont(ofSize: 12), .foregroundColor: Theme.faint])
            d.draw(at: NSPoint(x: 34 + ns.width + 12, y: (bounds.height - d.size().height) / 2))
        }
    }
}

final class AyarSesSekme: SettingsPane {
    private var rows: [AyarSesSatiri] = []
    private let volume = NSSegmentedControl()
    private var bell: NSSwitch!

    override func build() {
        section(L("Tuş sesi"))
        let box = AyarKutu(spacing: 2)
        func addRow(_ id: String, _ title: String) {
            let r = AyarSesSatiri(id: id, title: title, width: Self.boxWidth)
            r.onClick = { [weak self] in self?.choose(id) }
            rows.append(r)
            box.add(r)
        }
        addRow(KeySound.off, L("Kapalı — sessiz yazış"))
        // Paketler türlerine göre: mekanik, daktilo, yumuşak.
        for c in KeySound.Category.allCases {
            let packs = KeySound.packs(in: c)
            guard !packs.isEmpty else { continue }
            if let last = box.stack.arrangedSubviews.last { box.stack.setCustomSpacing(12, after: last) }
            let l = NSTextField(labelWithString: L(c.rawValue))
            l.font = .systemFont(ofSize: 11, weight: .medium)
            l.textColor = Theme.faint
            box.add(l)
            box.stack.setCustomSpacing(4, after: l)
            for p in packs { addRow(p.id, p.title) }
        }
        add(box)

        section(L("Ses düzeyi"))
        volume.segmentCount = KeySound.volumes.count
        for (i, v) in KeySound.volumes.enumerated() { volume.setLabel(L(v.0), forSegment: i) }
        volume.trackingMode = .selectOne
        volume.target = self
        volume.action = #selector(volumeChanged)
        add(AyarUI.row([volume, AyarUI.button(L("Dinle"), self, #selector(listen))], spacing: 14))
        let (ur, usw) = AyarUI.switchRow(L("Her tuşta aynı ses"), L("Harf, boşluk, Enter ve silme aynı tek sesi çıkarır; bırakma sesi yoktur."),
                                         on: KeySound.shared.uniform, tag: 0, target: self, action: #selector(toggleUniform(_:)))
        uniformSwitch = usw
        add(AyarKutu([ur]))

        section(L("İleri mod sesleri"))
        let info = AyarOzellikSekme.info(.sayoZili)
        let (r, sw) = AyarUI.switchRow(info.0, info.1, on: Feature.sayoZili.isOn, tag: 0, target: self, action: #selector(toggleBell(_:)))
        bell = sw
        add(AyarKutu([r, AyarUI.note(L("Zil yerelde üretilir ve tuş sesi düzeyine uyar; tuş sesi “Kapalı”yken o da susar."))]))
        add(AyarUI.note(L("Tuş sesleri gerçek mekanik klavye kayıtlarıdır (Mechvibes, MIT lisansı)."), width: Self.contentWidth))
    }

    override func refresh() {
        let id = KeySound.shared.packID
        for r in rows { r.isSelected = r.id == id }
        let vi = KeySound.volumes.firstIndex { $0.0 == KeySound.shared.volumeName } ?? 1
        volume.selectedSegment = vi
        volume.isEnabled = id != KeySound.off
        bell.state = Feature.sayoZili.isOn ? .on : .off
        uniformSwitch?.state = KeySound.shared.uniform ? .on : .off
    }

    private func choose(_ id: String) {
        KeySound.shared.packID = id
        KeySound.shared.preview()
        refresh()
    }

    @objc private func volumeChanged() {
        let i = volume.selectedSegment
        guard KeySound.volumes.indices.contains(i) else { return }
        KeySound.shared.volumeName = KeySound.volumes[i].0
        KeySound.shared.preview()
    }

    @objc private func listen() { KeySound.shared.preview() }

    @objc private func toggleBell(_ sw: NSSwitch) { Feature.sayoZili.isOn = sw.state == .on }

    private var uniformSwitch: NSSwitch?
    @objc private func toggleUniform(_ sw: NSSwitch) {
        KeySound.shared.uniform = sw.state == .on
        KeySound.shared.preview()
    }
}

// MARK: - Özellikler

final class AyarOzellikSekme: SettingsPane {
    private var switches: [Feature: NSSwitch] = [:]
    private var paketSwitches: [Paket: NSSwitch] = [:]

    /// Ayarlarda görünen kısa ad ve tek satırlık açıklama.
    static func info(_ f: Feature) -> (String, String) {
        switch f {
        case .dokunma: return (L("Dokunma sözlüğü"), L("fn Z ile geri aldığın bir düzeltmeyi Claude bir daha yapmaz."))
        case .hizliNot: return (L("Hızlı notlar"), L("⟦x⟧ son kelimeyi, ⟦xx⟧ son cümleyi, ⟦p⟧ paragrafı siler; ⟦?⟧ “buraya dön” işareti bırakır."))
        case .turEsigi: return (L("Akıllı tur"), L("Yeterince yeni metin birikmeden düzeltme turu başlamaz; daha az token gider."))
        case .ilhamOnbellek: return (L("İlham önbelleği"), L("Metin pek değişmediyse aynı ilhamı yeniden istemek yerine hatırlar."))
        case .iskelet: return (L("İskelet"), L("fn O: paragrafların ilk cümleleri ve uzunlukları, ters bir taslak gibi."))
        case .okurGozu: return (L("Okur Gözü"), L("fn R: yazıyı salt okunur, başka bir yazı tipiyle okursun; not bırakabilirsin."))
        case .sesliOkuma: return (L("Sesli okuma"), L("fn B: yazıyı Türkçe bir sesle okur; okunan cümle hafifçe belirir."))
        case .yanki: return (L("Yankı haritası"), L("Okur Gözü'nde yakın aralıkta tekrar eden kelimelerin altı soluk çizilir."))
        case .kesikler: return (L("Kesikler defteri"), L("Uzun silmeler kaybolmaz; Kesikler Defteri'nden geri alırsın."))
        case .derinOkuma: return (L("Derin okuma kendiliğinden"), L("fn 3 her zaman açar; bu açıksa yarım dakika dokunmayınca da açılır: yazı yan yana iki kopya olur, şaşı bakınca derinleşir."))
        case .yarinSatiri: return (L("Yarın satırı"), L("Kapanırken “Yarın nereden devam edeceksin?” diye tek satır sorar."))
        case .esik: return (L("Eşik"), L("Açılışta metinden önce bismillah ve dünkü satır belirir, sonra sessizce çekilir."))
        case .temmet: return (L("Temmet"), L("Yazıyı Bitir, sona tarihli ve kelime sayılı sakin bir bitiş satırı ekler."))
        case .sayoZili: return (L("Satır sonu zili"), L("İleri modda satır sonu zili ve şaryo sesi."))
        case .yaprak: return (L("Yaprak"), L("İleri modda her 250 kelimede kâğıt kayar; sayfa hissi verir."))
        case .vakitIsigi: return (L("Vakit ışığı"), L("Kâğıdın rengi gün boyu seherden yatsıya çok hafifçe kayar."))
        case .murekkepIzi: return (L("Mürekkep izi"), L("Kenar çubuğunda son üç haftanın suluboya lekeleri; sayı ve seri yok."))
        @unknown default: return (f.title, "")
        }
    }

    override func build() {
        section(L("Paketler"))
        add(AyarUI.note(L("Kişisel tercihe bağlı öğe grupları; hiçbiri zorunlu değil."), width: Self.contentWidth))
        let pbox = AyarKutu(spacing: 12)
        for p in Paket.allCases {
            let (r, sw) = AyarUI.switchRow(p.title, p.detail, on: p.isOn, tag: Paket.allCases.firstIndex(of: p) ?? 0,
                                           target: self, action: #selector(togglePaket(_:)))
            paketSwitches[p] = sw
            pbox.add(r)
        }
        add(pbox)
        add(AyarUI.note(L("Kapattığın özellik sessizce geri çekilir."), width: Self.contentWidth))
        for (g, list) in Feature.groups {
            section(g)
            let box = AyarKutu(spacing: 12)
            for f in list {
                let (t, d) = Self.info(f)
                let (r, sw) = AyarUI.switchRow(t, d, on: f.isOn, tag: Feature.allCases.firstIndex(of: f) ?? 0,
                                           target: self, action: #selector(toggle(_:)))
                switches[f] = sw
                box.add(r)
            }
            add(box)
        }
    }

    override func refresh() {
        for (f, sw) in switches { sw.state = f.isOn ? .on : .off }
        for (p, sw) in paketSwitches { sw.state = p.isOn ? .on : .off }
    }

    @objc private func togglePaket(_ sw: NSSwitch) {
        Paket.allCases[sw.tag].isOn = sw.state == .on
    }

    @objc private func toggle(_ sw: NSSwitch) {
        Feature.allCases[sw.tag].isOn = sw.state == .on
    }
}

// MARK: - Kısayollar

/// Tek tuş başlığı: yumuşak köşeli küçük kapak.
final class AyarTus: NSView {
    let text: String
    private let font = NSFont.systemFont(ofSize: 11.5, weight: .medium)

    init(_ t: String) {
        text = t
        super.init(frame: .zero)
        setContentHuggingPriority(.required, for: .horizontal)
    }
    required init?(coder: NSCoder) { fatalError() }

    override var intrinsicContentSize: NSSize {
        let w = (text as NSString).size(withAttributes: [.font: font]).width
        return NSSize(width: max(22, ceil(w) + 12), height: 21)
    }

    override func draw(_ dirty: NSRect) {
        let r = bounds.insetBy(dx: 0.5, dy: 1)
        let p = NSBezierPath(roundedRect: r, xRadius: 5, yRadius: 5)
        Theme.paper.setFill(); p.fill()
        Theme.faint.withAlphaComponent(0.55).setStroke(); p.lineWidth = 0.7; p.stroke()
        let s = NSAttributedString(string: text, attributes: [.font: font, .foregroundColor: Theme.ink])
        let sz = s.size()
        s.draw(at: NSPoint(x: (bounds.width - sz.width) / 2, y: (bounds.height - sz.height) / 2))
    }
}

final class AyarKisayolSekme: SettingsPane {
    /// Tuşlar boşlukla ayrılır ("fn S", "⌘ ⇧ G"); "·" iki ayrı kısayolu ayırır.
    static let groups: [(String, [(String, String)])] = [
        (L("Yazarken (fn)"), [
            ("fn S", L("Şimdi düzelt: yeni yazılanı Claude'a gönder ve kaydet")),
            ("fn I", L("İlham ver (Okur Gözü'nde: editörün sorusu)")),
            ("fn Z", L("Claude'un son düzeltmesini geri al")),
            ("fn D", L("İleri mod / serbest mod")),
            ("fn R", L("Okur Gözü")),
            ("fn T", L("Odak: tam ekran ve Rahatsız Etme")),
            ("fn O", L("İskelet")),
            ("fn B", L("Sesli oku (boşluk duraklatır)")),
            ("fn 3", L("Derin okuma (şaşı bakış)")),
            ("esc", L("Kartı kapat, sesli okumayı durdur")),
        ]),
        (L("İleri mod ve notlar"), [
            ("⌫", L("İleri modda: ⟦ not aç; bir daha ⌫: notu kapat ⟧")),
            ("⟦x⟧ · ⟦xx⟧", L("Son kelimeyi · son cümleyi sil")),
            ("⟦p⟧", L("Son paragrafı sil")),
            ("⟦?⟧", L("“Buraya dön” işareti (Claude'a gitmez)")),
        ]),
        (L("Dosya ve düzen"), [
            ("⌘ N", L("Yeni yazı")),
            ("⇧ ⌘ E", L("Dışa aktar (txt, md, PDF)")),
            ("⌘ P", L("Yazdır")),
            ("⌘ W", L("Pencereyi kapat")),
            ("⌘ F", L("Bul")),
            ("⌘ G · ⇧ ⌘ G", L("Sonrakini · öncekini bul")),
            ("⌘ E", L("Seçimi bulmak için kullan")),
        ]),
        (L("Görünüm ve uygulama"), [
            ("⌘ + · ⌘ - · ⌘ 0", L("Büyüt · küçült · gerçek boyut")),
            ("⌃ ⌘ S", L("Kenar çubuğu")),
            ("⌃ ⌘ F", L("Tam ekran")),
            ("⌘ ,", L("Ayarlar")),
            ("⌘ ?", L("Sagitta Kılavuzu")),
            ("⌘ Q", L("Çık (yazılar kaydedilir, son düzeltme yapılır)")),
        ]),
    ]

    private func caps(_ s: String) -> NSView {
        let row = NSStackView()
        row.spacing = 4
        for (i, combo) in s.components(separatedBy: " · ").enumerated() {
            if i > 0 {
                let dot = NSTextField(labelWithString: "·")
                dot.textColor = Theme.faint
                row.addArrangedSubview(dot)
            }
            for k in combo.split(separator: " ") { row.addArrangedSubview(AyarTus(String(k))) }
        }
        return row
    }

    override func build() {
        for (title, items) in Self.groups {
            section(title)
            let grid = NSGridView(numberOfColumns: 2, rows: 0)
            grid.columnSpacing = 18
            grid.rowSpacing = 8
            for (k, d) in items {
                let l = NSTextField(labelWithString: d)
                l.font = .systemFont(ofSize: 12.5)
                l.textColor = Theme.ink
                grid.addRow(with: [caps(k), l])
            }
            grid.column(at: 0).width = 150
            grid.column(at: 0).xPlacement = .trailing
            grid.rowAlignment = .none
            for r in 0..<grid.numberOfRows { grid.row(at: r).yPlacement = .center }
            add(AyarKutu([grid]))
        }

        section(L("🌐 fn tuşu"))
        add(AyarKutu([
            AyarUI.text(L("fn kısayollarının rahat çalışması için Sistem Ayarları → Klavye'de “🌐 tuşuna basınca” seçeneğini “Hiçbir şey yapma” yap. Yoksa fn'ye her basışta emoji paneli ya da dikte açılabilir.")),
            AyarUI.row([AyarUI.button(L("Klavye Ayarlarını Aç"), self, #selector(openKeyboard))]),
            AyarUI.note(L("Kısayollar bu sürümde değiştirilemez.")),
        ]))
    }

    @objc private func openKeyboard() {
        if let u = URL(string: "x-apple.systempreferences:com.apple.Keyboard-Settings.extension") {
            NSWorkspace.shared.open(u)
        }
    }
}
