import AppKit

/// İlk açılış: kurulum sihirbazı (lisans, Claude, klasör, odak, görünüm) ve tanıtım turu.
enum Onboarding {
    /// Uygulama açılırken çağrılır; ilk kez açılıyorsa sihirbazı gösterir.
    static func runIfNeeded(_ editor: EditorController) {}
    static func showSetup() {}
    static func showTutorial() {}
    static func showLicense() {}
}
