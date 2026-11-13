import AppKit
import UniformTypeIdentifiers

/// Dosya → Dışa Aktar… ve Yazdır…: açık yazıyı düz metin, Markdown ya da PDF olarak verir.
/// Yazının kendisi her zaman ~/Yazilar'da düz .txt olarak kalır; bunlar yalnızca kopyadır.
enum Export {
    enum Format: Int, CaseIterable {
        case txt, md, pdf
        var title: String {
            switch self {
            case .txt: return L("Düz metin (.txt)")
            case .md: return "Markdown (.md)"
            case .pdf: return "PDF"
            }
        }
        var type: UTType {
            switch self {
            case .txt: return .plainText
            case .md: return UTType(filenameExtension: "md") ?? .plainText
            case .pdf: return .pdf
            }
        }
        var ext: String { ["txt", "md", "pdf"][rawValue] }
    }

    static var lastFormat: Format {
        get { Format(rawValue: UserDefaults.standard.integer(forKey: "disaAktarBicim")) ?? .pdf }
        set { UserDefaults.standard.set(newValue.rawValue, forKey: "disaAktarBicim") }
    }
    static var stripNotes: Bool {
        get { UserDefaults.standard.object(forKey: "disaAktarNotsuz") as? Bool ?? true }
        set { UserDefaults.standard.set(newValue, forKey: "disaAktarNotsuz") }
    }

    /// ⟦…⟧ notlarını ve ⟦?⟧ işaretlerini, ardından kalan çift boşlukları temizler.
    static func clean(_ s: String) -> String {
        var t = s.replacingOccurrences(of: "\\s?⟦[^⟧]*⟧", with: "", options: .regularExpression)
        t = t.replacingOccurrences(of: "[ \\t]{2,}", with: " ", options: .regularExpression)
        return t
    }

    /// Markdown: her satır ayrı paragraf olsun diye aralarına boş satır; bismillah ve temmet ortalı kalır.
    static func markdown(_ s: String) -> String {
        let lines = s.components(separatedBy: "\n").map { $0.trimmingCharacters(in: .whitespaces) }
        return lines.filter { !$0.isEmpty }.joined(separator: "\n\n") + "\n"
    }

    /// Baskı ve PDF için sabit renkli (beyaz kâğıt, koyu mürekkep) metin.
    static func printable(_ storage: NSTextStorage, strip: Bool) -> NSAttributedString {
        let out = NSMutableAttributedString(attributedString: storage)
        if strip, let re = try? NSRegularExpression(pattern: "\\s?⟦[^⟧]*⟧") {
            let ms = re.matches(in: out.string, range: NSRange(location: 0, length: out.length))
            for m in ms.reversed() { out.deleteCharacters(in: m.range) }
        }
        let full = NSRange(location: 0, length: out.length)
        let ink = Theme.hex(0x3A3C3B), soft = Theme.hex(0x8A8C88), accent = Theme.hex(0x7E6FA0)
        out.enumerateAttribute(.foregroundColor, in: full) { v, r, _ in
            // Bismillah lavanta, temmet soluk kalsın; gerisi koyu mürekkep.
            let ns = out.string as NSString
            let para = ns.paragraphRange(for: r)
            let text = ns.substring(with: para)
            let c: NSColor
            if text.hasPrefix("بِسْمِ") { c = accent }
            else if text.hasPrefix(TemmetSatiri.prefix) { c = soft }
            else { c = ink }
            out.addAttribute(.foregroundColor, value: c, range: r)
        }
        out.removeAttribute(.backgroundColor, range: full)
        // Ekran boyu kâğıtta iri durur: gövde ~12 punto olacak şekilde hepsi orantılı küçülür.
        let scale = min(1, 12.5 / Theme.fontSize)
        out.enumerateAttribute(.font, in: full) { v, r, _ in
            guard let f = v as? NSFont else { return }
            out.addAttribute(.font, value: NSFont(descriptor: f.fontDescriptor, size: f.pointSize * scale) ?? f, range: r)
        }
        out.enumerateAttribute(.paragraphStyle, in: full) { v, r, _ in
            guard let p = (v as? NSParagraphStyle)?.mutableCopy() as? NSMutableParagraphStyle else { return }
            p.paragraphSpacing *= scale
            p.paragraphSpacingBefore *= scale
            out.addAttribute(.paragraphStyle, value: p, range: r)
        }
        return out
    }

    /// Sayfalara bölünecek, ekranda görünmeyen metin görünümü.
    static func printView(_ text: NSAttributedString, info: NSPrintInfo) -> NSTextView {
        let w = info.paperSize.width - info.leftMargin - info.rightMargin
        let tv = NSTextView(frame: NSRect(x: 0, y: 0, width: w, height: 100))
        tv.isEditable = false
        tv.drawsBackground = false
        tv.textContainerInset = .zero
        tv.textContainer?.lineFragmentPadding = 0
        tv.isVerticallyResizable = true
        tv.textStorage?.setAttributedString(text)
        tv.layoutManager?.ensureLayout(for: tv.textContainer!)
        let h = tv.layoutManager?.usedRect(for: tv.textContainer!).height ?? 100
        tv.setFrameSize(NSSize(width: w, height: max(100, ceil(h))))
        return tv
    }

    static func printInfo() -> NSPrintInfo {
        let info = (NSPrintInfo.shared.copy() as? NSPrintInfo) ?? NSPrintInfo()
        info.topMargin = 72; info.bottomMargin = 72
        info.leftMargin = 78; info.rightMargin = 78
        info.horizontalPagination = .fit
        info.verticalPagination = .automatic
        info.isHorizontallyCentered = false
        info.isVerticallyCentered = false
        return info
    }
}

/// Kayıt panelinin altındaki biçim seçicisi.
private final class ExportAccessory: NSObject {
    let view: NSView
    let popup = NSPopUpButton()
    let strip = NSButton(checkboxWithTitle: L("Notları ve ⟦?⟧ işaretlerini çıkar"), target: nil, action: nil)
    weak var panel: NSSavePanel?

    init(panel: NSSavePanel) {
        self.panel = panel
        let label = NSTextField(labelWithString: L("Biçim:"))
        for f in Export.Format.allCases { popup.addItem(withTitle: f.title) }
        popup.selectItem(at: Export.lastFormat.rawValue)
        strip.state = Export.stripNotes ? .on : .off
        let row = NSStackView(views: [label, popup])
        row.spacing = 8
        let stack = NSStackView(views: [row, strip])
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.spacing = 10
        stack.edgeInsets = NSEdgeInsets(top: 14, left: 20, bottom: 14, right: 20)
        view = stack
        super.init()
        popup.target = self
        popup.action = #selector(changed)
        changed()
    }

    var format: Export.Format { Export.Format(rawValue: popup.indexOfSelectedItem) ?? .pdf }

    @objc func changed() {
        guard let panel else { return }
        panel.allowedContentTypes = [format.type]
        let base = (panel.nameFieldStringValue as NSString).deletingPathExtension
        panel.nameFieldStringValue = (base.isEmpty ? "Sagitta" : base) + "." + format.ext
    }
}

extension EditorController {
    @objc func exportPiece(_ sender: Any?) {
        guard let s = current, let w = window else { return }
        flushSave(s)
        let panel = NSSavePanel()
        panel.title = L("Dışa Aktar")
        panel.prompt = L("Dışa Aktar")
        panel.message = L("Yazının bir kopyası kaydedilir; asıl yazı yerinde kalır.")
        panel.canCreateDirectories = true
        panel.isExtensionHidden = false
        let name = SidebarController.title(of: s.url)
            .replacingOccurrences(of: "/", with: "-").replacingOccurrences(of: ":", with: "-")
        panel.nameFieldStringValue = name
        let acc = ExportAccessory(panel: panel)
        panel.accessoryView = acc.view
        panel.beginSheetModal(for: w) { [weak self] r in
            guard r == .OK, let url = panel.url, let self else { return }
            let fmt = acc.format
            let strip = acc.strip.state == .on
            Export.lastFormat = fmt
            Export.stripNotes = strip
            self.write(s, as: fmt, strip: strip, to: url)
        }
    }

    private func write(_ s: DocSession, as fmt: Export.Format, strip: Bool, to url: URL) {
        var text = s.storage.string
        if strip { text = Export.clean(text) }
        do {
            switch fmt {
            case .txt: try text.write(to: url, atomically: true, encoding: .utf8)
            case .md: try Export.markdown(text).write(to: url, atomically: true, encoding: .utf8)
            case .pdf:
                let info = Export.printInfo()
                info.jobDisposition = .save
                info.dictionary()[NSPrintInfo.AttributeKey.jobSavingURL] = url
                let view = Export.printView(Export.printable(s.storage, strip: strip), info: info)
                let op = NSPrintOperation(view: view, printInfo: info)
                op.showsPrintPanel = false
                op.showsProgressPanel = false
                op.jobTitle = SidebarController.title(of: s.url)
                guard op.run() else { throw CocoaError(.fileWriteUnknown) }
            }
            status.show(L("dışa aktarıldı: %@", url.lastPathComponent), for: 3)
        } catch {
            let a = NSAlert()
            a.messageText = L("Dışa aktarılamadı")
            a.informativeText = error.localizedDescription
            a.addButton(withTitle: L("Tamam"))
            if let w = window { a.beginSheetModal(for: w) } else { a.runModal() }
        }
    }

    @objc func printPiece(_ sender: Any?) {
        guard let s = current else { return }
        flushSave(s)
        let info = Export.printInfo()
        let view = Export.printView(Export.printable(s.storage, strip: Export.stripNotes), info: info)
        let op = NSPrintOperation(view: view, printInfo: info)
        op.jobTitle = SidebarController.title(of: s.url)
        op.printPanel.options.insert([.showsPaperSize, .showsOrientation, .showsScaling])
        if let w = window {
            op.runModal(for: w, delegate: nil, didRun: nil, contextInfo: nil)
        } else {
            op.run()
        }
    }
}
