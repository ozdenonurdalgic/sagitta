# Sagitta Bələdçisi

Sagitta sakit bir yazı masasıdır. Adı latınca “ox” deməkdir: fiziklərin entropiyanın oxuna verdiyi ad. Ox yalnız irəli gedir; Sagitta-da yazı da elədir.

## Fəlsəfə: yalnız irəli

- **Geriyə baxmaq yoxdur.** Yazı da həyat kimi irəli axır. Sagitta İrəli rejimdə açılır: kursor həmişə sondadır, silmək yoxdur.
- **Səhvlər o an yox, sonra düzəlir.** Yanlış bir hərf üçün dayanmırsan, axın pozulmur. Nəyisə dəyişmək istəsən, geri qayıtmırsan: bir qeyd qoyub yoluna davam edirsən.
- **Arxanı yığışdıran biri var.** Sən irəli gedərkən Claude arxanda səssizcə yığışdırır: yazı səhvlərini, çatışmayan hərfləri düzəldir, qeydlərini yerinə salır. Dəyişiklik yumşaqca sönür və görünür, diqqətini yayındırmır.
- **Sənin yerinə yazmır.** Cümləni tamamlamır, mətn təklif etmir. İstəsən bir sual verir, sonra kənara çəkilir.
- **Doğrudan da geri qayıtmalısansa,** fn D sərbəst rejimə keçir; işin bitəndə yenə fn D ilə axına qayıdırsan.

> Bütün qısayollar fn düyməsi ilə işləyir: fn-i basılı saxla, hərfə bas.

## Başlanğıc

**Nə lazımdır:** macOS 14 və ya daha yenisi. Düzəliş və ilham üçün bu Mac-də quraşdırılmış, hesaba daxil olunmuş [Claude Code](https://claude.com/claude-code) və öz Claude abunəliyin. Claude Code olmadan da yaza bilərsən; sadəcə düzəliş və ilham işləməz, küncdə qısa bir vəziyyət yazısı görərsən.

**İlk açılış:** Sagitta quraşdırma köməkçisi ilə açılır: lisenziya müqaviləsi, Claude Code bağlantısı, məxfilik, fokus, görünüş, paketlər və klaviatura. Köməkçiyə istənilən vaxt Kömək → [Quraşdırma köməkçisi](yazi:KURULUM) ilə qayıda bilərsən.

**Claude Code-u quraşdırmaq:** Terminal-ı aç və bunu işə sal:

```
curl -fsSL https://claude.ai/install.sh | bash
```

Sonra Terminal-da `claude` yaz və Claude hesabınla daxil ol. Sagitta Claude Code-u `~/.local/bin`, `/opt/homebrew/bin`, `/usr/local/bin` və ya `~/.claude/local` qovluğunda axtarır. Sagitta açıq ikən quraşdırmısansa, Sagitta-nı bir dəfə bağlayıb yenidən aç.

**Tanışlıq turu:** Kömək → [Tanışlıq turu](yazi:TUR) səni sınaq yazısında addım-addım gəzdirir. Əsl yazılarına toxunmur; sonda istəsən sınaq yazısı silinir.

## Dillər

Sagitta-da iki ayrı dil seçimi var, ikisi də Parametrlər → Ümumi → Dil bölməsindədir:

- **İnterfeys dili:** menyular, parametrlər, kartlar və bu bələdçi. Dəyişəndə Sagitta yenidən başlayır.
- **Yazı dili:** yazdığın dil. Claude bu dildə düzəldir, oxuyur və cavab verir. Dərhal qüvvəyə minir.

İkisi eyni olmaya bilər: interfeysi azərbaycanca saxlayıb türkcə və ya ingiliscə yaza bilərsən, ya da əksinə.

## Yazmaq

- Bütün yazıların bir qovluqdadır: ev qovluğundakı **Yazilar**. Hər yazı adi `.txt` faylıdır; onu başqa tətbiqlə də aça bilərsən.
- **⌘N** yeni yazı açır. Dini paket açıqdırsa, hər yeni yazı bismillah ilə başlayır; Claude o sətrə heç toxunmur.
- Soldakı yan paneldə yazıların sonuncu dəyişdirilən başda olmaqla sıralanır; başlıq yazının ilk sətridir. **⌃⌘S** yan paneli açıb-bağlayır.
- Yazdıqca öz-özünə yadda saxlanır. Qovluq həm də git repozitoriyasıdır: hər düzəliş turu və vacib an səssizcə qeydə alınır, köhnə variantlara həmişə qayıtmaq olar.
- Sagitta nəyisə dəyişəndə köhnə mətn yavaş-yavaş sönür, yenisi görünür; kursor qaldığın yerdə gözləyir.
- Yapışdırılan mətn həmişə adi mətnə çevrilir; yazı həmişə eyni görünür.
- **⌘F** yazının içində axtarır.

## Claude ilə düzəliş

Sagitta git kimi işləyir: hər yazının “son baxılmış variantı” var. Düzəliş vaxtı çatanda Claude-a yalnız o vaxtdan bəri yeni yazılan hissə gedir.

- **Öz-özünə:** beş dəqiqədən bir, kifayət qədər yeni mətn yığılıbsa (Ağıllı tur açıqdırsa: təxminən 400 simvol, abzas sonu və ya 20 dəqiqə gözləmə).
- **fn S:** indi düzəlt və yadda saxla. Başqa yazıya keçəndə və çıxanda da düzəldilir.
- Yarımçıq qalan son cümlə növbəti turu gözləyir; fn S-də və çıxışda o da düzəldilir.
- Düzəliş görünür, amma səssizdir: yanlış söz sönür, düzgünü adaçayı rəngində görünür və yavaş-yavaş mürəkkəb rənginə qayıdır. Bu arada sən o sözü dəyişmisənsə, Sagitta ona toxunmur.
- Claude yazı dilinin qaydalarına görə yalnız yazı səhvlərini, aşkar hərf səhvlərini və cümlə əvvəlindəki böyük hərfləri düzəldir (azərbaycanca yazanda ə, ğ, ı, ö, ş, ü, ç kimi hərflər də daxil; türkcədə çatışmayan türk hərfləri və de/da, ki, mi yazılışı). Söz seçiminə, üslubuna və durğu işarələrinə toxunmur. Yenidən yazmağa cəhd etsə, Sagitta o cavabı tətbiq etmir.
- **fn Z:** Claude-un son düzəliş qrupunu geri qaytarır. Adi **⌘Z**-yə toxunmur. Toxunma lüğəti açıqdırsa, geri qaytardığın düzəlişi Sagitta öyrənir və bir daha etmir.
- Düzəliş üçün ən yüngül parametrlərlə Sonnet modeli işlədilir; token sərfini `kullanim.jsonl` faylında görmək olar.

## İlham

- **fn I:** Claude kursorun ətrafını oxuyur və qısa bir ilham verir: mətnin hara getdiyinə dair bir müşahidə, bir neçə sual, bəzən bir obraz. Cümləni heç vaxt tamamlamır.
- Kart aşağıdan yumşaqca qalxır; yazmağa davam edəndə sönür. **Esc** və ya klik bağlayır.
- Səhifə boşdursa, başlamağın üçün kiçik bir qığılcım gəlir.
- İlham keşi açıqdırsa və son ilhamdan bəri mətn az dəyişibsə, eyni ilham yenidən göstərilir; token xərclənmir.
- İlhamlar `ilhamlar.jsonl` faylında saxlanır.

## İrəli rejim və qeydlər

Sagitta **İrəli rejimdə** açılır: yalnız irəli yazılır; kursor görünmür və həmişə sondadır; klik, ox düymələri, silmə, ⌘Z, yapışdırma və sürüşdürüb-buraxma yoxdur. **fn D** sərbəst rejimə keçir (kursor, silmə və ⌘Z qayıdır); yenə **fn D** ilə İrəli rejimə qayıdırsan.

Geri qayıdıb düzəltmək əvəzinə qeyd qoyursan:

- **⌫** qeyd açır (⟦, lavanda rəngli kursiv). Qeydini yaz, yenə **⌫** ilə bağla (⟧).
- Qeyd özündən əvvəlki mətnlə bağlıdır: “mavi yox, göy”, “son cümləni sil”, “əvvəlinə Bəlkə əlavə et” və ya sadəcə düzgün variant.
- Qeydlər fn S-də (və ya düzəliş turunda) işlənir: Claude istənən dəyişikliyi tapır, tətbiq edir və qeydi silir. fn Z bu dəyişikliyi geri qaytarır.

**Sürətli qeydlər** Claude-a getmir, dərhal yerində işlənir:

- ⟦x⟧ qeyddən əvvəlki son sözü silir.
- ⟦xx⟧ son cümləni silir.
- ⟦p⟧ qeydin yerində yeni abzas açır.
- ⟦?⟧ “bura qayıt” işarəsidir: kiçik, lavanda rəngli, mətndə qalır, Claude-a heç getmir və düzəlişi ləngitmir.

Açıq qeyd varkən avtomatik tur gözləyir; fn S, yazı dəyişmək və ya çıxış qeydi bağlayıb işləyir. Sərbəst rejimə keçəndə açıq qeyd öz-özünə bağlanır.

## Qaydalar və hazır ifadələr

**Qaydalar** qeydlə təyin olunur və qalıcıdır:

- Qısaltma: ⟦qayda: /hr yazanda Hörmətlə yaz⟧. Bundan sonra **/hr** yazanda Sagitta onu yerində, Claude-a getmədən əvəz edir (hərfə və ya rəqəmə bitişik deyilsə).
- Ümumi qayda: ⟦qayda: bundan sonra “çünki” sözünü həmişə ayrıca yaz⟧. Bu cümlə hər düzəliş turunda Claude-a əlavə göstəriş kimi gedir.
- Qaydalar yalnız yeni yazılan mətnə tətbiq olunur. Sagitta → Qaydalar menyusunda siyahılanır; birinə klikləyəndə silinir.

**Dini paketin ifadələri (yalnız türkcə):** Dini paket açıqdırsa (Parametrlər → Xüsusiyyətlər → Paketlər) və yazı dili türkcədirsə, türkcə dini ifadələr həmişə düzgün yazılır, Claude-a getmədən: selamün aleyküm, aleyküm selam, inşallah, maşallah, elhamdülillah, sübhanallah, estağfurullah, bismillah. İlk hərfin böyüklüyü qorunur (Insallah → İnşallah). Azərbaycanca və ya ingiliscə yazanda bu siyahı tətbiq olunmur.

**Hazır qısaltmalar** (türkcə formalarına açılır):

- **/sav** → sallallahu aleyhi ve sellem
- **/ra** → radıyallahu anh
- **/cc** → celle celâlühû
- **/as** → aleyhisselam

İfadələr və qısaltmalar Dini paketlə gəlir və onunla bağlanır.

**Toxunma lüğəti:** fn Z ilə geri qaytardığın düzəlişlər (“gun → gün” kimi) lüğətə yazılır və bir daha tətbiq olunmur. Sagitta → Toxunma lüğəti menyusunda siyahılanır; klikləyəndə silinir.

## Oxucu Gözü və nəzərdən keçirmə

- **fn O · Skelet:** hər abzasın ilk cümləsi və uzunluğunu göstərən nazik zolaq; yazının tərs planı. Bir sətrə klikləyəndə ora yumşaqca sürüşür və o cümlə bir anlıq işıqlanır. fn O və ya Esc bağlayır.
- **fn R · Oxucu Gözü:** mətn yalnız oxunan olur və əks şriftlə (serifli şrift serifsizə, serifsiz seriflisə çevrilir), bir az dar sütunda göstərilir. Bir yerə klikləyib **⌫** ilə qeyd qoya bilərsən; yenə ⌫ bağlayır. Qeydlər fn S-də işlənir. Oxucu Gözü-nə girəndə İrəli rejim gözləməyə alınır, çıxanda axına qayıdırsan.
- **Redaktorun sualı:** Oxucu Gözü-ndə **fn I** ilham əvəzinə sakit bir redaktorun üç sətrini gətirir: yazının əslində başladığı cümlə, marağın düşdüyü yer və “Bu yazının bir cümləlik iddiası nədir?”. Yalnız sənin cümlələrini xatırladır, yeni cümlə təklif etmir.
- **Əks-səda xəritəsi:** Oxucu Gözü-ndə bir-birinə yaxın yerlərdə təkrarlanan söz köklərinin altında solğun lavanda xətt görünür.
- **fn B · Səsli oxu:** yazını macOS-un ən yaxşı səsi ilə oxuyur; oxunan cümlə yüngülcə işıqlanıb sönür. Kursorun olduğu abzasdan başlayır (İrəli rejimdə və ya sondasansa, əvvəldən). **Boşluq** fasilə verir, fn B və ya Esc dayandırır. Daha gözəl səs üçün Sistem Parametrləri → Əlçatanlıq → Danışıq məzmunu bölməsindən təkmil bir səs yükləyə bilərsən.
- **fn 3 · Dərin oxu:** yazının son abzasları yan-yana iki surət kimi gəlir. Gözlərini bir az çəpləşdirib yuxarıdakı iki nöqtəni üçə endirəndə mətn dərinləşir: indiki cümlə (İrəli rejimdə son cümlə, sərbəst rejimdə kursorun cümləsi) ən öndə, onun abzası bir az geridə, köhnə abzaslar getdikcə daha geridə; ⟦qeydlər⟧ mətnin önündə ayrıca bir qatda süzülür. Bu vaxt Claude bir sözü düzəltsə, o söz bir anlıq önə çıxıb yerinə oturur. Əvvəl düz gəlir, gözlər oturanda yavaş-yavaş dərinləşir. ↑ ↓ və təkər sürüşdürür; başqa bir düyməyə basanda yazıya qayıdırsan, basdığın düymə yazılır. Yazarkən mətn həmişə düz qalır; bu ayrıca bir oxu anıdır. Xüsusiyyətlər bölməsində “Dərin oxu öz-özünə” açıqdırsa, yarım dəqiqə toxunmayanda özü açılır (Dərinlik fonunun baxış anının yerinə). Uzun baxmaq gözü yorur, hamı da görə bilməyə bilər.
- **Kəsiklər dəftəri:** sərbəst rejimdə sildiyin və ya dəyişdirdiyin 80 simvoldan uzun parçalar səssizcə saxlanır. Sagitta → Kəsiklər dəftəri-ndə birinə klikləyəndə mübadilə buferinə köçürülür.

## Musiqi
- **fn M · Musiqi:** yazarkən arxada astaca çalan, kompüterində yaradılan musiqi. Susmaya görə bağlıdır; fn M açır, yenə fn M bağlayır. Heç nə yüklənmir, internet lazım deyil.
- **Tidal kodu ilə yazılır:** musiqi canlı kodlaşdırmada işlədilən TidalCycles dilində yazılmış bir neçə sətirdən ibarətdir (`d2 $ every 4 rev $ n "<[0 ~ 2 4] [4 ~ 2 0]>" # s "piyano"`). Sagitta hər 8 və ya 16 taktdan bir, canlı kodlaşdıran biri kimi proqramı yenidən yazır: yeni motiv, başqa akkord ardıcıllığı, başqa çevrilmələr, arabir tonallıq dəyişməsi. Eyni əhval tanınır, amma eyni musiqi iki dəfə çalmır; hər açılışda toxum da yenilənir.
- **Yerli model:** Mac-də Apple Intelligence açıqdırsa, cihazdakı dil modeli arabir yeni melodiyalar təklif edir (pulsuz, internetsiz). Təklif çalmazdan əvvəl yoxlanır, uyğun gəlməsə atılır. Sagitta → Musiqi → “Yerli model melodiya təklif etsin” ilə bağlana bilər.
- **Avtomatik:** yazma sürətin hansı sətirlərin çalacağını müəyyən edir. Yavaş yazanda yalnız pad və seyrək melodiya, sürətləndikcə arpecio, bas və yüngül ritm qoşulur. Son dəqiqədə yazdıqlarının hissi də əhvalı seçir: sakit, kədərli, ümidli, coşqun və ya dərin. Dəyişiklik yalnız takt əvvəlində və eyni hiss iki dəfə ardıcıl duyulanda olur.
- **Çalan kodu göstər:** o an çalan Tidal proqramını canlı göstərir; susan sətirlər işarələnir.
- **Öz kodumu çal:** musiqini özün yaz. Kod faylını aç… ilə `.yazi/muzik.tidal` açılır (ilk dəfə çalan proqramla dolu gəlir); yadda saxlayanda növbəti taktda çalır. `n` akkord kökündən qamma pilləsidir (qamma və akkordlar əhvaldan gəlir), `"k7"` akkorddur; səslər: piyano, epiyano, pad, kalimba, bas, cin, bd, br, hh. Sətrin sonuna `-- enerji 0.5` yazsan, sətir yalnız o yazma sürətində çalır.
- **Sagitta → Musiqi:** əhvalı əl ilə sabitləyə, səs səviyyəsini (Pıçıltı, Alçaq, Orta, Yüksək) seçə, yağış fonunu bağlaya bilərsən. “Hissi Claude seçsin” açıqdırsa, bir neçə dəqiqədən bir son dəqiqənin mətni Claude haiku-ya gedir; bağlı olanda (susmaya görə) hiss yalnız kompüterindəki bir lüğətlə duyulur.

## Rituallar

Hamısı istəyə bağlıdır, heç biri token xərcləmir. Təmmət sətrindəki hicri tarix yalnız Dini paket açıq olanda yazılır; bağlı olanda sətir “Son · …” ilə başlayır. Susmaya görə bağlı gəlirlər; Xüsusiyyətlər bölməsindən bir-bir açılır.

- **Astana:** açılışda mətn görünmür; bismillah (Dini paket açıqdırsa və yazı onunla başlayırsa) yavaş-yavaş görünür, altında son günlərdə qoyduğun “sabah” sətri və ya yarımçıq qalan son cümlə. İlk düymədə, klikdə və ya bir neçə saniyədən sonra çəkilir; basdığın düymə itmir.
- **Sabah sətri:** çıxanda, həmin seansda yazmısansa, “Sabah haradan davam edəcəksən?” deyə soruşur. Enter yadda saxlayır (boş Enter keçir), Esc keçir; heç nəyə toxunmasan, öz-özünə keçir.
- **Təmmət:** Sagitta → Yazını Bitir yazının sonuna solğun, ortada duran bir son sətir qoyur: “Təmmət · 12 noyabr 2026 · 2 Cəmadiyəlaxır 1448 · 1.234 söz”. Claude bu sətrə toxunmur; yan paneldə yazının yanında kiçik bir işarə görünür.
- **Sətir sonu zəngi və karetka:** İrəli rejimdə sətrin sonuna yaxınlaşanda kiçik bir zəng, Enter-də karetka səsi. Düymə səsinin səviyyəsinə uyur; düymə səsi bağlıdırsa susur.
- **Yarpaq:** İrəli rejimdə hər 250 sözdən bir kağız sürüşür, köhnə yazı yüngülcə sönür, küncdə “3-cü yarpaq” görünür.
- **Vaxt işığı:** kağızın rəngi gün boyu çox yüngülcə dəyişir: dan yerində lavanda, səhərdə şaftalı, ikindidə saman, axşamda qızılgül, gecədə bənövşəyi. Tünd mövzuda yoxdur.
- **Mürəkkəb izi:** yan panelin altında son üç həftənin akvarel ləkələri; yazdığın gün tündləşir. Rəqəm və seriya yoxdur; bugünkü ləkə yazarkən yavaş-yavaş nəfəs alır.

## Görünüş və səslər

- **Mövzu:** Görünüş → Mövzu və ya Parametrlər. Solğun pastel mövzular və tünd mövzular; Avtomatik macOS-un açıq/tünd görünüşünə uyur. Keçidlər yumşaq solma ilə olur.
- **Şrift:** Görünüş → Şrift. Hər şrift menyuda öz görkəmi ilə görünür.
- **Fon:** Görünüş → Fon. Mətnin arxasında çox yavaş axan, istəyə bağlı canlı fon (bulud, qar, gecə səması…). **Dərinlik** fonu yan-yana iki pəncərədə süzülən işıqlardır. Yazarkən solğun durur; yarım dəqiqə toxunmayanda mətn yavaşca geri çəkilir, pəncərələr və üstlərindəki iki nöqtə önə çıxır. Onda gözlərini bir az çəpləşdirib yuxarıdakı iki nöqtəni üçə endirəndə ortada dərinlik görünür. İstənilən düyməyə basanda yazı dərhal geri gəlir; mətn həmişə düz qalır.
- **Fasilə: Dərinlik kartı:** Görünüş menyusunda. İçindən Sagitta-nın oxu qalxan avtostereoqram (tək şəkilli stereoqram); paralel və ya çəp baxışa görə seçilir, “Yeni naxış” başqa naxış yaradır. Bir-iki dəqiqəlik göz fasiləsi üçündür; uzun baxmaq gözü yorur, hamı da görə bilməyə bilər.
- **Ölçü:** **⌘+** böyüdür, **⌘−** kiçildir, **⌘0** həqiqi ölçüyə qaytarır.
- **Düymə səsi:** əsl mexaniki klaviatura yazıları; müxtəlif paketlər, dörd səs səviyyəsi (Pıçıltı, Alçaq, Orta, Yüksək) və ya Bağlı. Paketi seçəndə qısa nümunə çalır.
- Bütün seçimlərin saxlanır; quraşdırma köməkçisinin Görünüş addımında canlı önizləmə ilə də seçə bilərsən.

## Paketlər

Paketlər şəxsi zövqə bağlı element qruplarıdır; heç biri məcburi deyil. Quraşdırmada soruşulur, heç biri əvvəlcədən seçilmiş gəlmir; sonra Parametrlər → Xüsusiyyətlər-dən və ya Sagitta → Xüsusiyyətlər menyusundan açıb-bağlayırsan.

- **Dini paket:** yeni yazılar bismillah ilə açılır (sətir Mishafi/Amiri şrifti ilə, Claude-a heç getmir); türkcə dini ifadələr siyahısı (yalnız yazı dili türkcə olanda tətbiq olunur) və /sav, /ra, /cc, /as qısaltmaları; Təmmət sətrində hicri tarix; bismillah şriftinin seçimi. Paketi bağlasan, köhnə yazılardakı bismillah sətri yerində qalır, yalnız yeni yazılar sadə açılır.

## Xüsusiyyətlər

Sagitta → Xüsusiyyətlər-də (və Parametrlər-də) hər əlavə xüsusiyyəti bir-bir bağlamaq olar; bağlı olanda Sagitta əvvəlki kimi davranır. Düzəliş alətləri və Oxucu Gözü açıq gəlir; rituallar, vizual bəzəklər (vaxt işığı, mürəkkəb izi, yarpaq) və digər oxu alətləri (skelet, səsli oxu, əks-səda, kəsiklər) bağlı gəlir, istəsən buradan açırsan.

- **Düzəliş:** toxunma lüğəti, sürətli qeydlər, ağıllı tur, ilham keşi.
- **Oxu:** skelet, Oxucu Gözü, səsli oxu, əks-səda xəritəsi, kəsiklər dəftəri.
- **Ritual və atmosfer:** sabah sətri, astana, təmmət, sətir sonu zəngi və karetka, yarpaq, vaxt işığı, mürəkkəb izi.

**Fokus (fn T):** Sagitta tam ekrana keçir, yan panel çəkilir və Narahat Etməyin açılır; tam ekrandan çıxanda bağlanır. macOS tətbiqlərə bunu birbaşa açmağa icazə vermədiyi üçün Qısayollar tətbiqində iki qısayol lazımdır:

1. **Sagitta Odak Aç** (fokusu aç): Fokusu təyin et → Narahat Etməyin → Aç.
2. **Sagitta Odak Kapat** (fokusu bağla): Fokusu təyin et → Narahat Etməyin → Bağla.

Adları dəqiq belə yaz; Sagitta onları adına görə tapır. Qısayollar yoxdursa, tam ekran yenə işləyir; küncdə qısa xatırlatma görünür.

## Klaviatura qısayolları

Tam siyahı üçün Kömək → [Klaviatura qısayolları](yazi:KISAYOLLAR).

**Yazarkən**

- **fn S** · indi düzəlt
- **fn I** · ilham ver (Oxucu Gözü-ndə: redaktorun sualı)
- **fn Z** · Claude-un son düzəlişini geri qaytar
- **fn T** · tam ekran və Narahat Etməyin
- **fn D** · İrəli rejim / sərbəst rejim
- **Esc** · ilham kartını və ya açıq kartı bağla

**Oxuyarkən**

- **fn O** · skelet
- **fn R** · Oxucu Gözü
- **fn B** · səsli oxu, dayandır
- **fn 3** · dərin oxu (çəp baxış)
- **fn M** · musiqi çal, bağla
- **Boşluq** · səsli oxunu fasiləyə al, davam etdir

**Qeydlər**

- **⌫** (İrəli rejimdə və ya Oxucu Gözü-ndə) · qeyd aç, bağla
- **⟦x⟧ ⟦xx⟧ ⟦p⟧ ⟦?⟧** · son söz, son cümlə, abzas, bura qayıt

**Tətbiq**

- **⌘N** yeni yazı · **⌘,** Parametrlər · **⌘F** tap · **⌘?** bu bələdçi
- **⌘+ ⌘− ⌘0** yazı ölçüsü · **⌃⌘S** yan panel
- **⌘Z / ⇧⌘Z** geri qaytar, təkrarla (sərbəst rejimdə, Oxucu Gözü-ndən kənarda)

**fn düyməsi haqqında:** fn-ə tək basanda macOS emoji və ya diktə pəncərəsi aça bilər. Sistem Parametrləri → Klaviatura → “🌐 düyməsini basanda” → **Heç nə etmə** seçməyini tövsiyə edirik. Sagitta-nın fn qısayolları yalnız Sagitta öndə olanda işləyir, sistem qısayolları ilə toqquşmur.

## Məxfilik

- Yazıların bu Mac-də, Yazilar qovluğunda adi mətn kimi durur; tarixçə yerli git repozitoriyasındadır.
- Düzəliş üçün yalnız son yoxlamadan bəri yeni yazılan hissə və qısa kontekst sənin Claude Code-un vasitəsilə Anthropic-ə gedir. İlham və redaktorun sualı yalnız sən istəyəndə gedir.
- Sagitta telemetriya, analitika və ya reklam məlumatı toplamır, hesab istəmir, öz-özünə şəbəkəyə qoşulmur.

Ətraflı: [Məxfilik mətninin tamamı](yazi:GIZLILIK) · [Lisenziya müqaviləsi](yazi:LISANS) · [Üçüncü tərəf komponentləri](yazi:UCUNCU_TARAF) · [Buraxılış qeydləri](yazi:SURUM_NOTLARI)

## Problemlərin həlli

- **Küncdə “claude tapılmadı” yazılır:** Claude Code quraşdırılmayıb və ya axtarılan yerlərdə deyil. Başlanğıc bölməsindəki əmrlə quraşdır, sonra Sagitta-nı bağlayıb aç. Quraşdırma köməkçisinin Claude Code addımı vəziyyəti göstərir.
- **“Claude-a çatmaq olmadı, sonra yoxlayacağam”:** internet bağlantını, Terminal-da `claude` ilə hesaba daxil olduğunu və istifadə limitini yoxla. Quraşdırma köməkçisində “Bağlantını yoxla” bir kiçik sorğu ilə sınayır. Düzəldilməmiş hissə itmir; növbəti turda yenidən cəhd edilir.
- **Düzəliş heç gəlmir:** Ağıllı tur açıqdırsa, Sagitta kifayət qədər yeni mətnin yığılmasını gözləyir; fn S gözləmir. Açıq qeyd varkən avtomatik tur gözləyir.
- **Eyni yanlış düzəliş təkrarlanır:** fn Z ilə geri qaytar; toxunma lüğəti onu bir daha etməz. Ümumi meyldirsə, bir qayda təyin et.
- **Düzəlişlər başqa dildə gəlir:** Parametrlər → Ümumi → Dil bölməsində yazı dilini yoxla. O, interfeys dilindən ayrıdır.
- **fn qısayolları işləmir və ya emoji pəncərəsi açılır:** Klaviatura parametrlərində “🌐 düyməsini basanda” → Heç nə etmə. Bəzi xarici klaviaturalar fn düyməsini macOS-a ötürmür; Sagitta menyusundakı əmrlərdən istifadə edə bilərsən.
- **Narahat Etməyin açılmır:** iki qısayolun adlarını dəqiq yoxla (Sagitta Odak Aç, Sagitta Odak Kapat). Quraşdırma köməkçisinin Fokus addımındakı “Yoxla” düyməsi sınayır.
- **Səsli oxu səssizdir:** dilin üçün səs yüklənməmiş ola bilər: Sistem Parametrləri → Əlçatanlıq → Danışıq məzmunu.
- **Silə bilmirəm:** İrəli rejimin məqsədi budur; ⌫ qeyd açır, səhvlər arxadan düzəlir. Doğrudan da geri qayıtmalısansa, fn D sərbəst rejimə keçir.
- **Yazının köhnə variantı lazımdır:** Yazilar qovluğu git repozitoriyasıdır; Terminal-da `git log` ilə tarixçəyə baxa və ya onu bir git tətbiqi ilə aça bilərsən.

## Tez-tez verilən suallar

**Sagitta mənim yerimə yazırmı?**
Xeyr. Sagitta yalnız hərfləri və aşkar yazı səhvlərini düzəldir. İlham da sual və müşahidə kimi gəlir; hazır cümlə təklif etmir.

**Claude abunəliyi olmadan istifadə edə bilərəmmi?**
Bəli; yazmaq, İrəli rejim, sürətli qeydlər, hazır ifadələr, qaydalar, skelet, Oxucu Gözü, səsli oxu və rituallar Claude olmadan işləyir. Düzəliş, Claude-a gedən qeydlər, ilham və redaktorun sualı işləmir.

**Nə qədər token xərcləyir?**
Az: yalnız yeni yazılan hissə, qısa göstəriş və ən yüngül parametrlərlə gedir; ilham yalnız sən istəyəndə. İstifadə `Yazilar/.yazi/kullanim.jsonl` faylında sətir-sətir görünür.

**İnterfeysdən başqa dildə yaza bilərəmmi?**
Bəli. Yazı dilini Parametrlər → Ümumi → Dil bölməsində ayrıca seç; Claude həmin dildə düzəldir və cavab verir.

**Yazılarım haradadır, necə ehtiyat nüsxə çıxarım?**
Ev qovluğundakı Yazilar qovluğunda, adi mətn kimi. Qovluğu Time Machine-ə həvalə edə, köçürə və ya öz uzaq git repozitoriyanla sinxronlaşdıra bilərsən.

**Sagitta-nın Anthropic ilə əlaqəsi varmı?**
Xeyr. Sagitta sənin quraşdırdığın Claude Code-dan istifadə edir; Anthropic tərəfindən təsdiqlənməyib və dəstəklənmir.

**Neçə kompüterə quraşdıra bilərəm?**
Lisenziya bir nəfərlikdir; öz Mac-lərinə quraşdıra bilərsən. Ətraflı: [Lisenziya müqaviləsi](yazi:LISANS).

**Bir xüsusiyyəti bəyənmədim.**
Sagitta → Xüsusiyyətlər-dən bağla; Sagitta əvvəlki kimi davranır.
