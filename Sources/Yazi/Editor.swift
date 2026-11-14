import AppKit

/// Açık bir yazı: metin deposu + son kontrol edilen hâl (git'teki "son commit" gibi).
final class DocSession {
    let url: URL
    let storage = NSTextStorage()
    /// Claude'un en son baktığı metin. Şimdiki metinle farkı = yeni yazılanlar.
    /// Diske de yazılır: çökmede düzeltilmemiş kısım kaybolmasın.
    var baseline: String {
        didSet {
            guard baseline != oldValue else { return }
            Baselines.save(baseline, for: url)
            pendingSince = nil
        }
    }
    var busy = false
    /// fn+Z ile geri alınabilecek son düzeltme grubu.
    var lastBatch: [Change] = []
    /// Son grup düzeltme mi, not düzenlemesi mi (dokunma sözlüğü yalnızca düzeltmeleri öğrenir).
    enum BatchKind { case duzeltme, not }
    var lastBatchKind: BatchKind = .duzeltme
    /// Şüpheli yanıt geldi, bölge bir kez daha denenecek.
    var rejectedOnce = false
    /// Akıllı tur: metin ne zamandan beri düzeltilmeyi bekliyor.
    var pendingSince: Date?
    var saveWork: DispatchWorkItem?
    /// Bu yazıdan ayrılırken imlecin yeri; dönünce oraya gelinir.
    var lastSelection: NSRange?
    /// Açıldığı andaki metin (bu oturumda yazıldı mı? — "yarın" satırı için).
    let openedText: String
    /// Diske en son yazılan (ya da okunan) metin: değişmeyen yazı yeniden kaydedilmez,
    /// yalnızca bakıldı diye kenar çubuğunda en üste çıkmaz.
    var lastSaved: String

    init(url: URL) {
        self.url = url
        let text = Store.shared.read(url)
        if let b = Baselines.load(for: url) {
            baseline = b
        } else {
            baseline = text
            Baselines.save(text, for: url)
        }
        openedText = text
        lastSaved = text
        storage.setAttributedString(NSAttributedString(string: text, attributes: Theme.bodyAttributes))
    }
}

/// Zengin metin yapıştırmasın, yazı hep aynı görünsün.
final class YaziTextView: NSTextView {
    /// Daktilo modu: imleç görünmez, ⌘Z çalışmaz, ⌫ not açar/kapatır.
    var typewriter = false {
        didSet {
            insertionPointColor = typewriter ? .clear : Theme.lavender
            updateInsertionPointStateAndRestartTimer(true)
            needsDisplay = true
        }
    }
    var onBackspace: (() -> Void)?
    /// Okur Gözü: metin salt okunur, ⌫ tıklanan yerde not açar/kapatır.
    var reader = false
    var onReaderBackspace: (() -> Void)?

    /// Daktilo modunda yapıştırma ve sürükle-bırak yok: her harf elle yazılır.
    var onBlocked: (() -> Void)?

    override func paste(_ sender: Any?) {
        if typewriter { onBlocked?(); return }
        pasteAsPlainText(sender)
    }
    override func pasteAsPlainText(_ sender: Any?) {
        if typewriter { onBlocked?(); return }
        super.pasteAsPlainText(sender)
    }
    override func pasteAsRichText(_ sender: Any?) {
        if typewriter { onBlocked?(); return }
        super.pasteAsPlainText(sender)
    }
    override func performDragOperation(_ sender: NSDraggingInfo) -> Bool {
        if typewriter { onBlocked?(); return false }
        return super.performDragOperation(sender)
    }
    override func readSelection(from pboard: NSPasteboard, type: NSPasteboard.PasteboardType) -> Bool {
        if typewriter { return false }
        return super.readSelection(from: pboard, type: type)
    }

    override func deleteBackward(_ sender: Any?) {
        if typewriter && !hasMarkedText() { onBackspace?(); return }
        if reader && !hasMarkedText() { onReaderBackspace?(); return }
        super.deleteBackward(sender)
    }

    override func drawInsertionPoint(in rect: NSRect, color: NSColor, turnedOn flag: Bool) {
        if typewriter { return }
        super.drawInsertionPoint(in: rect, color: color, turnedOn: flag)
    }

    @objc func undo(_ sender: Any?) {
        if !typewriter, !reader, let u = undoManager, u.canUndo { u.undo() }
    }
    @objc func redo(_ sender: Any?) {
        if !typewriter, !reader, let u = undoManager, u.canRedo { u.redo() }
    }
    override func validateUserInterfaceItem(_ item: NSValidatedUserInterfaceItem) -> Bool {
        switch item.action {
        case #selector(YaziTextView.undo(_:)): return !typewriter && !reader && (undoManager?.canUndo ?? false)
        case #selector(YaziTextView.redo(_:)): return !typewriter && !reader && (undoManager?.canRedo ?? false)
        default: return super.validateUserInterfaceItem(item)
        }
    }
}

/// Seçili satırı soluk pastel bir zeminle gösterir (mavi vurgu yok).
final class PastelRowView: NSTableRowView {
    override func drawSelection(in dirtyRect: NSRect) {
        Theme.selection.setFill()
        NSBezierPath(roundedRect: bounds.insetBy(dx: 8, dy: 2), xRadius: 9, yRadius: 9).fill()
    }
    override var isEmphasized: Bool { get { false } set {} }
}

final class SidebarController: NSViewController, NSTableViewDataSource, NSTableViewDelegate {
    var urls: [URL] = []
    var onSelect: ((URL) -> Void)?
    let table = NSTableView()
    /// Liste program tarafından yenilenirken seçim değişikliği "yazıyı aç" sayılmasın.
    private var reloading = false

    override func loadView() {
        let bg = PaperView(color: Theme.sidebar)
        let scroll = NSScrollView()
        scroll.drawsBackground = false
        scroll.hasVerticalScroller = true
        scroll.autohidesScrollers = true
        scroll.scrollerStyle = .overlay
        scroll.translatesAutoresizingMaskIntoConstraints = false
        table.addTableColumn(NSTableColumn(identifier: .init("yazi")))
        table.headerView = nil
        table.backgroundColor = .clear
        table.rowHeight = 56
        table.intercellSpacing = NSSize(width: 0, height: 2)
        table.style = .plain
        table.dataSource = self
        table.delegate = self
        scroll.documentView = table
        bg.addSubview(scroll)
        NSLayoutConstraint.activate([
            scroll.leadingAnchor.constraint(equalTo: bg.leadingAnchor),
            scroll.trailingAnchor.constraint(equalTo: bg.trailingAnchor),
            scroll.topAnchor.constraint(equalTo: bg.topAnchor, constant: 44),
            scroll.bottomAnchor.constraint(equalTo: bg.bottomAnchor),
        ])
        view = bg
    }

    func reload(selecting url: URL?) {
        reloading = true
        defer { reloading = false }
        urls = Store.shared.list()
        table.reloadData()
        if let url, let i = urls.firstIndex(of: url) {
            table.selectRowIndexes([i], byExtendingSelection: false)
        }
    }

    func numberOfRows(in tableView: NSTableView) -> Int { urls.count }

    func tableView(_ tableView: NSTableView, rowViewForRow row: Int) -> NSTableRowView? { PastelRowView() }

    func tableView(_ tableView: NSTableView, viewFor tableColumn: NSTableColumn?, row: Int) -> NSView? {
        let url = urls[row]
        let f = NSTextField(labelWithString: "")
        f.lineBreakMode = .byTruncatingTail
        f.maximumNumberOfLines = 2
        let s = NSMutableAttributedString(string: Self.title(of: url) + "\n", attributes: [
            .font: Theme.titleFont,
            .foregroundColor: Theme.ink])
        s.append(NSAttributedString(string: Self.date(of: url), attributes: [
            .font: Theme.uiFont, .foregroundColor: Theme.faint]))
        s.append(Ritual.finishedBadge(for: url))
        f.attributedStringValue = s
        let cell = NSTableCellView()
        f.translatesAutoresizingMaskIntoConstraints = false
        cell.addSubview(f)
        NSLayoutConstraint.activate([
            f.leadingAnchor.constraint(equalTo: cell.leadingAnchor, constant: 20),
            f.trailingAnchor.constraint(equalTo: cell.trailingAnchor, constant: -14),
            f.centerYAnchor.constraint(equalTo: cell.centerYAnchor),
        ])
        return cell
    }

    func tableViewSelectionDidChange(_ n: Notification) {
        guard !reloading else { return }
        let r = table.selectedRow
        if r >= 0 && r < urls.count { onSelect?(urls[r]) }
    }

    static func title(of url: URL) -> String {
        let text = Store.shared.read(url)
        for line in text.split(separator: "\n") {
            let t = line.trimmingCharacters(in: .whitespaces)
            if t.isEmpty || t.hasPrefix("بِسْمِ") { continue }
            return String(t.prefix(40))
        }
        return L("Yeni yazı")
    }

    static func date(of url: URL) -> String {
        let f = DateFormatter()
        f.locale = Dil.arayuz.locale
        f.dateFormat = "d MMMM, HH.mm"
        return f.string(from: Store.shared.modified(url))
    }
}

/// Düz renkli zemin (dinamik renge uyar).
final class PaperView: NSView {
    let color: NSColor
    init(color: NSColor) {
        self.color = color
        super.init(frame: .zero)
        wantsLayer = true
    }
    required init?(coder: NSCoder) { fatalError() }
    override func updateLayer() { layer?.backgroundColor = color.cgColor }
}

final class EditorController: NSWindowController, NSWindowDelegate, NSTextViewDelegate, NSTextStorageDelegate {
    var sessions: [URL: DocSession] = [:]
    var current: DocSession!

    let split = NSSplitViewController()
    let sidebar = SidebarController()
    var sidebarItem: NSSplitViewItem!
    let scroll = NSScrollView()
    var textView: YaziTextView!
    let status = StatusLabel()
    let card = InspirationCard()
    /// Metnin arkasındaki canlı zemin (Zemin.swift).
    let zemin = ZeminView()
    /// Derin okuma (fn 3, DerinOkuma.swift).
    let derin = DerinOkumaView()
    var checkTimer: Timer?
    /// TextKit 1'de sahiplik zinciri metin deposundan başlar; boş bir kök tutulmazsa
    /// yerleşim yöneticisi hemen bellekten silinir.
    let rootStorage = NSTextStorage()
    /// Daktilo modu (fn+D): yalnızca sona yazılır.
    var typewriter: Bool {
        get { UserDefaults.standard.bool(forKey: "daktilo") }
        set { UserDefaults.standard.set(newValue, forKey: "daktilo") }
    }
    /// Programın kendi değişiklikleri (Claude, notlar) daktilo kilidine takılmasın.
    var internalEdit = false

    /// Kontrol aralığı: 5 dakika.
    static let interval: TimeInterval = 300

    init() {
        let w = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 1100, height: 760),
                         styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView],
                         backing: .buffered, defer: false)
        w.titlebarAppearsTransparent = true
        w.titleVisibility = .hidden
        w.backgroundColor = Theme.paper
        w.appearance = Theme.windowAppearance
        w.collectionBehavior.insert(.fullScreenPrimary)
        w.setFrameAutosaveName("YaziPencere")
        w.minSize = NSSize(width: 520, height: 400)
        super.init(window: w)
        w.delegate = self
        buildUI()
        Ritual.shared.attach(self)
        w.center()
        openInitial()
        checkTimer = Timer.scheduledTimer(withTimeInterval: Self.interval, repeats: true) { [weak self] _ in
            self?.periodicCheck()
        }
    }
    required init?(coder: NSCoder) { fatalError() }

    // MARK: - Arayüz

    func buildUI() {
        // Metin yığını (TextKit 1: geçici renk nitelikleri ile yumuşak geçiş için).
        let lm = NSLayoutManager()
        let tc = NSTextContainer(size: NSSize(width: 0, height: CGFloat.greatestFiniteMagnitude))
        tc.widthTracksTextView = true
        lm.addTextContainer(tc)
        rootStorage.addLayoutManager(lm)
        let tv = YaziTextView(frame: .zero, textContainer: tc)
        tv.isVerticallyResizable = true
        tv.isHorizontallyResizable = false
        tv.autoresizingMask = [.width]
        tv.minSize = NSSize(width: 0, height: 0)
        tv.maxSize = NSSize(width: CGFloat.greatestFiniteMagnitude, height: CGFloat.greatestFiniteMagnitude)
        tv.isRichText = true
        tv.importsGraphics = false
        tv.allowsUndo = true
        tv.usesFindBar = true
        tv.isAutomaticQuoteSubstitutionEnabled = false
        tv.isAutomaticDashSubstitutionEnabled = false
        tv.isAutomaticTextReplacementEnabled = false
        tv.isAutomaticSpellingCorrectionEnabled = false
        tv.isContinuousSpellCheckingEnabled = false
        tv.isGrammarCheckingEnabled = false
        tv.drawsBackground = true
        tv.backgroundColor = Theme.paper
        tv.insertionPointColor = Theme.lavender
        tv.selectedTextAttributes = [.backgroundColor: Theme.selection]
        tv.typingAttributes = Theme.bodyAttributes
        tv.delegate = self
        tv.typewriter = typewriter
        tv.onBackspace = { [weak self] in self?.toggleNote() }
        tv.onBlocked = { [weak self] in self?.status.show(L("İleri modda yapıştırma yok, elle yaz · fn D serbest")) }
        textView = tv

        scroll.documentView = tv
        scroll.hasVerticalScroller = true
        scroll.autohidesScrollers = true
        scroll.scrollerStyle = .overlay
        scroll.drawsBackground = true
        scroll.backgroundColor = Theme.paper
        scroll.translatesAutoresizingMaskIntoConstraints = false
        scroll.contentView.postsFrameChangedNotifications = true
        NotificationCenter.default.addObserver(self, selector: #selector(layoutColumn),
                                               name: NSView.frameDidChangeNotification, object: scroll.contentView)

        let editorVC = NSViewController()
        let editorView = PaperView(color: Theme.paper)
        editorView.addSubview(scroll)
        editorView.addSubview(status)
        editorView.addSubview(card)
        NSLayoutConstraint.activate([
            scroll.leadingAnchor.constraint(equalTo: editorView.leadingAnchor),
            scroll.trailingAnchor.constraint(equalTo: editorView.trailingAnchor),
            scroll.topAnchor.constraint(equalTo: editorView.topAnchor),
            scroll.bottomAnchor.constraint(equalTo: editorView.bottomAnchor),
            status.leadingAnchor.constraint(equalTo: editorView.leadingAnchor, constant: 22),
            status.bottomAnchor.constraint(equalTo: editorView.bottomAnchor, constant: -16),
            card.centerXAnchor.constraint(equalTo: editorView.centerXAnchor),
            card.bottomAnchor.constraint(equalTo: editorView.bottomAnchor, constant: -36),
            card.widthAnchor.constraint(equalToConstant: 520),
        ])
        zemin.install(in: editorView, editor: self)
        derin.install(in: editorView, editor: self)
        editorVC.view = editorView

        sidebar.onSelect = { [weak self] url in self?.switchTo(url) }
        sidebarItem = NSSplitViewItem(sidebarWithViewController: sidebar)
        sidebarItem.minimumThickness = 210
        sidebarItem.maximumThickness = 300
        sidebarItem.canCollapse = true
        split.addSplitViewItem(sidebarItem)
        let editorItem = NSSplitViewItem(viewController: editorVC)
        split.addSplitViewItem(editorItem)
        split.splitView.dividerStyle = .thin
        window?.contentViewController = split
        window?.setContentSize(NSSize(width: 1100, height: 760))
    }

    /// Sagitta sütununu ortada, okunur genişlikte tutar.
    @objc func layoutColumn() {
        let w = scroll.contentView.bounds.width
        let side = max(48, (w - textColumnWidth) / 2)
        textView.textContainerInset = NSSize(width: side, height: 90)
    }

    // MARK: - Yazılar

    func openInitial() {
        let urls = Store.shared.list()
        let url = urls.first ?? Store.shared.newDocument()
        show(session(for: url))
        sidebar.reload(selecting: url)
        placeCursorAtEnd()
        startThreshold()
    }

    func session(for url: URL) -> DocSession {
        if let s = sessions[url] { return s }
        let s = DocSession(url: url)
        s.storage.delegate = self
        restyle(s.storage, range: NSRange(location: 0, length: s.storage.length))
        sessions[url] = s
        return s
    }

    /// Gösterilmekte olan (geçiş sürerken: gösterilecek) yazı.
    private var shownURL: URL?

    func show(_ s: DocSession) {
        shownURL = s.url
        card.hide()
        leaveReadingModes()
        let swap = { [self] in
            textView.layoutManager?.replaceTextStorage(s.storage)
            current = s
            textView.undoManager?.removeAllActions()
            layoutColumn()
        }
        if current == nil { swap(); return }
        // Sagitta değişirken metin yavaşça söner ve yenisi belirir.
        current?.lastSelection = textView.selectedRange()
        Tween.fade(scroll, to: 0, duration: 0.3) { [self] in
            swap()
            restoreCursor(s)
            Tween.fade(scroll, to: 1, duration: 0.5)
        }
    }

    func switchTo(_ url: URL) {
        // Geçiş sürerken A→B→A tıklanırsa A'ya dönülsün (current henüz A'dır).
        guard url != (shownURL ?? current?.url) else { return }
        let old = current!
        flushSave(old)
        if old.url != url { check(old, includeTail: true) }
        show(session(for: url))
    }

    @objc func newDocument(_ sender: Any?) {
        if let c = current { flushSave(c); check(c, includeTail: true) }
        let url = Store.shared.newDocument()
        sidebar.reload(selecting: url)
        show(session(for: url))
        Store.shared.commit()
    }

    @objc func toggleSidebarAnimated(_ sender: Any?) {
        NSAnimationContext.runAnimationGroup { ctx in
            ctx.duration = 0.45
            ctx.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
            sidebarItem.animator().isCollapsed.toggle()
        }
    }

    func restoreCursor(_ s: DocSession) {
        guard !typewriter, let r = s.lastSelection, r.upperBound <= s.storage.length else { placeCursorAtEnd(); return }
        textView.setSelectedRange(r)
        textView.scrollRangeToVisible(r)
        window?.makeFirstResponder(textView)
    }

    func placeCursorAtEnd() {
        textView.setSelectedRange(NSRange(location: textView.string.utf16.count, length: 0))
        textView.scrollRangeToVisible(textView.selectedRange())
        window?.makeFirstResponder(textView)
    }

    func scheduleSave(_ s: DocSession) {
        s.saveWork?.cancel()
        let work = DispatchWorkItem { [weak self] in
            guard let self, self.save(s) else { return }
            self.sidebar.reload(selecting: self.current?.url)
        }
        s.saveWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.2, execute: work)
    }

    func flushSave(_ s: DocSession) {
        s.saveWork?.cancel()
        s.saveWork = nil
        save(s)
    }

    /// Değiştiyse diske yazar; yazdıysa true.
    @discardableResult
    func save(_ s: DocSession) -> Bool {
        let text = s.storage.string
        guard text != s.lastSaved else { return false }
        Store.shared.write(text, to: s.url)
        s.lastSaved = text
        return true
    }

    // MARK: - Biçim (bismillah satırı + gövde)

    static func isBismillah(_ ns: NSString, paragraph: NSRange) -> Bool {
        paragraph.location == 0 && ns.substring(with: paragraph).hasPrefix("بِسْمِ")
    }

    /// Bismillah paragrafının bittiği yer (Claude oraya hiç dokunmaz).
    static func protectedEnd(_ ns: NSString) -> Int {
        guard ns.length > 0 else { return 0 }
        let p = ns.paragraphRange(for: NSRange(location: 0, length: 0))
        return isBismillah(ns, paragraph: p) ? p.upperBound : 0
    }

    func restyle(_ ts: NSTextStorage, range: NSRange) {
        let ns = ts.string as NSString
        guard ns.length > 0 else { return }
        let r = ns.paragraphRange(for: NSIntersectionRange(range, NSRange(location: 0, length: ns.length)))
        ns.enumerateSubstrings(in: r, options: [.byParagraphs, .substringNotRequired]) { _, _, enclosing, _ in
            let attrs = Self.isBismillah(ns, paragraph: enclosing) ? Theme.arabicAttributes
                : Ritual.isTemmet(ns, paragraph: enclosing) ? Theme.temmetAttributes : Theme.bodyAttributes
            ts.setAttributes(attrs, range: enclosing)
        }
        let notes = Notes.scan(ns)
        for n in notes.closed + (notes.open.map { [$0] } ?? []) where NSIntersectionRange(n, r).length > 0 {
            ts.setAttributes(Theme.noteAttributes, range: n)
        }
        styleMarkers(ts, in: r)
    }

    /// Bir konumda yazılan karakterin biçimi: bismillah, not ya da gövde.
    static func attributes(_ ns: NSString, at loc: Int, isMarker: Bool = false) -> [NSAttributedString.Key: Any] {
        if loc < protectedEnd(ns) && loc > 0 && ns.character(at: loc - 1) != 10 { return Theme.arabicAttributes }
        if isMarker || Notes.isOpen(ns, at: loc) { return Theme.noteAttributes }
        if Ritual.inTemmet(ns, at: loc) { return Theme.temmetAttributes }
        return Theme.bodyAttributes
    }

    func textStorage(_ ts: NSTextStorage, willProcessEditing mask: NSTextStorageEditActions,
                     range: NSRange, changeInLength delta: Int) {
        guard mask.contains(.editedCharacters), range.length > 0 else { return }
        // Yalnızca yeni yazılan karakterlere ve yalnızca gerekirse dokun. Bütün paragrafı
        // yeniden biçimlendirmek, düzenlenen aralığı genişletip imleci paragraf sonuna atıyordu.
        let ns = ts.string as NSString
        let para = ns.paragraphRange(for: NSRange(location: range.location, length: 0))
        let attrs = Self.isBismillah(ns, paragraph: para) ? Theme.arabicAttributes
            : Self.attributes(ns, at: range.location, isMarker: Notes.isMarker(ns.character(at: range.location)))
        let want = attrs[.font] as? NSFont
        let wantColor = attrs[.foregroundColor] as? NSColor
        var needs = false
        ts.enumerateAttributes(in: range) { a, _, stop in
            if (a[.font] as? NSFont) != want || (a[.foregroundColor] as? NSColor) != wantColor {
                needs = true; stop.pointee = true
            }
        }
        if needs { ts.setAttributes(attrs, range: range) }
    }

    func textViewDidChangeSelection(_ n: Notification) {
        if UserDefaults.standard.bool(forKey: "yaziDebug") {
            let r = textView.selectedRange()
            let stack = Thread.callStackSymbols.prefix(14).map { $0.replacingOccurrences(of: "  ", with: "") }.joined(separator: "\n")
            Store.shared.log(["sel": r.location, "len": textView.string.utf16.count, "stack": stack], file: "debug.jsonl")
        }
        let ns = textView.string as NSString
        let loc = textView.selectedRange().location
        textView.typingAttributes = Self.attributes(ns, at: loc)
    }

    // MARK: - Daktilo modu (fn+D)

    @objc func toggleTypewriter(_ sender: Any? = nil) {
        if !typewriter { reading.ileriOnce = false; leaveReader() }   // Okur Gözü ile İleri mod bir arada olmaz
        typewriter.toggle()
        textView.typewriter = typewriter
        if typewriter {
            placeCursorAtEnd()
            status.show(L("İleri mod: yalnızca ileri · ⌫ not açar, ⌫ kapatır"), for: 4)
        } else {
            if let s = current, Notes.scan(s.storage.string as NSString).open != nil { appendMarker(Notes.close, to: s) }
            status.show(L("serbest mod · fn D ile akışa dön"))
        }
    }

    /// ⌫: not aç ya da kapat.
    func toggleNote() {
        guard let s = current else { return }
        let ns = s.storage.string as NSString
        appendMarker(Notes.isOpen(ns, at: ns.length) ? Notes.close : Notes.open, to: s)
    }

    func appendMarker(_ m: String, to s: DocSession) {
        internalEdit = true
        defer { internalEdit = false }
        let end = NSRange(location: s.storage.length, length: 0)
        let str = NSAttributedString(string: m, attributes: Theme.noteAttributes)
        if s === current {
            guard textView.shouldChangeText(in: end, replacementString: m) else { return }
            s.storage.replaceCharacters(in: end, with: str)
            textView.didChangeText()
            textView.setSelectedRange(NSRange(location: s.storage.length, length: 0))
            textView.scrollRangeToVisible(textView.selectedRange())
        } else {
            s.storage.replaceCharacters(in: end, with: str)
            scheduleSave(s)
        }
        if m == Notes.close { styleMarkers(s.storage, in: NSRange(location: max(0, s.storage.length - 1), length: 1)) }
    }

    func textView(_ tv: NSTextView, shouldChangeTextIn r: NSRange, replacementString str: String?) -> Bool {
        if let ok = readerShouldChange(r, str) { return ok }
        guard typewriter, !internalEdit else { if !internalEdit { keepCut(r) }; return true }
        let len = (tv.string as NSString).length
        guard r.upperBound == len else { return false }
        if tv.hasMarkedText() { return r.location >= tv.markedRange().location }
        guard r.length == 0, let str, !str.contains(Notes.open), !str.contains(Notes.close) else { return false }
        return true
    }

    func textView(_ tv: NSTextView, willChangeSelectionFromCharacterRange old: NSRange,
                  toCharacterRange new: NSRange) -> NSRange {
        if let r = readerSelection(new) { return r }
        guard typewriter, !internalEdit, !tv.hasMarkedText() else { return new }
        return NSRange(location: (tv.string as NSString).length, length: 0)
    }

    func textDidChange(_ n: Notification) {
        scheduleSave(current)
        card.dim()
    }

    // MARK: - Düzeltme (git gibi: son bakılan hâl ile şimdiki arasındaki fark)

    func periodicCheck() {
        for s in sessions.values where s.storage.string != s.baseline || Notes.has(s.storage.string) {
            if Feature.turEsigi.isOn && !roundDue(s) { continue }
            check(s, includeTail: false)
        }
    }

    /// fn+S
    @objc func checkNow(_ sender: Any? = nil) {
        TanitimTuru.bildir(.fnS)   // tanıtım turu
        guard let s = current else { return }
        flushSave(s)
        if s.storage.string == s.baseline && !QuickNotes.blocking(s.storage.string, quick: Feature.hizliNot.isOn) {
            status.show(L("her şey yerli yerinde"))
            Store.shared.commit()
            return
        }
        check(s, includeTail: true, manual: true)
    }

    func check(_ s: DocSession, includeTail: Bool, manual: Bool = false,
                       notesHandled: Bool = false, quickHandled: Bool = false, done: (() -> Void)? = nil) {
        guard !s.busy else { done?(); return }
        // Okur Gözü'nde açık not: periyodik tur bekler, fn+S/çıkış onu yerinde kapatır.
        if readerNoteOpen(s) { guard includeTail else { done?(); return }; closeReaderNote() }
        // Önce daktilo notları: açık not varsa yazar hâlâ yazıyordur (elle ya da çıkışta kapatılır).
        let notes = Notes.scan(s.storage.string as NSString)
        if notes.open != nil {
            guard includeTail else { done?(); return }
            appendMarker(Notes.close, to: s)
        }
        let quick = Feature.hizliNot.isOn
        // Hızlı notlar (⟦x⟧ ⟦xx⟧ ⟦p⟧) Claude'a gitmeden burada uygulanır.
        if quick && !quickHandled && applyQuickNotes(s, then: { [weak self] in
            self?.check(s, includeTail: includeTail, manual: manual, notesHandled: notesHandled,
                        quickHandled: true, done: done)
        }) { return }
        if QuickNotes.blocking(s.storage.string, quick: quick) {
            // Notlar işlenemediyse düzeltmeye gönderme; sonraki tura kalsın.
            guard !notesHandled else { if s === current { status.hide() }; done?(); return }
            processNotes(s) { [weak self] ok in
                guard ok else { done?(); return }
                self?.check(s, includeTail: includeTail, manual: manual, notesHandled: true,
                            quickHandled: quickHandled, done: done)
            }
            return
        }
        let text = s.storage.string
        guard text != s.baseline else { done?(); return }
        let ns = text as NSString
        let protect = Self.protectedEnd(ns)
        let oldBase = s.baseline
        guard let (found, foundTail) = Diff.region(old: oldBase as NSString, new: ns,
                                                   includeTail: includeTail, protect: protect) else {
            s.baseline = text; done?(); return
        }
        var reg = found
        var tail = foundTail
        if reg.length == 0 {
            if tail == nil { s.baseline = text }
            if manual { status.show(L("her şey yerli yerinde")) }
            done?(); return
        }
        // Çok uzun bölge bir cümle sonunda kesilir; kalanı sonraki tura bekler.
        var clipped = reg.length > 12000
        reg = Diff.clip(reg, in: ns, limit: 12000)
        // Temmet satırına Claude dokunmaz; ondan sonrası bekleyen kalır.
        let beforeTemmet = reg.upperBound
        reg = Ritual.excludingTemmet(reg, in: ns)
        if reg.upperBound < beforeTemmet { clipped = true }
        if reg.length == 0 { if tail == nil && !clipped { s.baseline = text }; done?(); return }
        if quick {
            // ⟦?⟧ içindeki "?" cümle sonu sayılmasın: işaret bölünmesin.
            reg = QuickNotes.expand(reg, in: ns)
            if let t = tail { tail = max(t, reg.upperBound) }
        }

        let original = ns.substring(with: reg)
        let ctxStart = max(protect, reg.location - 400)
        var context = ns.substring(with: NSRange(location: ctxStart, length: reg.location - ctxStart))
        let preStart = max(0, reg.location - 40)
        let pre = ns.substring(with: NSRange(location: preStart, length: reg.location - preStart))
        let postLen = min(40, ns.length - reg.upperBound)
        let post = ns.substring(with: NSRange(location: reg.upperBound, length: postLen))
        // Yazarın değiştirme kuralları (/bs → …) yerelde uygulanır; Claude düzeltilmiş hâli görür.
        var prepared = Rules.apply(to: original)
        if Phrases.active { prepared = Phrases.apply(to: prepared) }
        // ⟦?⟧ işaretleri Claude'a gitmez; dönüşte yerlerine konur.
        let (sendText, marks) = quick ? QuickNotes.strip(prepared) : (prepared, [])
        if quick { context = QuickNotes.strip(context).0 }
        let input = "BAĞLAM:\n\(context.isEmpty ? "(yok)" : context)\n\nMETİN:\n\(sendText)"
        let system = Claude.correctionPrompt() + Rules.promptSuffix + Phrases.promptSuffix(Dil.yazi)

        /// Yanıtı (ya da reddedildiyse hazırlanmış metni) uygular, "son bakılan hâl"i ilerletir.
        let finish: (String, Bool) -> Void = { [weak self] reply, rejected in
            guard let self else { return }
            var corrected = reply
            if Phrases.active { corrected = Phrases.apply(to: corrected) }
            corrected = QuickNotes.reinsert(marks, stripped: sendText, corrected: corrected)
            var forward = Ritual.sparingTemmet(Diff.changes(original: original, corrected: corrected, pre: pre, post: post, base: preStart), in: text)
            // fn+Z ile geri alınmış çiftler bir daha uygulanmaz.
            if Feature.dokunma.isOn { forward = forward.filter { !Touch.contains($0.from, $0.to) } }
            let (fixed, applied) = Diff.applyReporting(forward, to: text)
            let delta = applied.reduce(0) { $0 + ($1.to as NSString).length - ($1.from as NSString).length }
            if rejected && !s.rejectedOnce {
                // Şüpheli yanıt: bölge bakılmamış sayılır, bir sonraki turda bir kez daha denenir.
                s.rejectedOnce = true
            } else {
                s.rejectedOnce = false
                // Yeni "son bakılan hâl": istek anındaki metnin düzeltilmiş hâli.
                let fb = fixed as NSString
                if clipped {
                    // Kesilen yerden sonrası bakılmamış kalır (eski hâlle ortak sonu korunur).
                    let ob = oldBase as NSString
                    let cut = max(0, min(fb.length, reg.upperBound + delta))
                    let sfx = Diff.commonSuffix(ob, ns, limit: ns.length - reg.upperBound)
                    s.baseline = fb.substring(to: cut) + ob.substring(from: ob.length - sfx)
                } else if let t = tail {
                    s.baseline = fb.substring(to: max(0, min(fb.length, t + delta)))
                } else {
                    s.baseline = fixed
                }
            }
            if forward.isEmpty {
                if s === self.current { self.status.show(manual ? L("her şey yerli yerinde") : "", for: 1.5) }
                Store.shared.commit()
                done?(); return
            }
            self.applyChanges(forward, to: s) { _, inverse in
                s.lastBatch = inverse
                s.lastBatchKind = .duzeltme
                self.flushSave(s)
                Store.shared.commit()
                if s === self.current { self.status.hide() }
                done?()
            }
        }

        // Yalnızca ⟦?⟧ işaretinden ibaret bölge Claude'a gitmez.
        if sendText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { finish(sendText, false); return }

        s.busy = true
        if s === current { status.show(L("düzeltiliyor"), for: nil) }

        Claude.run(model: "sonnet", system: system, input: input, effort: "low") { [weak self] result in
            guard let self else { return }
            s.busy = false
            switch result {
            case .failure(let e):
                NSLog("Sagitta: düzeltme başarısız: \(e)")
                if s === self.current {
                    self.status.show(Claude.executable == nil ? L("claude bulunamadı") : L("Claude'a ulaşılamadı, sonra denerim"), for: 4)
                }
                done?()
            case .success(let r):
                Claude.logUsage(kind: "duzeltme", r)
                let corrected = Self.clean(r.text)
                if Self.plausible(sendText, corrected) {
                    finish(corrected, false)
                } else {
                    NSLog("Sagitta: şüpheli yanıt atlandı: \(corrected.prefix(200))")
                    finish(sendText, true)   // kurallar yine de uygulansın
                }
            }
        }
    }

    /// Notları Claude'a gönderir, istenen değişiklikleri uygular, notları siler.
    func processNotes(_ s: DocSession, then: @escaping (Bool) -> Void) {
        let ns = s.storage.string as NSString
        let quick = Feature.hizliNot.isOn
        let closed = QuickNotes.forClaude(ns, quick: quick)
        guard let first = closed.first, let last = closed.last else { then(true); return }
        let start = max(Self.protectedEnd(ns), first.location - 6000)
        var window = ns.substring(with: NSRange(location: start, length: last.upperBound - start))
        if quick { window = QuickNotes.strip(window).0 }   // ⟦?⟧ Claude'a gitmez
        let sent = closed.map { ns.substring(with: $0) }

        s.busy = true
        if s === current { status.show(L("notlar işleniyor"), for: nil) }
        Claude.run(model: "sonnet", system: Claude.notesPrompt(), input: "METİN:\n\(window)", effort: "low") { [weak self] result in
            guard let self else { return }
            s.busy = false
            switch result {
            case .failure(let e):
                NSLog("Sagitta: notlar işlenemedi: \(e)")
                if s === self.current { self.status.show(L("Claude'a ulaşılamadı, notlar bekliyor"), for: 4) }
                then(false)
            case .success(let r):
                Claude.logUsage(kind: "notlar", r)
                let obj = Notes.json(r.text)
                let edits = Notes.parse(obj)
                let added = Rules.add(Rules.parse(obj))
                let changes = Ritual.sparingTemmet(Notes.changes(edits: edits, sent: sent, in: s.storage.string), in: s.storage.string)
                guard !changes.isEmpty else { then(true); return }
                // Silinen notların tersi üretilmez; düzenlemelerin tersi doğru bağlamla kurulur.
                self.applyChanges(changes, to: s, undoable: { !$0.from.contains(Notes.open) }) { applied, inverse in
                    // fn+Z yalnızca düzenlemeleri geri alsın, silinen notları geri getirmesin.
                    s.lastBatch = inverse.filter { !$0.to.contains(Notes.open) }
                    s.lastBatchKind = .not
                    let edited = applied.filter { !$0.from.contains(Notes.open) }
                    // Claude'un yazdığı yeni hâl zaten düzgün; düzeltme turu onu yeniden göndermesin.
                    s.baseline = Diff.apply(edited, to: s.baseline)
                    self.flushSave(s)
                    Store.shared.commit()
                    if s === self.current {
                        if let k = added.first { self.status.show(L("kural eklendi: %@", k.title), for: 4) }
                        else if edits.isEmpty { self.status.show(L("notu anlayamadım"), for: 3) }
                    }
                    then(true)
                }
            }
        }
    }

    static func clean(_ t: String) -> String {
        var s = t.trimmingCharacters(in: .whitespacesAndNewlines)
        if s.hasPrefix("```") {
            s = s.components(separatedBy: "\n").dropFirst().joined(separator: "\n")
            if s.hasSuffix("```") { s = String(s.dropLast(3)) }
            s = s.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        if s.hasPrefix("METİN:") { s = String(s.dropFirst(6)).trimmingCharacters(in: .whitespacesAndNewlines) }
        return s
    }

    /// Model metni yeniden yazmaya kalkarsa uygulama. Türkçe karakter ve büyük/küçük harf
    /// düzeltmeleri sayılmaz: iki metin de Türkçe harfsiz, küçük harfli hâline indirilip karşılaştırılır.
    static func plausible(_ a: String, _ b: String) -> Bool {
        let la = Double(a.count), lb = Double(b.count)
        guard la > 0, lb > 0 else { return false }
        if lb / la < 0.75 || lb / la > 1.33 { return false }
        let fa = fold(a), fb = fold(b)
        let changed = Diff.hunks(fa, fb).reduce(0) { $0 + $1.o.count }
        return Double(changed) <= max(16, Double((fa as NSString).length) * 0.4)
    }

    static func fold(_ s: String) -> String {
        s.replacingOccurrences(of: "ı", with: "i").replacingOccurrences(of: "İ", with: "i")
            .replacingOccurrences(of: "ə", with: "e").replacingOccurrences(of: "Ə", with: "e")
            .folding(options: [.diacriticInsensitive, .caseInsensitive], locale: Locale(identifier: "en_US"))
    }

    /// Değişiklikleri uygular. Görünen yazıda: önce eski kelime söner, sonra yenisi
    /// adaçayı renginde belirip yavaşça mürekkebe döner.
    func applyChanges(_ changes: [Change], to s: DocSession, undoable: ((Change) -> Bool)? = nil,
                              completion: @escaping (_ applied: [Change], _ inverse: [Change]) -> Void) {
        let visible = s === current && (window?.isVisible ?? false)
        guard visible, let lm = textView.layoutManager else {
            let before = s.storage.string
            let plan = Diff.plan(changes, on: before, protecting: nil)
            for (r, c) in plan { s.storage.replaceCharacters(in: r, with: c.to) }
            completion(plan.map(\.1), undoable.map { Diff.inverse(of: plan, original: before, keeping: $0) }
                       ?? Diff.inverse(of: plan, original: before))
            return
        }
        let first = Diff.plan(changes, on: textView.string, protecting: textView.selectedRange())
        guard !first.isEmpty else { completion([], []); return }

        let ink = Theme.resolve(Theme.ink, in: textView)
        let paper = Theme.resolve(Theme.paper, in: textView)
        let fresh = Theme.resolve(Theme.fresh, in: textView)
        func paint(_ ranges: [NSRange], _ color: NSColor) {
            let len = (textView.string as NSString).length
            for r in ranges where r.upperBound <= len && r.length > 0 {
                lm.addTemporaryAttribute(.foregroundColor, value: color, forCharacterRange: r)
            }
        }

        // 1) Eskiler söner.
        Tween.run(0.45, step: { t in
            paint(first.map(\.0), ink.blended(withFraction: t, of: paper) ?? paper)
        }, done: { [self] in
            // 2) Değiştir (bu arada metin kaydıysa yeniden konumlandır).
            let full = NSRange(location: 0, length: (textView.string as NSString).length)
            lm.removeTemporaryAttribute(.foregroundColor, forCharacterRange: full)
            let beforeText = textView.string
            let plan = Diff.plan(changes, on: beforeText, protecting: textView.selectedRange())
            var sel = textView.selectedRange()
            internalEdit = true
            textView.undoManager?.beginUndoGrouping()
            var done: [(NSRange, Change)] = []
            for (r, c) in plan where textView.shouldChangeText(in: r, replacementString: c.to) {
                s.storage.replaceCharacters(in: r, with: c.to)
                textView.didChangeText()
                let d = (c.to as NSString).length - r.length
                if sel.location >= r.upperBound { sel.location += d }
                done.append((r, c))
            }
            textView.undoManager?.endUndoGrouping()
            textView.undoManager?.setActionName(L("Claude düzeltmesi"))
            textView.setSelectedRange(sel)
            internalEdit = false

            // Yeni aralıklar (baştan sona, kaymayı hesaba katarak).
            var delta = 0
            var fresh_: [NSRange] = []
            for (r, c) in done.reversed() {
                let l = (c.to as NSString).length
                fresh_.append(NSRange(location: r.location + delta, length: l))
                delta += l - r.length
            }
            paint(fresh_, paper)
            derin.duzeltildi(fresh_)
            // 3) Yeniler adaçayı renginde belirir, 4) sonra yavaşça mürekkebe döner.
            Tween.run(0.7, step: { t in
                paint(fresh_, paper.blended(withFraction: t, of: fresh) ?? fresh)
            }, done: {
                Tween.after(0.6) {
                    Tween.run(1.6, step: { t in
                        paint(fresh_, fresh.blended(withFraction: t, of: ink) ?? ink)
                    }, done: {
                        let len = (self.textView.string as NSString).length
                        for r in fresh_ where r.upperBound <= len {
                            lm.removeTemporaryAttribute(.foregroundColor, forCharacterRange: r)
                        }
                    })
                }
            })
            // Kısmen reddedilen olursa tersini yalnızca gerçekten uygulananlardan kur.
            let inverse = done.count != plan.count ? []
                : undoable.map { Diff.inverse(of: plan, original: beforeText, keeping: $0) }
                ?? Diff.inverse(of: plan, original: beforeText)
            completion(done.map(\.1), inverse)
        })
    }

    /// fn+Z: Claude'un son düzeltme grubunu geri alır (normal ⌘Z'ye dokunmaz).
    @objc func undoClaude(_ sender: Any? = nil) {
        TanitimTuru.bildir(.fnZ)   // tanıtım turu
        guard let s = current else { return }
        guard !s.lastBatch.isEmpty else { status.show(L("geri alınacak düzeltme yok")); return }
        let batch = s.lastBatch
        let kind = s.lastBatchKind
        s.lastBatch = []
        applyChanges(batch, to: s) { applied, _ in
            // Dokunma sözlüğü: geri alınan "özgün → Claude'un hâli" çiftleri bir daha uygulanmaz.
            if kind == .duzeltme && Feature.dokunma.isOn {
                Touch.add(applied.map { TouchPair(from: $0.to, to: $0.from) })
            }
            // Geri alınanı Claude bir daha düzeltmesin: "son bakılan hâl"e de işle.
            s.baseline = Diff.apply(applied, to: s.baseline)
            self.flushSave(s)
            Store.shared.commit()
            self.status.show(applied.isEmpty ? L("metin değişmiş, geri alınamadı") : L("Claude'un son düzeltmesi geri alındı"))
        }
    }

    // MARK: - İlham (fn+I)

    @objc func inspire(_ sender: Any? = nil) {
        TanitimTuru.bildir(.fnI)   // tanıtım turu
        guard let s = current else { return }
        if card.isThinking { return }
        if readerActive { askEditor(s); return }   // Okur Gözü: editörün sorusu
        flushSave(s)
        Store.shared.commit("ilham istendi")

        let ns = textView.string as NSString
        let protect = Self.protectedEnd(ns)
        let cursor = max(protect, min(textView.selectedRange().location, ns.length))
        let bStart = max(protect, cursor - 3000)
        let before = ns.substring(with: NSRange(location: bStart, length: cursor - bStart))
        let aLen = min(500, ns.length - cursor)
        let after = ns.substring(with: NSRange(location: cursor, length: aLen))
        let body = (before + after).trimmingCharacters(in: .whitespacesAndNewlines)
        let input = body.isEmpty
            ? Claude.emptyPageInput()
            : "YAZI (imlecin olduğu yer ‸ ile işaretli):\n\(before)‸\(after)"

        if let old = cachedInspiration(s, kind: "ilham", context: before + "‸" + after) {
            card.show(old); status.show(L("metin pek değişmedi, son ilham")); return
        }
        card.showThinking()
        Claude.run(model: "opus", system: Claude.inspirationPrompt(), input: input) { [weak self] result in
            guard let self else { return }
            switch result {
            case .success(let r):
                Claude.logUsage(kind: "ilham", r)
                let text = r.text.trimmingCharacters(in: .whitespacesAndNewlines)
                Store.shared.log(["yazi": s.url.lastPathComponent, "ilham": text], file: "ilhamlar.jsonl")
                self.rememberInspiration(s, kind: "ilham", context: before + "‸" + after, text: text)
                self.card.show(text)
            case .failure(let e):
                NSLog("Sagitta: ilham başarısız: \(e)")
                self.card.show(L("Şu an periye ulaşamadım. Bir nefes al, birazdan yeniden dene."))
            }
        }
    }

    func dismissCard() -> Bool {
        if dismissReadingCard() { return true }
        guard card.isShown else { return false }
        card.hide()
        return true
    }

    // MARK: - Tema ve yazı tipi

    @objc func chooseTheme(_ sender: NSMenuItem) {
        guard let name = sender.representedObject as? String else { return }
        Theme.themeName = name
        applyAppearance()
    }

    @objc func chooseFont(_ sender: NSMenuItem) {
        guard let title = sender.representedObject as? String else { return }
        Theme.fontTitle = title
        applyAppearance()
    }

    @objc func biggerText(_ sender: Any?) { Theme.fontSize += 1; applyAppearance() }
    @objc func smallerText(_ sender: Any?) { Theme.fontSize -= 1; applyAppearance() }
    @objc func resetTextSize(_ sender: Any?) { Theme.fontSize = Theme.defaultSize; applyAppearance() }

    /// Yeni tema/yazı tipini her yere uygular; eskisinden yenisine yumuşak bir geçişle.
    func applyAppearance() {
        if let cv = window?.contentView {
            cv.wantsLayer = true
            let t = CATransition()
            t.type = .fade
            t.duration = 0.7
            t.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
            cv.layer?.add(t, forKey: "tema")
        }
        window?.appearance = Theme.windowAppearance
        window?.backgroundColor = Theme.paper
        for s in sessions.values { restyle(s.storage, range: NSRange(location: 0, length: s.storage.length)) }
        textView.typingAttributes = Theme.bodyAttributes
        textView.backgroundColor = Theme.paper
        textView.insertionPointColor = Theme.lavender
        textView.selectedTextAttributes = [.backgroundColor: Theme.selection]
        scroll.backgroundColor = Theme.paper
        func refresh(_ v: NSView) { v.needsDisplay = true; v.subviews.forEach(refresh) }
        if let cv = window?.contentView { refresh(cv) }
        sidebar.reload(selecting: current?.url)
        card.refreshStyle()
    }

    func validateMenuItem(_ item: NSMenuItem) -> Bool {
        if item.action == #selector(chooseTheme(_:)) {
            item.state = (item.representedObject as? String) == Theme.themeName ? .on : .off
        } else if item.action == #selector(toggleTypewriter(_:)) {
            item.state = typewriter ? .on : .off
        } else if item.action == #selector(chooseFont(_:)) {
            item.state = (item.representedObject as? String) == Theme.fontTitle ? .on : .off
        }
        return true
    }

    // MARK: - Tam ekran + Rahatsız Etme (fn+T)

    @objc func toggleFocusMode(_ sender: Any? = nil) {
        window?.toggleFullScreen(nil)
    }

    func windowWillEnterFullScreen(_ n: Notification) {
        if !sidebarItem.isCollapsed { toggleSidebarAnimated(nil) }
        Focus.set(true) { [weak self] ok in
            if !ok {
                self?.status.show(L("Rahatsız Etme için Kestirmeler'de “%@” kestirmesini oluştur", Focus.onName), for: 6)
            }
        }
    }

    func windowDidExitFullScreen(_ n: Notification) {
        Focus.set(false)
    }

    var isFullScreen: Bool { window?.styleMask.contains(.fullScreen) ?? false }

    // MARK: - Çıkış

    /// Uygulama kapanırken: her şeyi kaydet, son kontrolü yap, commit et.
    func finishAll(_ completion: @escaping () -> Void) {
        // Önce (açıksa) "yarın nereden devam edeceksin?" satırı; sonra her zamanki kapanış.
        if askTomorrow(then: { [weak self] in self?.finishAll(completion) ?? completion() }) { return }
        checkTimer?.invalidate()
        let group = DispatchGroup()
        for s in sessions.values {
            flushSave(s)
            if s.storage.string != s.baseline {
                group.enter()
                check(s, includeTail: true) { group.leave() }
            }
        }
        var finished = false
        let finish = {
            guard !finished else { return }
            finished = true
            for s in self.sessions.values { self.flushSave(s) }
            Store.shared.commit()
            Store.shared.flush()
            if self.isFullScreen { Focus.offSync() }
            completion()
        }
        group.notify(queue: .main, execute: finish)
        DispatchQueue.main.asyncAfter(deadline: .now() + 25, execute: finish)
    }
}
