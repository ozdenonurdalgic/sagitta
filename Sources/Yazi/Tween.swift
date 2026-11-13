import AppKit
import QuartzCore

/// Basit, yumuşak (smoothstep) ara değer animasyonu. Keskin geçiş yok.
enum Tween {
    static func run(_ duration: Double, step: @escaping (CGFloat) -> Void, done: (() -> Void)? = nil) {
        let start = CACurrentMediaTime()
        let timer = Timer(timeInterval: 1.0 / 60.0, repeats: true) { t in
            let p = min(1, (CACurrentMediaTime() - start) / duration)
            let e = CGFloat(p * p * (3 - 2 * p))
            step(e)
            if p >= 1 { t.invalidate(); done?() }
        }
        RunLoop.main.add(timer, forMode: .common)
    }

    static func after(_ s: Double, _ f: @escaping () -> Void) {
        DispatchQueue.main.asyncAfter(deadline: .now() + s, execute: f)
    }

    /// Görünümün saydamlığını yumuşakça değiştirir.
    static func fade(_ view: NSView, to alpha: CGFloat, duration: Double = 0.6, done: (() -> Void)? = nil) {
        NSAnimationContext.runAnimationGroup({ ctx in
            ctx.duration = duration
            ctx.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
            view.animator().alphaValue = alpha
        }, completionHandler: done)
    }
}

/// Alt köşedeki soluk durum yazısı ("düzeltiliyor" gibi).
final class StatusLabel: NSTextField {
    private var token = 0

    convenience init() {
        self.init(labelWithString: "")
        font = Theme.uiFont
        textColor = Theme.faint
        alphaValue = 0
        translatesAutoresizingMaskIntoConstraints = false
    }

    func show(_ text: String, for seconds: Double? = 2.5) {
        token += 1
        let my = token
        stringValue = text
        Tween.fade(self, to: 1, duration: 0.5)
        if let s = seconds {
            Tween.after(s) { [weak self] in
                guard let self, self.token == my else { return }
                Tween.fade(self, to: 0, duration: 0.9)
            }
        }
    }

    func hide() {
        token += 1
        Tween.fade(self, to: 0, duration: 0.9)
    }
}

/// İlham kartı: alttan, yumuşakça belirir.
final class InspirationCard: NSView {
    private let label = NSTextField(wrappingLabelWithString: "")
    private(set) var isShown = false
    private(set) var isThinking = false

    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
        layer?.cornerRadius = 18
        alphaValue = 0
        isHidden = true
        translatesAutoresizingMaskIntoConstraints = false
        label.font = Theme.cardFont
        label.textColor = Theme.ink
        label.wantsLayer = true
        label.translatesAutoresizingMaskIntoConstraints = false
        label.maximumNumberOfLines = 0
        addSubview(label)
        NSLayoutConstraint.activate([
            label.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 26),
            label.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -26),
            label.topAnchor.constraint(equalTo: topAnchor, constant: 20),
            label.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -20),
        ])
    }
    required init?(coder: NSCoder) { fatalError() }

    override func updateLayer() {
        layer?.backgroundColor = Theme.card.cgColor
    }

    override func mouseDown(with event: NSEvent) { hide() }

    func showThinking(_ text: String = L("ilham geliyor…")) {
        isThinking = true
        setText(text)
        breathe(true)
        appear()
    }

    func show(_ text: String) {
        isThinking = false
        breathe(false)
        // Önce yazıyı söndür, sonra yenisini yavaşça getir.
        Tween.fade(label, to: 0, duration: 0.35) { [weak self] in
            guard let self else { return }
            self.setText(text)
            Tween.fade(self.label, to: 1, duration: 0.9)
        }
        appear()
    }

    func dim() {
        guard isShown, !isThinking, alphaValue > 0.5 else { return }
        Tween.fade(self, to: 0.35, duration: 1.2)
    }

    func hide() {
        guard isShown else { return }
        isShown = false
        isThinking = false
        breathe(false)
        Tween.fade(self, to: 0, duration: 0.7) { [weak self] in
            guard let self, !self.isShown else { return }
            self.isHidden = true
        }
    }

    private func appear() {
        isShown = true
        isHidden = false
        Tween.fade(self, to: 1, duration: 0.8)
    }

    private func setText(_ t: String) {
        let p = NSMutableParagraphStyle()
        p.lineHeightMultiple = 1.35
        label.attributedStringValue = NSAttributedString(string: t, attributes: [
            .font: Theme.cardFont, .foregroundColor: Theme.ink, .paragraphStyle: p])
    }

    func refreshStyle() {
        needsDisplay = true
        if !label.stringValue.isEmpty && !isThinking { setText(label.stringValue) }
    }

    private func breathe(_ on: Bool) {
        guard let l = label.layer else { return }
        if on {
            let a = CABasicAnimation(keyPath: "opacity")
            a.fromValue = 1; a.toValue = 0.3
            a.duration = 1.3
            a.autoreverses = true
            a.repeatCount = .infinity
            a.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
            l.add(a, forKey: "breathe")
        } else {
            l.removeAnimation(forKey: "breathe")
        }
    }
}
