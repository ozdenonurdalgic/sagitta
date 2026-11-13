import AppKit

/// Sagitta Hakkında: standart panel yerine sakin, temaya uyan küçük bir pencere.
final class AboutWindow: NSObject, NSWindowDelegate {
    static let shared = AboutWindow()

    private var window: NSWindow?
    private var creditsWindow: NSWindow?

    static var version: String {
        let i = Bundle.main.infoDictionary ?? [:]
        let v = i["CFBundleShortVersionString"] as? String ?? "1.0"
        let b = i["CFBundleVersion"] as? String
        return b.map { L("Sürüm %@ (%@)", v, $0) } ?? L("Sürüm %@", v)
    }

    static var copyright: String {
        Bundle.main.infoDictionary?["NSHumanReadableCopyright"] as? String ?? "© 2026 Özden Onur Dalgıç"
    }

    func show() {
        if window == nil { build() }
        guard let w = window else { return }
        w.appearance = Theme.windowAppearance
        w.backgroundColor = Theme.paper
        if !w.isVisible {
            w.alphaValue = 0
            w.center()
            w.makeKeyAndOrderFront(nil)
            NSAnimationContext.runAnimationGroup { ctx in
                ctx.duration = 0.45
                ctx.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
                w.animator().alphaValue = 1
            }
        } else {
            w.makeKeyAndOrderFront(nil)
        }
    }

    private func build() {
        let w = YumusakPencere(contentRect: NSRect(x: 0, y: 0, width: 340, height: 400),
                             styleMask: [.titled, .closable, .fullSizeContentView],
                             backing: .buffered, defer: false)
        w.titlebarAppearsTransparent = true
        w.titleVisibility = .hidden
        w.title = L("Sagitta Hakkında")
        w.isMovableByWindowBackground = true
        w.isReleasedWhenClosed = false
        w.standardWindowButton(.miniaturizeButton)?.isHidden = true
        w.standardWindowButton(.zoomButton)?.isHidden = true

        let icon = NSImageView(image: NSApp.applicationIconImage ?? NSImage())
        icon.imageScaling = .scaleProportionallyUpOrDown
        icon.translatesAutoresizingMaskIntoConstraints = false
        icon.widthAnchor.constraint(equalToConstant: 112).isActive = true
        icon.heightAnchor.constraint(equalToConstant: 112).isActive = true

        let name = NSTextField(labelWithString: "Sagitta")
        name.font = NSFont(name: "IowanOldStyle-Italic", size: 34) ?? .systemFont(ofSize: 30, weight: .light)
        name.textColor = Theme.ink

        let version = NSTextField(labelWithString: Self.version)
        version.font = Theme.uiFont
        version.textColor = Theme.faint
        version.isSelectable = true

        let tagline = NSTextField(wrappingLabelWithString: L("Yalnızca ileri.\nSen yazarsın; arkanı sessizce toparlayan biri var."))
        tagline.alignment = .center
        tagline.font = NSFont(name: "IowanOldStyle-Roman", size: 14) ?? .systemFont(ofSize: 13)
        tagline.textColor = Theme.ink

        let credits = NSButton(title: L("Teşekkürler ve Açık Kaynak"), target: self, action: #selector(showCredits))
        credits.bezelStyle = .rounded
        credits.controlSize = .regular

        // Emeği geçenler: hak sahibine hakkı teslim edilir.
        let makers = NSTextField(labelWithString: L("Claude ve Özden Onur Dalgıç tarafından yapıldı"))
        makers.alignment = .center
        makers.font = NSFont(name: "IowanOldStyle-Italic", size: 13) ?? .systemFont(ofSize: 12)
        makers.textColor = Theme.ink
        let copy = NSTextField(labelWithString: Self.copyright)
        copy.font = NSFont.systemFont(ofSize: 11)
        copy.textColor = Theme.faint

        let stack = NSStackView(views: [icon, name, version, tagline, credits, makers, copy])
        stack.orientation = .vertical
        stack.alignment = .centerX
        stack.spacing = 8
        stack.setCustomSpacing(14, after: icon)
        stack.setCustomSpacing(2, after: name)
        stack.setCustomSpacing(18, after: version)
        stack.setCustomSpacing(22, after: tagline)
        stack.setCustomSpacing(22, after: credits)
        stack.translatesAutoresizingMaskIntoConstraints = false

        let content = PaperView(color: Theme.paper)
        content.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.centerXAnchor.constraint(equalTo: content.centerXAnchor),
            stack.topAnchor.constraint(equalTo: content.topAnchor, constant: 44),
            stack.bottomAnchor.constraint(lessThanOrEqualTo: content.bottomAnchor, constant: -24),
            tagline.widthAnchor.constraint(lessThanOrEqualToConstant: 280),
        ])
        w.contentView = content
        w.delegate = self
        window = w
    }

    // MARK: - Teşekkürler / açık kaynak bileşenler

    /// Paketteki Docs/UCUNCU_TARAF.md; yoksa bilinen bileşenlerin lisanslarından kısa bir liste.
    static func creditsText() -> String {
        let res = Bundle.main.resourceURL
        if let u = res?.appendingPathComponent("Docs/UCUNCU_TARAF.md"),
           let s = try? String(contentsOf: u, encoding: .utf8), !s.isEmpty { return s }
        var parts = [L("Sagitta, aşağıdaki açık kaynak çalışmalara teşekkür eder.")]
        if let u = res?.appendingPathComponent("Sounds/LICENSE-mechvibes.txt"),
           let s = try? String(contentsOf: u, encoding: .utf8) {
            parts.append(L("Tuş sesleri: Mechvibes ses paketleri (MIT lisansı)\n\n") + s)
        }
        if parts.count == 1 { parts.append(L("Bu sürümle birlikte gelen bileşen listesi bulunamadı.")) }
        return parts.joined(separator: "\n\n")
    }

    @objc private func showCredits() {
        if let cw = creditsWindow, cw.isVisible { cw.makeKeyAndOrderFront(nil); return }
        let cw = YumusakPencere(contentRect: NSRect(x: 0, y: 0, width: 520, height: 480),
                              styleMask: [.titled, .closable, .resizable],
                              backing: .buffered, defer: false)
        cw.title = L("Teşekkürler ve Açık Kaynak")
        cw.isReleasedWhenClosed = false
        cw.appearance = Theme.windowAppearance
        cw.backgroundColor = Theme.paper
        cw.minSize = NSSize(width: 380, height: 300)

        let scroll = NSTextView.scrollableTextView()
        scroll.drawsBackground = false
        scroll.autohidesScrollers = true
        let tv = scroll.documentView as! NSTextView
        tv.isEditable = false
        tv.drawsBackground = false
        tv.textContainerInset = NSSize(width: 26, height: 22)
        let p = NSMutableParagraphStyle()
        p.lineHeightMultiple = 1.3
        p.paragraphSpacing = 6
        let body: [NSAttributedString.Key: Any] = [
            .font: NSFont(name: "IowanOldStyle-Roman", size: 13) ?? .systemFont(ofSize: 13),
            .foregroundColor: Theme.ink, .paragraphStyle: p,
        ]
        tv.textStorage?.setAttributedString(Self.styledMarkdown(Self.creditsText(), body: body))
        cw.contentView = scroll
        if let w = window { cw.setFrameTopLeftPoint(NSPoint(x: w.frame.maxX + 16, y: w.frame.maxY)) } else { cw.center() }
        cw.alphaValue = 0
        cw.makeKeyAndOrderFront(nil)
        NSAnimationContext.runAnimationGroup { ctx in
            ctx.duration = 0.4
            cw.animator().alphaValue = 1
        }
        creditsWindow = cw
    }

    /// Basit Markdown: # başlıklar kalın ve biraz büyük, gerisi düz metin. (Yalnızca bu pencere için.)
    static func styledMarkdown(_ md: String, body: [NSAttributedString.Key: Any]) -> NSAttributedString {
        let out = NSMutableAttributedString()
        let baseFont = body[.font] as? NSFont ?? .systemFont(ofSize: 13)
        for line in md.components(separatedBy: "\n") {
            var attrs = body
            var text = line
            if let m = line.range(of: "^#{1,6}\\s+", options: .regularExpression) {
                let level = line[m].filter { $0 == "#" }.count
                text = String(line[m.upperBound...])
                let size = baseFont.pointSize + CGFloat(max(0, 4 - level)) * 2
                attrs[.font] = NSFontManager.shared.convert(NSFont(descriptor: baseFont.fontDescriptor, size: size) ?? baseFont,
                                                            toHaveTrait: .boldFontMask)
            } else if line.hasPrefix("- ") || line.hasPrefix("* ") {
                text = "•  " + line.dropFirst(2)
            }
            text = text.replacingOccurrences(of: "**", with: "").replacingOccurrences(of: "`", with: "")
            out.append(NSAttributedString(string: text + "\n", attributes: attrs))
        }
        return out
    }
}

/// Kapanırken birden kaybolmak yerine yavaşça sönen pencere; Esc ile de kapanır.
class YumusakPencere: NSWindow {
    private var closing = false

    override func close() {
        guard !closing, isVisible, alphaValue > 0 else { super.close(); return }
        closing = true
        NSAnimationContext.runAnimationGroup({ ctx in
            ctx.duration = 0.3
            ctx.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
            animator().alphaValue = 0
        }, completionHandler: {
            super.close()
            self.alphaValue = 1
            self.closing = false
        })
    }

    override func cancelOperation(_ sender: Any?) { performClose(sender) }
}
