# Gizlilik

Kısaca: yazıların senin bilgisayarında kalır. Sagitta hiçbir şey toplamaz, hiçbir sunucuya kendisi bağlanmaz. Düzeltme ve ilham için yalnızca gereken parça, senin kendi Claude Code'un üzerinden Anthropic'e gider.

## Yazıların nerede durur

- Her yazı, yazılar klasöründe (varsayılan olarak kullanıcı klasöründeki **Yazilar**) düz bir `.txt` dosyasıdır.
- Klasör aynı zamanda yerel bir **git** deposudur: kayıtlar sessizce bu depoya işlenir. Geçmiş yalnızca bu bilgisayarda tutulur; Sagitta onu hiçbir yere göndermez (uzak depo eklemek senin elinde).
- Sagitta'nın kendi küçük dosyaları klasördeki gizli `.yazi` klasöründedir ve git'e işlenmez: kuralların (`kurallar.json`), dokunma sözlüğü (`dokunma.json`), “son bakılan hâller” (`baselines/`) ve ilham önbelleği.
- Ayarların `%APPDATA%\com.kemal.sagitta\ayarlar.json` dosyasındadır.

## Anthropic'e ne gider, ne zaman

Sagitta, bu bilgisayarda senin kurduğun Claude Code'u (`claude -p`) pencere açmadan çalıştırır. İstek senin hesabınla, Claude Code'un üzerinden Anthropic'e gider. Sagitta'nın arada bir sunucusu yoktur. Claude Code araçlar, eklentiler ve oturum kaydı kapalı olarak çalıştırılır.

- **Düzeltme** (beş dakikada bir, yeterince yeni metin birikince, fn S'de, yazı değiştirirken ve çıkışta): yalnızca son kontrolden beri **yeni yazılan ya da değişen kısım** (bir seferde en çok 12.000 karakter) ve anlamı çözmek için hemen öncesinden en çok 400 karakterlik bağlam. Yazdığın genel kurallar da talimata eklenir.
- **Notlar** (⟦ … ⟧, İleri modda ⌫ ile): notlar ve notlardan önceki en çok 6.000 karakter. ⟦x⟧ ⟦xx⟧ ⟦p⟧ ⟦?⟧ hiç gönderilmez; yerelde işlenir.
- **İlham** (yalnızca fn I'ye bastığında): imlecin önünden en çok 3.000, ardından en çok 500 karakter.
- **Editörün sorusu** (yalnızca Okur Gözü'nde fn I'ye bastığında): yazının tamamı, en çok 16.000 karakter, notlar çıkarılmış.
- **Müzik duygusu** (yalnızca Ayarlar → Sesler → Müzik'te “Duyguyu Claude seçsin” açıksa; varsayılan kapalı): müzik çalarken en çok üç dakikada bir, son bir dakikada yazdığın metin (Claude haiku'ya).
- **Bağlantı testi** (kurulumda ya da ayarlarda istersen): üç kelimelik bir cümle.

Hiç gönderilmeyenler: bismillah satırı, “buraya dön” işaretleri, başka yazıların, dosya adları, kuralların listesi dışında kalan ayarların, git geçmişin.

Gönderilen metin Anthropic'in kendi [kullanım koşullarına](https://www.anthropic.com/legal) ve gizlilik politikasına tabidir. Sagitta'nın ve geliştiricisinin Anthropic'le bir bağı yoktur. Claude Code'u hiç kurmazsan ya da bağlamazsan hiçbir metin dışarı çıkmaz.

## Sagitta neleri toplamaz

- Telemetri, kullanım analizi, çökme raporu, reklam kimliği yok.
- Hesap, kayıt, e-posta yok.
- Sagitta kendi başına ağa bağlanmaz; tek dış bağlantı yukarıdaki Claude Code çağrılarıdır.

(Windows'un kendi tanılama verileri, Ayarlar → Gizlilik ve güvenlik'teki seçimine göre Microsoft'a gidebilir; Sagitta'nın penceresini çizen WebView2 de Microsoft Edge'in bir parçasıdır. Bunlar Sagitta'nın denetiminde değildir.)

## Silmek

Bir yazıyı silmek için dosyasını yazılar klasöründen silmen yeter; git geçmişinde eski hâlleri kalır. Her şeyi silmek için Yazilar klasörünü (içindeki gizli `.git` ve `.yazi` ile birlikte) ve `%APPDATA%\com.kemal.sagitta` klasörünü silebilirsin.

## İletişim

Özden Onur Dalgıç · [E-posta]
