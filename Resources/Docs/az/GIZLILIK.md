# Məxfilik

Qısaca: yazıların sənin kompüterində qalır. Sagitta heç nə toplamır, heç bir serverə özü qoşulmur. Düzəliş və ilham üçün yalnız lazım olan hissə sənin öz Claude Code-un vasitəsilə Anthropic-ə gedir.

## Yazıların harada saxlanır

- Hər yazı yazılar qovluğunda (susmaya görə ev qovluğundakı **Yazilar**) adi `.txt` faylıdır.
- Qovluq həm də yerli **git** repozitoriyasıdır: qeydlər səssizcə bu repozitoriyaya yazılır. Tarixçə yalnız bu Mac-də saxlanır; Sagitta onu heç yerə göndərmir (uzaq repozitoriya əlavə etmək sənin əlindədir).
- Sagitta-nın öz kiçik faylları qovluqdakı gizli `.yazi` qovluğundadır və git-ə yazılmır: istifadə jurnalı (`kullanim.jsonl`: yalnız model adı və token sayları), ilhamlar (`ilhamlar.jsonl`), qaydaların (`kurallar.json`), toxunma lüğəti (`dokunma.json`), “son baxılmış variantlar” (`baselines/`), kəsiklər dəftəri (`kesikler/`), sabah sətirləri və bitmiş yazılar.

## Anthropic-ə nə gedir, nə vaxt

Sagitta bu Mac-də sənin quraşdırdığın Claude Code-u (`claude -p`) görünmədən işə salır. Sorğu sənin hesabınla, Claude Code vasitəsilə Anthropic-ə gedir. Sagitta-nın arada serveri yoxdur. Claude Code alətlər, plaginlər və seans qeydi bağlı halda işlədilir.

- **Düzəliş** (beş dəqiqədən bir, kifayət qədər yeni mətn yığılanda, fn S-də, yazı dəyişəndə və çıxışda): yalnız son yoxlamadan bəri **yeni yazılan və ya dəyişən hissə** (bir dəfəyə ən çox 12.000 simvol) və mənanı anlamaq üçün ondan dərhal əvvəlki ən çox 400 simvolluq kontekst. Yazdığın ümumi qaydalar da göstərişə əlavə olunur.
- **Qeydlər** (⟦ … ⟧, İrəli rejimdə ⌫ ilə): qeydlər və onlardan əvvəlki ən çox 6.000 simvol. ⟦x⟧ ⟦xx⟧ ⟦p⟧ ⟦?⟧ heç göndərilmir; yerində işlənir.
- **İlham** (yalnız fn I-yə basanda): kursordan əvvəl ən çox 3.000, sonra ən çox 500 simvol.
- **Redaktorun sualı** (yalnız Oxucu Gözü-ndə fn I-yə basanda): yazının tamamı, ən çox 16.000 simvol, qeydlər çıxarılmış halda.
- **Bağlantı testi** (quraşdırmada istəsən): üç sözlük bir cümlə.

Heç vaxt göndərilməyənlər: bismillah sətri, Təmmət sətri, “bura qayıt” işarələri, başqa yazıların, fayl adları, qaydalar siyahısından başqa parametrlərin, git tarixçən.

Göndərilən mətn Anthropic-in öz [istifadə şərtlərinə](https://www.anthropic.com/legal) və məxfilik siyasətinə tabedir. Sagitta-nın və onun tərtibatçısının Anthropic ilə əlaqəsi yoxdur. Claude Code-u heç quraşdırmasan və ya qoşmasan, heç bir mətn kənara çıxmır.

## Sagitta nələri toplamır

- Telemetriya, istifadə analitikası, çökmə hesabatı, reklam identifikatoru yoxdur.
- Hesab, qeydiyyat, e-poçt yoxdur.
- Sagitta öz-özünə şəbəkəyə qoşulmur; yeganə xarici bağlantı yuxarıdakı Claude Code çağırışlarıdır.

(macOS-un öz çökmə hesabatları Sistem Parametrləri-ndəki seçiminə görə Apple-a gedə bilər; bu Sagitta-nın nəzarətində deyil.)

## Yerli işləyən digər xüsusiyyətlər

- **Səsli oxu**: macOS-un daxili səsləri ilə, bu Mac-də.
- **Vaxt işığı**: günəş saatları cihazda hesablanır; məkan xidmətlərindən istifadə olunmur (susmaya görə məkan İstanbuldur).
- **Fokus**: sənin yaratdığın iki qısayolu işə salır.
- **Mürəkkəb izi**: yerli git jurnalından sayılır.

## Silmək

Bir yazını silmək üçün onun faylını yazılar qovluğundan silmək kifayətdir; köhnə variantları git tarixçəsində qalır. Hər şeyi silmək üçün Yazilar qovluğunu (içindəki gizli `.git` və `.yazi` ilə birlikdə) silə bilərsən.

## Əlaqə

Özden Onur Dalgıç · [E-posta]
