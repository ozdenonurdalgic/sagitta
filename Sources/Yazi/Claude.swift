import Foundation

/// Claude Code'u görünmez bir süreç olarak çağırır (`claude -p`). API anahtarı gerekmez;
/// abonelik oturumunu kullanır. Varsayılan dev sistem promptu yerine kendi kısa promptumuz
/// gider, araçlar/MCP/ayarlar kapalı, oturum kaydı yok — token az gider.
enum Claude {
    struct Reply {
        let text: String
        let usage: [String: Any]
        let cost: Double
        let model: String
    }

    enum Failure: Error { case notFound, failed(String) }

    static let correctionPromptTR = """
    Sen sessiz bir Türkçe düzeltmensin. Yazar hızlı yazıyor; aklı yazısında, harflerde değil. Yazım hataları sıradandır: ç, ğ, ı, İ, ö, ş, ü harfleri sık sık c, g, i, I, o, s, u olarak yazılmış olabilir.
    Görevin METİN bölümünü düzeltmek:
    - Eksik ya da yanlış Türkçe harfleri bağlamdan çıkararak düzelt. Belirsiz kelimeleri (sik → sık/şık, aci → acı/açı, olcu → ölçü) anlama göre çöz.
    - Açık yazım hatalarını, harf atlamalarını ve yer değiştirmelerini, bitişik/ayrı yazım hatalarını (de/da, ki, mi) ve cümle başı büyük harflerini düzelt.
    - Yazarın kelime seçimine, üslubuna, noktalama tercihine ve cümle yapısına dokunma. Yeniden yazma, kelime ekleme ya da çıkarma.
    - Yabancı kelimeler, özel isimler ve Arapça metin olduğu gibi kalsın.
    - BAĞLAM bölümü yalnızca anlamak içindir; onu döndürme.
    Yalnızca düzeltilmiş METİN'i döndür. Açıklama, tırnak, etiket ekleme. Düzeltilecek bir şey yoksa METİN'i aynen döndür.
    """

    static let notesPromptTR = """
    Yazar daktilo modunda yazıyor: geri dönüp silemiyor. Önceki metinde yapmak istediği değişiklikleri ⟦ ve ⟧ arasına not olarak yazıyor. Notlarda da yazım hataları ve eksik Türkçe harfler olabilir.
    Her not, kendisinden ÖNCE gelen metinle ilgilidir (çoğu zaman hemen öncesiyle). Not bir talimat olabilir ("mavi yerine lacivert", "son cümleyi sil", "başa 'Belki' ekle") ya da yalnızca doğru hâli olabilir: o zaman metinde neyin yerine geçtiğini bul.
    Yalnızca JSON döndür, başka hiçbir şey yazma:
    {"degisiklikler":[{"bul":"metinde birebir geçen parça","yerine":"yeni hâli"}],"kurallar":[]}
    - Not bundan sonrası için bir kural tanımlıyorsa ("kural: /bs yazınca bismillahirrahmanirrahim yaz", "bundan sonra ki'leri ayrı yaz") onu "kurallar"a ekle, "degisiklikler"e değil:
      kısaltma ya da birebir değiştirme ise {"bul":"/bs","yerine":"Bismillahirrahmanirrahim"} (yerine'yi Türkçe karakterleriyle doğru yaz), genel bir yazım kuralıysa {"kural":"kısa, açık Türkçe cümle"}.
    - "bul" metinde harfi harfine geçmeli ve tek anlamlı olmalı; gerekirse çevresinden birkaç kelime kat. Notların içinden bir şey "bul"a koyma.
    - Silmek için "yerine" boş olsun; boşlukları da hesaba kat ki çift boşluk kalmasın.
    - "yerine"de Türkçe karakterleri doğru kullan; yazarın üslubunu koru, notun istemediği hiçbir şeyi değiştirme.
    - Anlaşılmayan bir not için hiçbir şey döndürme. Notu silme; uygulama onu kendisi siler.
    """

    static let inspirationPromptTR = """
    Sen bir yazarın ilham perisisin. Yazar deneme ya da kısa hikâye yazıyor. Metinde henüz düzeltilmemiş yazım hataları olabilir; buna takılma.
    Asla onun yerine yazma, cümlesini tamamlama, ona hazır metin önerme.
    Yazdığını oku ve kısa bir ilham ver: metnin nereye gittiğine dair tek cümlelik bir gözlem, ardından onu düşündürecek iki soru ya da beklenmedik bir açı. Bazen bir imge, bir karşıtlık ya da bir hatıra önerebilirsin.
    Sıcak, sade, şiirsel ama kısa ol: en fazla 70 kelime. Türkçe karakterleri doğru kullan. Başlık, madde işareti, emoji kullanma.
    """

    /// Okur Gözü'nde fn+I: editörün sorusu. Yalnızca yazarın kendi cümlelerini anar, metin önermez.
    static let editorPromptTR = """
    Sen deneyimli, sakin bir yayın editörüsün. Yazar deneme ya da kısa hikâyesini okur gözüyle gözden geçiriyor. Metinde henüz düzeltilmemiş yazım hataları olabilir; buna takılma.
    Asla yeni cümle, kelime ya da düzeltme önerme; yeniden yazma. Yalnızca yazarın kendi cümlelerini, metinde geçtiği gibi «» içinde an.
    Tam olarak üç kısa satır yaz, sırasıyla:
    - Yazının gerçekte başladığı cümle: «…» ve gerekirse tek cümleyle neden.
    - İlginin düştüğü yer: «…» ve tek cümleyle neden; düşmüyorsa bunu söyle.
    - Son satır aynen şu soru: Bu yazının tek cümlelik iddiası ne?
    Sade ve kısa ol: en fazla 70 kelime. Satırlarda başlık, numara, madde işareti, emoji kullanma.
    """

    // MARK: - Yazı diline göre promptlar
    // Girdi etiketleri (BAĞLAM, METİN, YAZI) her dilde aynı kalır; uygulama onlarla ayrıştırır.
    // AZ ve EN metinleri henüz yoksa Türkçesi kullanılır.

    static func correctionPrompt(_ d: Dil = Dil.yazi) -> String {
        switch d { case .tr: return correctionPromptTR; case .az: return correctionPromptAZ; case .en: return correctionPromptEN }
    }
    static func notesPrompt(_ d: Dil = Dil.yazi) -> String {
        switch d { case .tr: return notesPromptTR; case .az: return notesPromptAZ; case .en: return notesPromptEN }
    }
    static func inspirationPrompt(_ d: Dil = Dil.yazi) -> String {
        switch d { case .tr: return inspirationPromptTR; case .az: return inspirationPromptAZ; case .en: return inspirationPromptEN }
    }
    static func editorPrompt(_ d: Dil = Dil.yazi) -> String {
        switch d { case .tr: return editorPromptTR; case .az: return editorPromptAZ; case .en: return editorPromptEN }
    }
    /// fn I boş sayfada: yazara gönderilen kıvılcım isteği.
    static func emptyPageInput(_ d: Dil = Dil.yazi) -> String {
        switch d {
        case .tr: return "Yazar henüz yazmaya başlamadı, sayfa boş. Ona başlaması için küçük bir kıvılcım ver."
        case .az: return emptyPageInputAZ
        case .en: return emptyPageInputEN
        }
    }

    // ÇEVİRİ AJANI DOLDURACAK (şimdilik Türkçe):
    static let correctionPromptAZ = correctionPromptTR
    static let correctionPromptEN = correctionPromptTR
    static let notesPromptAZ = notesPromptTR
    static let notesPromptEN = notesPromptTR
    static let inspirationPromptAZ = inspirationPromptTR
    static let inspirationPromptEN = inspirationPromptTR
    static let editorPromptAZ = editorPromptTR
    static let editorPromptEN = editorPromptTR
    static let emptyPageInputAZ = "Yazar henüz yazmaya başlamadı, sayfa boş. Ona başlaması için küçük bir kıvılcım ver."
    static let emptyPageInputEN = "Yazar henüz yazmaya başlamadı, sayfa boş. Ona başlaması için küçük bir kıvılcım ver."

    /// claude ikili dosyasını bul (Finder'dan açılan uygulamada PATH yoktur).
    static let executable: String? = {
        let home = FileManager.default.homeDirectoryForCurrentUser.path
        let candidates = ["\(home)/.local/bin/claude", "/opt/homebrew/bin/claude",
                          "/usr/local/bin/claude", "\(home)/.claude/local/claude"]
        return candidates.first { FileManager.default.isExecutableFile(atPath: $0) }
    }()

    static func run(model: String, system: String, input: String, effort: String? = nil,
                    timeout: TimeInterval = 120,
                    completion: @escaping (Result<Reply, Error>) -> Void) {
        DispatchQueue.global(qos: .userInitiated).async {
            let r = runSync(model: model, system: system, input: input, effort: effort, timeout: timeout)
            DispatchQueue.main.async { completion(r) }
        }
    }

    private static func runSync(model: String, system: String, input: String,
                                effort: String?, timeout: TimeInterval) -> Result<Reply, Error> {
        guard let exe = executable else { return .failure(Failure.notFound) }
        let p = Process()
        p.executableURL = URL(fileURLWithPath: exe)
        var args = ["-p", "--model", model,
                    "--system-prompt", system,
                    "--tools", "",
                    "--strict-mcp-config",
                    "--setting-sources", "",
                    "--no-session-persistence",
                    "--output-format", "json"]
        if let effort { args += ["--effort", effort] }
        p.arguments = args
        p.currentDirectoryURL = Store.shared.meta

        var env = ProcessInfo.processInfo.environment
        for k in env.keys where k.hasPrefix("CLAUDECODE") || k.hasPrefix("CLAUDE_CODE_") { env[k] = nil }
        let home = FileManager.default.homeDirectoryForCurrentUser.path
        env["PATH"] = "\(home)/.local/bin:/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:" + (env["PATH"] ?? "")
        p.environment = env

        let inPipe = Pipe(), outPipe = Pipe()
        p.standardInput = inPipe
        p.standardOutput = outPipe
        p.standardError = FileHandle.nullDevice

        do { try p.run() } catch { return .failure(error) }

        let killer = DispatchWorkItem { if p.isRunning { p.terminate() } }
        DispatchQueue.global().asyncAfter(deadline: .now() + timeout, execute: killer)

        // claude erken çıkarsa kırık boruya yazmak uygulamayı düşürmesin (SIGPIPE main'de yok sayılır).
        try? inPipe.fileHandleForWriting.write(contentsOf: Data(input.utf8))
        try? inPipe.fileHandleForWriting.close()
        let data = outPipe.fileHandleForReading.readDataToEndOfFile()
        p.waitUntilExit()
        killer.cancel()

        guard let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            return .failure(Failure.failed(String(data: data, encoding: .utf8) ?? "çıktı yok"))
        }
        if (obj["is_error"] as? Bool) == true {
            return .failure(Failure.failed(obj["result"] as? String ?? "hata"))
        }
        let text = (obj["result"] as? String) ?? ""
        let usage = obj["usage"] as? [String: Any] ?? [:]
        let cost = obj["total_cost_usd"] as? Double ?? 0
        let realModel = (obj["modelUsage"] as? [String: Any])?.keys.first ?? model
        return .success(Reply(text: text, usage: usage, cost: cost, model: realModel))
    }

    static func logUsage(kind: String, _ r: Reply) {
        Store.shared.log([
            "tur": kind,
            "model": r.model,
            "girdi": r.usage["input_tokens"] ?? 0,
            "cache_yazma": r.usage["cache_creation_input_tokens"] ?? 0,
            "cache_okuma": r.usage["cache_read_input_tokens"] ?? 0,
            "cikti": r.usage["output_tokens"] ?? 0,
            "usd_karsiligi": r.cost,
        ])
    }
}
