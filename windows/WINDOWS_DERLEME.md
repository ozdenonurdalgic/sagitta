# Sagitta'yı Windows 11'de derlemek

Bu belge, Sagitta'nın Windows sürümünü kendi bilgisayarında derleyecek kişi içindir. Hepsi yaklaşık bir saat sürer (çoğu
indirme). Takılırsan bu klasörde Claude Code'u aç (`claude`) ve "WINDOWS_DERLEME.md'deki adımları benimle yap" de;
`CLAUDE.md` ona projeyi anlatır.

> Derlemekle uğraşmak istemezsen: GitHub'daki depoda **Actions** sekmesi → son "Windows" çalışması → **Artifacts** altından
> hazır kurulum dosyasını indirebilirsin. (Depo özel olduğu için seni ortak çalışan olarak eklemiş olmaları gerekir.)

## 1. Gerekli araçlar (bir kez)

Başlat menüsünden **PowerShell**'i aç ve sırayla çalıştır. Her biri bitince PowerShell'i kapatıp yeniden açmak en sağlamı.

```powershell
winget install --id Git.Git -e
winget install --id OpenJS.NodeJS.LTS -e
winget install --id Rustlang.Rustup -e
winget install --id Microsoft.VisualStudio.2022.BuildTools -e --override "--quiet --wait --add Microsoft.VisualStudio.Workload.VCTools --includeRecommended"
```

Son komut büyük (birkaç GB) ve sessiz kurulur; bitmesini bekle. Sonra:

```powershell
rustup default stable-msvc
node --version     # v20 ya da üstü
cargo --version
git --version
```

WebView2 Windows 11'de zaten kuruludur (Windows 10'da yoksa Microsoft'tan "WebView2 Evergreen Runtime"ı kur).

## 2. Kodu indir

```powershell
cd $HOME
gh auth login            # GitHub CLI yoksa: winget install --id GitHub.cli -e
gh repo clone ozdenonurdalgic/sagitta
cd sagitta\windows
```

(GitHub CLI istemezsen: `git clone https://github.com/ozdenonurdalgic/sagitta.git`; özel depo olduğu için tarayıcıda
giriş ister.)

**Önemli:** derleme `sagitta\windows` klasöründe yapılır ama üst klasördeki `Resources` (çeviriler, yazı tipleri, belgeler)
de gerekir. Depoyu bütün olarak indir; yalnızca `windows` klasörünü kopyalama.

## 3. Bağımlılıklar ve deneme

```powershell
npm install
npm run denetle          # tür denetimi, testler, çeviri denetimi: hepsi geçmeli
npm run tauri dev        # ilk seferde Rust derlemesi 5-10 dakika sürer
```

Sagitta penceresi açılır, kurulum sihirbazı gelir. Dikkat: `tauri dev` gerçek `Yazilar` klasörünü kullanır
(`C:\Users\<sen>\Yazilar`). Kapatmak için pencereyi kapat ya da PowerShell'de Ctrl+C.

## 4. Kurulum dosyası

```powershell
npm run tauri build
```

Çıktılar:

- `src-tauri\target\release\bundle\nsis\Sagitta_1.1.0_x64-setup.exe` (önerilen: yönetici izni istemez, kullanıcıya kurulur)
- `src-tauri\target\release\bundle\msi\Sagitta_1.1.0_x64_tr-TR.msi`

Kurulum dosyası imzalı olmadığı için Windows SmartScreen "Windows bilgisayarınızı korudu" diyebilir: **Ek bilgi →
Yine de çalıştır**.

## 5. Claude Code (düzeltme ve ilham için)

```powershell
irm https://claude.ai/install.ps1 | iex
claude                   # bir kez aç, Claude hesabınla giriş yap, sonra /exit
```

Sagitta'da Ayarlar (Ctrl+,) → Yazım & Claude → **Bağlantıyı dene**. "Claude yanıt verdi" görmelisin.

## 6. Güncellemek

```powershell
cd $HOME\sagitta
git pull
cd windows
npm install
npm run tauri build
```

## Sık sorunlar

| Belirti | Çözüm |
|---|---|
| `link.exe not found`, `msvc` hatası | Build Tools'u C++ iş yüküyle kur (1. adım), PowerShell'i yeniden aç. |
| `npm` tanınmıyor | Node kurulduktan sonra PowerShell'i kapatıp aç. |
| `Resources klasörü bulunamadı` | `windows` klasörü deponun içinde değil; depoyu bütün indir. |
| `running scripts is disabled` | `Set-ExecutionPolicy -Scope CurrentUser RemoteSigned` |
| Port 1420 kullanımda | Açık kalan bir `npm run dev`/`tauri dev` var; kapat. |
| Köşede "claude bulunamadı" | 5. adım; sonra Bağlantıyı dene. |
| Alt+S çalışmıyor | Soldaki Alt'ı kullan; ya da Ayarlar → Kısayollar → Ctrl+Shift. |

Bir hata olursa: hata metnini kopyala, bu klasörde `claude` aç ve yapıştır.
