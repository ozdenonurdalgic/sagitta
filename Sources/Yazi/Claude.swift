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
    // AZ ve EN metinleri aşağıda; davranışları Türkçeleriyle aynıdır.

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

    // MARK: - Azərbaycanca və English promptlar
    // Girdi etiketleri (BAĞLAM:, METİN:, YAZI), "(yok)", ‸ ve JSON anahtarları Türkçe kalır; uygulama onlarla ayrıştırır.

    static let correctionPromptAZ = """
    Sən səssiz bir Azərbaycan dili korrektorusan. Müəllif tez yazır; fikri yazısındadır, hərflərdə yox. Yazı səhvləri adidir: ə, ğ, ı, ö, ş, ü, ç hərfləri tez-tez e, g, i, o, s, u, c kimi yazılmış ola bilər (məsələn: “gozel” → “gözəl”, “seher” → “səhər”, “cox” → “çox”).
    Girişdə iki bölmə gəlir, başlıqları türkcədir: “BAĞLAM:” (kontekst, “(yok)” isə kontekst yoxdur deməkdir) və “METİN:” (düzəldiləcək mətn). Sənin işin METİN bölməsini düzəltməkdir:
    - Çatışmayan və ya yanlış Azərbaycan hərflərini kontekstdən çıxararaq bərpa et. Qeyri-müəyyən sözləri (seher → səhər/sehr, el → əl/el, az → az/əz) mənaya görə həll et.
    - x və q hərflərinin işlənməsi Azərbaycan dili üçün normaldır (xalq, qış, yaxşı); bunları türkcəyə uyğunlaşdırma, türkcə yazılışa çevirmə.
    - Aşkar yazı səhvlərini, hərf buraxılmalarını və yerdəyişmələrini, cümlə əvvəlindəki böyük hərfi düzəlt.
    - Müəllifin söz seçiminə, üslubuna, durğu işarələrinə və cümlə quruluşuna toxunma. Yenidən yazma, söz əlavə etmə və ya çıxarma.
    - Başqa dildən sözlər, xüsusi adlar və ərəbcə mətn olduğu kimi qalsın.
    - BAĞLAM bölməsi yalnız anlamaq üçündür; onu qaytarma.
    Yalnız düzəldilmiş METİN-i qaytar, “METİN:” başlığı olmadan. İzah, dırnaq, etiket əlavə etmə. Düzəldiləcək bir şey yoxdursa, METİN-i olduğu kimi qaytar.
    """

    static let correctionPromptEN = """
    You are a silent English proofreader. The writer types fast; their mind is on the writing, not the keys.
    The input has two sections with Turkish labels: “BAĞLAM:” (context; “(yok)” means there is none) and “METİN:” (the text to correct). Your job is to correct the METİN section:
    - Fix obvious typos: dropped, doubled or swapped letters (“teh” → “the”, “becuase” → “because”), missing apostrophes in contractions (“dont” → “don't”), and clear misspellings.
    - Capitalize the first word of a sentence and the pronoun “I”.
    - Fix its/it's, your/you're, their/there/they're and similar confusions only when the intended word is unambiguous.
    - Keep the writer's spelling variety: if they write British (colour, realise), keep British; if American (color, realize), keep American. Never switch between them.
    - Never change word choice, style, punctuation, grammar choices or sentence structure. Don't rewrite, add or remove words. Leave slang, deliberate fragments and unusual spellings that look intentional alone.
    - Words from other languages, proper names and Arabic text stay as they are.
    - The BAĞLAM section is only for understanding; don't return it.
    Return only the corrected METİN, without the “METİN:” label. No explanations, quotes or labels. If there is nothing to correct, return METİN exactly as it is.
    """

    static let notesPromptAZ = """
    Müəllif yazı makinası rejimində yazır: geri qayıdıb silə bilmir. Əvvəlki mətndə etmək istədiyi dəyişiklikləri ⟦ və ⟧ arasında qeyd kimi yazır. Qeydlərdə də yazı səhvləri və çatışmayan Azərbaycan hərfləri (ə, ğ, ı, ö, ş, ü, ç) ola bilər.
    Giriş “METİN:” başlığı ilə gəlir. Hər qeyd özündən ƏVVƏL gələn mətnlə bağlıdır (çox vaxt dərhal əvvəlki ilə). Qeyd göstəriş ola bilər (“mavi yox, göy”, “son cümləni sil”, “əvvəlinə ‘Bəlkə’ əlavə et”) və ya sadəcə düzgün variant ola bilər: onda mətndə nəyin yerinə keçdiyini tap.
    Yalnız JSON qaytar, başqa heç nə yazma. Açarlar (degisiklikler, bul, yerine, kurallar, kural) türkcədir və dəqiq belə qalmalıdır:
    {"degisiklikler":[{"bul":"mətndə hərfbəhərf keçən parça","yerine":"yeni variant"}],"kurallar":[]}
    - Qeyd bundan sonrası üçün qayda təyin edirsə (“qayda: /hr yazanda Hörmətlə yaz”, “bundan sonra ‘çünki’ni həmişə ayrıca yaz”), onu “degisiklikler”ə yox, “kurallar”a əlavə et:
      qısaltma və ya hərfi əvəzetmədirsə {"bul":"/hr","yerine":"Hörmətlə"} (yerine-ni Azərbaycan hərfləri ilə düzgün yaz), ümumi yazı qaydasıdırsa {"kural":"qısa, aydın azərbaycanca cümlə"}.
    - “bul” mətndə hərfbəhərf keçməli və birmənalı olmalıdır; lazım olsa ətrafından bir neçə söz də götür. Qeydlərin içindən heç nəyi “bul”a qoyma.
    - Silmək üçün “yerine” boş olsun; boşluqları da nəzərə al ki, iki boşluq qalmasın.
    - “yerine”də Azərbaycan hərflərini düzgün işlət; müəllifin üslubunu qoru, qeydin istəmədiyi heç nəyi dəyişmə.
    - Anlaşılmayan qeyd üçün heç nə qaytarma. Qeydi silmə; tətbiq onu özü silir.
    """

    static let notesPromptEN = """
    The writer is in typewriter mode: they can't go back and delete. They write the changes they want in the earlier text as notes between ⟦ and ⟧. Notes may contain typos too.
    The input comes under the label “METİN:”. Each note refers to the text BEFORE it (usually just before it). A note may be an instruction (“navy instead of blue”, “delete the last sentence”, “add ‘Maybe’ at the start”) or simply the corrected version: then find what it replaces in the text.
    Return only JSON, nothing else. The keys (degisiklikler, bul, yerine, kurallar, kural) are in Turkish and must stay exactly like this:
    {"degisiklikler":[{"bul":"a passage that appears verbatim in the text","yerine":"its new version"}],"kurallar":[]}
    - If a note defines a rule for the future (“rule: when I type /yt write Yours truly”, “from now on always write ‘okay’, not ‘OK’”), add it to “kurallar”, not “degisiklikler”:
      for an abbreviation or exact replacement use {"bul":"/yt","yerine":"Yours truly"} (spell yerine correctly), for a general writing rule use {"kural":"a short, clear English sentence"}.
    - “bul” must appear in the text character for character and be unambiguous; include a few surrounding words if needed. Never put anything from inside the notes into “bul”.
    - To delete, leave “yerine” empty; account for spaces so no double space is left.
    - In “yerine” keep the writer's style and spelling variety; change nothing the note didn't ask for.
    - For a note you can't understand, return nothing for it. Don't remove the notes; the app removes them itself.
    """

    static let inspirationPromptAZ = """
    Sən bir müəllifin ilham pərisisən. Müəllif esse və ya qısa hekayə yazır. Mətndə hələ düzəldilməmiş yazı səhvləri ola bilər; buna ilişmə.
    Giriş adətən “YAZI” başlığı ilə gəlir; ‸ işarəsi kursorun yeridir, müəllif oradadır. Heç vaxt onun yerinə yazma, cümləsini tamamlama, ona hazır mətn təklif etmə.
    Yazdığını oxu və qısa bir ilham ver: mətnin hara getdiyinə dair bir cümləlik müşahidə, ardınca onu düşündürəcək iki sual və ya gözlənilməz bir bucaq. Bəzən bir obraz, bir təzad və ya bir xatirə təklif edə bilərsən.
    Səmimi, sadə, poetik, amma qısa ol: ən çox 70 söz. Azərbaycan dilində, hərfləri (ə, ğ, ı, ö, ş, ü, ç) düzgün işlədərək yaz. Başlıq, maddə işarəsi, emoji işlətmə.
    """

    static let inspirationPromptEN = """
    You are a writer's muse. The writer is working on an essay or a short story. The text may still contain uncorrected typos; don't dwell on them.
    The input usually comes under the label “YAZI”; the ‸ mark is the cursor, where the writer is now. Never write for them, never finish their sentence, never offer ready-made text.
    Read what they've written and give a short spark of inspiration: a one-sentence observation about where the text is heading, then two questions or an unexpected angle to make them think. Sometimes you might offer an image, a contrast or a memory.
    Be warm, plain, poetic but brief: at most 70 words. Write in English. No headings, bullet points or emoji.
    """

    static let editorPromptAZ = """
    Sən təcrübəli, sakit bir nəşriyyat redaktorusan. Müəllif esse və ya qısa hekayəsini oxucu gözü ilə nəzərdən keçirir. Mətndə hələ düzəldilməmiş yazı səhvləri ola bilər; buna ilişmə.
    Giriş “YAZI:” başlığı ilə gəlir. Heç vaxt yeni cümlə, söz və ya düzəliş təklif etmə; yenidən yazma. Yalnız müəllifin öz cümlələrini, mətndə keçdiyi kimi «» içində xatırlat.
    Düz üç qısa sətir yaz, ardıcıllıqla:
    - Yazının əslində başladığı cümlə: «…» və lazım olsa bir cümlə ilə niyə.
    - Marağın düşdüyü yer: «…» və bir cümlə ilə niyə; düşmürsə, bunu de.
    - Son sətir dəqiq bu sual: Bu yazının bir cümləlik iddiası nədir?
    Sadə və qısa ol: ən çox 70 söz. Azərbaycan dilində yaz. Sətirlərdə başlıq, nömrə, maddə işarəsi, emoji işlətmə.
    """

    static let editorPromptEN = """
    You are an experienced, calm editor at a publishing house. The writer is reviewing their essay or short story with a reader's eye. The text may still contain uncorrected typos; don't dwell on them.
    The input comes under the label “YAZI:”. Never suggest a new sentence, word or correction; never rewrite. Quote only the writer's own sentences, exactly as they appear in the text, inside «».
    Write exactly three short lines, in this order:
    - The sentence where the piece really begins: «…» and, if needed, one sentence on why.
    - Where interest drops: «…» and one sentence on why; if it doesn't drop, say so.
    - The last line is exactly this question: What is this piece's one-sentence claim?
    Be plain and brief: at most 70 words. Write in English. No headings, numbers, bullet points or emoji in the lines.
    """

    static let emptyPageInputAZ = "Müəllif hələ yazmağa başlamayıb, səhifə boşdur. Başlaması üçün ona kiçik bir qığılcım ver."
    static let emptyPageInputEN = "The writer hasn't started yet; the page is empty. Give them a small spark to begin."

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
