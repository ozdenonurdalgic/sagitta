import AppKit

// Ritüel ve atmosfer: Yarın için tek satır, Eşik, Temmet, daktilo zili, Yaprak,
// Vakit ışığı, Mürekkep izi.
extension EditorController {
    @objc func finishPiece(_ sender: Any? = nil) {
        guard Feature.temmet.isOn else { return }
    }
}
