import AppKit

// Okuma ve gözden geçirme: İskelet (fn+O), Okur Gözü (fn+R), Sesli okuma (fn+B),
// Yankı haritası, Kesikler defteri.
extension EditorController {
    @objc func toggleOutline(_ sender: Any? = nil) {
        guard Feature.iskelet.isOn else { return }
    }

    @objc func toggleReader(_ sender: Any? = nil) {
        guard Feature.okurGozu.isOn else { return }
    }

    @objc func toggleSpeech(_ sender: Any? = nil) {
        guard Feature.sesliOkuma.isOn else { return }
    }
}
