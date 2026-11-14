# Məxfilik

Qısaca: yazıların sənin kompüterində qalır. Sagitta heç nə toplamır, heç bir serverə özü qoşulmur. Düzəliş və ilham üçün yalnız lazım olan hissə sənin öz Claude Code-un vasitəsilə Anthropic-ə gedir.

## Yazıların harada saxlanır

- Hər yazı yazılar qovluğunda (susmaya görə istifadəçi qovluğundakı **Yazilar**) adi `.txt` faylıdır.
- Qovluq həm də yerli **git** repozitoriyasıdır: qeydlər səssizcə bu repozitoriyaya yazılır. Tarixçə yalnız bu kompüterdə saxlanır; Sagitta onu heç yerə göndərmir (uzaq repozitoriya əlavə etmək sənin əlindədir).
- Sagitta-nın öz kiçik faylları qovluqdakı gizli `.yazi` qovluğundadır və git-ə yazılmır: qaydaların (`kurallar.json`), toxunma lüğəti (`dokunma.json`), “son baxılmış variantlar” (`baselines/`) və ilham keşi.
- Parametrlərin `%APPDATA%\com.kemal.sagitta\ayarlar.json` faylındadır.

## Anthropic-ə nə gedir, nə vaxt

Sagitta bu kompüterdə sənin quraşdırdığın Claude Code-u (`claude -p`) pəncərə açmadan işə salır. Sorğu sənin hesabınla, Claude Code vasitəsilə Anthropic-ə gedir. Sagitta-nın arada serveri yoxdur. Claude Code alətlər, əlavələr və sessiya qeydi bağlı halda işləyir.

- **Düzəliş** (beş dəqiqədən bir, kifayət qədər yeni mətn yığılanda, fn S-də, yazı dəyişəndə və çıxışda): yalnız son yoxlamadan bəri **yeni yazılan və ya dəyişən hissə** (bir dəfəyə ən çox 12.000 simvol) və mənanı anlamaq üçün ondan dərhal əvvəlki ən çox 400 simvolluq kontekst. Yazdığın ümumi qaydalar da göstərişə əlavə olunur.
- **Qeydlər** (⟦ … ⟧, İrəli rejimdə ⌫ ilə): qeydlər və onlardan əvvəlki ən çox 6.000 simvol. ⟦x⟧ ⟦xx⟧ ⟦p⟧ ⟦?⟧ heç göndərilmir; yerində işlənir.
- **İlham** (yalnız fn I-yə basanda): kursordan əvvəl ən çox 3.000, sonra ən çox 500 simvol.
- **Redaktorun sualı** (yalnız Oxucu Gözü-ndə fn I-yə basanda): yazının tamamı, ən çox 16.000 simvol, qeydlər çıxarılmış halda.
- **Musiqi hissi** (yalnız Parametrlər → Səslər → Musiqi bölməsində “Hissi Claude seçsin” açıqdırsa; susmaya görə bağlıdır): musiqi çalarkən ən çox üç dəqiqədən bir, son bir dəqiqədə yazdığın mətn (Claude haiku-ya).
- **Bağlantı testi** (quraşdırmada və ya parametrlərdə istəsən): üç sözlük bir cümlə.

Heç göndərilməyənlər: bismillah sətri, “bura qayıt” işarələri, başqa yazıların, fayl adları, qaydalardan başqa parametrlərin, git tarixçən.

Göndərilən mətn Anthropic-in öz [istifadə şərtlərinə](https://www.anthropic.com/legal) və məxfilik siyasətinə tabedir. Sagitta-nın və onun hazırlayıcısının Anthropic ilə əlaqəsi yoxdur. Claude Code-u heç quraşdırmasan və ya bağlamasan, heç bir mətn çölə çıxmır.

## Sagitta nələri toplamır

- Telemetriya, istifadə analitikası, çökmə hesabatı, reklam identifikatoru yoxdur.
- Hesab, qeydiyyat, e-poçt yoxdur.
- Sagitta öz-özünə şəbəkəyə qoşulmur; yeganə xarici bağlantı yuxarıdakı Claude Code sorğularıdır.

(Windows-un öz diaqnostika məlumatları Parametrlər → Məxfilik və təhlükəsizlik bölməsindəki seçiminə görə Microsoft-a gedə bilər; Sagitta-nın pəncərəsini çəkən WebView2 də Microsoft Edge-in bir hissəsidir. Bunlar Sagitta-nın nəzarətində deyil.)

## Silmək

Bir yazını silmək üçün onun faylını yazılar qovluğundan silmək kifayətdir; köhnə variantları git tarixçəsində qalır. Hər şeyi silmək üçün Yazilar qovluğunu (içindəki gizli `.git` və `.yazi` ilə birlikdə) və `%APPDATA%\com.kemal.sagitta` qovluğunu silə bilərsən.

## Əlaqə

Özden Onur Dalgıç · [E-poçt]
