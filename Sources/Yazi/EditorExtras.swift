import AppKit

/// Düzeltme hattının ek özellikleri (hızlı notlar, ⟦?⟧ işareti, akıllı tur).
extension EditorController {
    /// Hızlı notları (⟦x⟧ ⟦xx⟧ ⟦p⟧) Claude'a gitmeden uygular. İş başladıysa true döner; bitince `then`.
    func applyQuickNotes(_ s: DocSession, then: @escaping () -> Void) -> Bool {
        let text = s.storage.string
        guard Notes.has(text) else { return false }
        let changes = QuickNotes.changes(in: text, protect: Self.protectedEnd(text as NSString))
        guard !changes.isEmpty else { return false }
        s.busy = true
        applyChanges(changes, to: s, undoable: { !$0.from.contains(Notes.open) }) { [weak self] _, inverse in
            s.busy = false
            // fn+Z silinen kelimeyi geri getirsin, notu getirmesin.
            let undo = inverse.filter { !$0.to.contains(Notes.open) }
            if !undo.isEmpty { s.lastBatch = undo; s.lastBatchKind = .not }
            self?.flushSave(s)
            then()
        }
        return true
    }

    /// ⟦?⟧ işaretlerini küçük lavanta olarak gösterir.
    func styleMarkers(_ ts: NSTextStorage, in range: NSRange) {
        guard Feature.hizliNot.isOn else { return }
        let ns = ts.string as NSString
        for m in QuickNotes.markers(ns) where NSIntersectionRange(m, range).length > 0 {
            ts.setAttributes(Theme.markerAttributes, range: m)
        }
    }

    /// Akıllı tur açıksa: bu yazı için periyodik tur zamanı geldi mi?
    func roundDue(_ s: DocSession) -> Bool {
        let text = s.storage.string
        if text == s.baseline { s.pendingSince = nil; return true }
        if QuickNotes.blocking(text, quick: Feature.hizliNot.isOn) { return true }   // notlar beklemez
        let since = s.pendingSince ?? Date()
        s.pendingSince = since
        let ns = text as NSString
        return Diff.roundDue(old: s.baseline as NSString, new: ns, protect: Self.protectedEnd(ns),
                             waited: Date().timeIntervalSince(since))
    }
}

extension Theme {
    /// "Buraya dön" işareti ⟦?⟧: notlardan da küçük, lavanta.
    static var markerAttributes: [NSAttributedString.Key: Any] {
        var a = bodyAttributes
        let base = bodyFont
        a[.font] = NSFont(descriptor: base.fontDescriptor, size: max(9, base.pointSize * 0.7)) ?? base
        a[.foregroundColor] = lavender
        return a
    }
}
