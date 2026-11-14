//! Sagitta'nın ince Rust kabuğu. Bütün mantık TypeScript'tedir (src/); burada yalnızca
//! işletim sistemine dokunan birkaç iş var:
//! - dosya okuma/yazma (yazılar düz .txt, ~/Yazilar),
//! - git (yazılar klasörü sessiz bir git deposu),
//! - Claude Code'u görünmez bir süreç olarak çalıştırmak (`claude -p`),
//! - ayar dosyası, klasörü Gezgin'de açmak, yeniden başlatmak.
//! Mac sürümündeki karşılıkları: Store.swift, Claude.swift.

use serde::Serialize;
use std::fs;
use std::io::{Read, Write};
use std::path::{Path, PathBuf};
use std::process::{Command, Stdio};
use std::sync::Mutex;
use std::time::{Duration, Instant, SystemTime, UNIX_EPOCH};
use tauri::Manager;

#[cfg(windows)]
use std::os::windows::process::CommandExt;

/// Windows'ta alt süreç için siyah konsol penceresi açılmasın.
#[cfg(windows)]
const CREATE_NO_WINDOW: u32 = 0x0800_0000;

fn sessiz(c: &mut Command) -> &mut Command {
    #[cfg(windows)]
    c.creation_flags(CREATE_NO_WINDOW);
    c
}

/// git işleri sırayla yürüsün (aynı anda iki commit depoyu kilitler).
static GIT_KILIDI: Mutex<()> = Mutex::new(());

fn ev() -> PathBuf {
    std::env::var_os(if cfg!(windows) { "USERPROFILE" } else { "HOME" })
        .map(PathBuf::from)
        .unwrap_or_else(|| PathBuf::from("."))
}

// MARK: - Dosyalar

#[tauri::command]
fn ev_dizini() -> String {
    ev().to_string_lossy().into_owned()
}

/// Metin dosyasını okur. UTF-8 değilse (dışarıdan konmuş eski bir .txt) UTF-16 ya da
/// Windows-1254 (Türkçe) denenir; okunamayan dosya boş açılıp kaydedilince silinmiş olmasın.
#[tauri::command]
fn oku(yol: String) -> Option<String> {
    let veri = fs::read(&yol).ok()?;
    Some(coz(&veri))
}

fn coz(veri: &[u8]) -> String {
    if let Some(r) = veri.strip_prefix(&[0xEF, 0xBB, 0xBF]) {
        return String::from_utf8_lossy(r).into_owned();
    }
    if veri.starts_with(&[0xFF, 0xFE]) || veri.starts_with(&[0xFE, 0xFF]) {
        let (enc, _) = encoding_rs::Encoding::for_bom(veri).unwrap_or((encoding_rs::UTF_16LE, 2));
        return enc.decode(veri).0.into_owned();
    }
    match std::str::from_utf8(veri) {
        Ok(s) => s.to_owned(),
        Err(_) => encoding_rs::WINDOWS_1254.decode(veri).0.into_owned(),
    }
}

/// Atomik yazma: önce geçici dosya, sonra yerine taşı (yarım kalmış dosya olmasın).
#[tauri::command]
fn yaz(yol: String, metin: String) -> Result<(), String> {
    let p = PathBuf::from(&yol);
    if let Some(d) = p.parent() {
        fs::create_dir_all(d).map_err(|e| e.to_string())?;
    }
    let gecici = p.with_extension("sagitta-gecici");
    fs::write(&gecici, metin.as_bytes()).map_err(|e| e.to_string())?;
    fs::rename(&gecici, &p).map_err(|e| {
        let _ = fs::remove_file(&gecici);
        e.to_string()
    })
}

/// Dosyanın sonuna bir satır ekler (kullanım günlüğü).
#[tauri::command]
fn ekle(yol: String, satir: String) -> Result<(), String> {
    if let Some(d) = Path::new(&yol).parent() {
        let _ = fs::create_dir_all(d);
    }
    let mut f = fs::OpenOptions::new().create(true).append(true).open(&yol).map_err(|e| e.to_string())?;
    f.write_all(satir.as_bytes()).map_err(|e| e.to_string())
}

#[tauri::command]
fn var_mi(yol: String) -> bool {
    Path::new(&yol).exists()
}

#[tauri::command]
fn klasor_olustur(yol: String) -> Result<(), String> {
    fs::create_dir_all(&yol).map_err(|e| e.to_string())
}

#[tauri::command]
fn sil(yol: String) -> Result<(), String> {
    fs::remove_file(&yol).map_err(|e| e.to_string())
}

#[derive(Serialize)]
struct Belge {
    yol: String,
    ad: String,
    /// Son değişiklik, Unix milisaniye.
    degisme: f64,
    /// Başlık için baştan bir parça.
    bas: String,
}

/// Klasördeki .txt yazılar, en son değiştirilen başta. Gizli dosyalar atlanır.
#[tauri::command]
fn listele(klasor: String) -> Vec<Belge> {
    let mut out = Vec::new();
    let Ok(rd) = fs::read_dir(&klasor) else { return out };
    for e in rd.flatten() {
        let p = e.path();
        let ad = e.file_name().to_string_lossy().into_owned();
        if ad.starts_with('.') || p.extension().map(|x| x.to_ascii_lowercase()) != Some("txt".into()) {
            continue;
        }
        let Ok(md) = e.metadata() else { continue };
        if !md.is_file() {
            continue;
        }
        let degisme = md
            .modified()
            .ok()
            .and_then(|t| t.duration_since(UNIX_EPOCH).ok())
            .map(|d| d.as_millis() as f64)
            .unwrap_or(0.0);
        let mut bas = String::new();
        if let Ok(mut f) = fs::File::open(&p) {
            let mut buf = vec![0u8; 1200];
            let n = f.read(&mut buf).unwrap_or(0);
            buf.truncate(n);
            bas = coz(&buf);
        }
        out.push(Belge { yol: p.to_string_lossy().into_owned(), ad, degisme, bas });
    }
    out.sort_by(|a, b| b.degisme.partial_cmp(&a.degisme).unwrap_or(std::cmp::Ordering::Equal));
    out
}

// MARK: - git

fn git_yolu() -> Option<PathBuf> {
    if cfg!(windows) {
        let mut adaylar = vec![];
        for v in ["ProgramFiles", "ProgramW6432", "ProgramFiles(x86)"] {
            if let Some(pf) = std::env::var_os(v) {
                adaylar.push(PathBuf::from(&pf).join("Git").join("cmd").join("git.exe"));
            }
        }
        if let Some(la) = std::env::var_os("LOCALAPPDATA") {
            adaylar.push(PathBuf::from(la).join("Programs").join("Git").join("cmd").join("git.exe"));
        }
        if let Some(p) = adaylar.into_iter().find(|p| p.is_file()) {
            return Some(p);
        }
        return yolda_bul("git");
    }
    ["/usr/bin/git", "/opt/homebrew/bin/git", "/usr/local/bin/git"]
        .iter()
        .map(PathBuf::from)
        .find(|p| p.is_file())
        .or_else(|| yolda_bul("git"))
}

/// PATH'te arar (Windows'ta .exe, .cmd uzantılarıyla).
fn yolda_bul(ad: &str) -> Option<PathBuf> {
    let path = std::env::var_os("PATH")?;
    let uzantilar: &[&str] = if cfg!(windows) { &[".exe", ".cmd", ".bat"] } else { &[""] };
    for d in std::env::split_paths(&path) {
        for u in uzantilar {
            let p = d.join(format!("{ad}{u}"));
            if p.is_file() {
                return Some(p);
            }
        }
    }
    None
}

#[tauri::command]
fn git_var() -> bool {
    git_yolu().is_some()
}

/// git'i yazılar klasöründe çalıştırır; çıkış kodunu döndürür (-1: git yok).
#[tauri::command]
async fn git(klasor: String, args: Vec<String>) -> i32 {
    tauri::async_runtime::spawn_blocking(move || {
        let _k = GIT_KILIDI.lock().unwrap_or_else(|e| e.into_inner());
        let Some(g) = git_yolu() else { return -1 };
        let mut c = Command::new(g);
        c.arg("-C").arg(&klasor).args(&args).stdin(Stdio::null()).stdout(Stdio::null()).stderr(Stdio::null());
        sessiz(&mut c);
        c.status().ok().and_then(|s| s.code()).unwrap_or(-1)
    })
    .await
    .unwrap_or(-1)
}

/// git'i çalıştırır ve çıktısını döner (mürekkep izi için `git log`). Başarısızsa boş.
#[tauri::command]
async fn git_cikti(klasor: String, args: Vec<String>) -> String {
    tauri::async_runtime::spawn_blocking(move || {
        let _k = GIT_KILIDI.lock().unwrap_or_else(|e| e.into_inner());
        let Some(g) = git_yolu() else { return String::new() };
        let mut c = Command::new(g);
        c.arg("-C").arg(&klasor).args(&args).stdin(Stdio::null()).stdout(Stdio::piped()).stderr(Stdio::null());
        sessiz(&mut c);
        match c.output() {
            Ok(o) => String::from_utf8_lossy(&o.stdout).into_owned(),
            Err(_) => String::new(),
        }
    })
    .await
    .unwrap_or_default()
}

// MARK: - Claude Code

/// Çalıştırılacak komut: ya doğrudan claude(.exe), ya da npm ile kurulmuşsa node + cli.js
/// (Windows'ta .cmd dosyasına çok satırlı sistem promptu güvenle geçirilemez).
#[derive(Clone)]
struct ClaudeKomut {
    program: PathBuf,
    on_ek: Vec<String>,
}

fn claude_bul_ic() -> Option<ClaudeKomut> {
    let ev = ev();
    let tek = |p: PathBuf| ClaudeKomut { program: p, on_ek: vec![] };
    if cfg!(windows) {
        // 1) Yerel kurulum (claude.ai/install.ps1): %USERPROFILE%\.local\bin\claude.exe
        let yerel = ev.join(".local").join("bin").join("claude.exe");
        if yerel.is_file() {
            return Some(tek(yerel));
        }
        // 2) npm ile: %APPDATA%\npm\node_modules\@anthropic-ai\claude-code\cli.js
        let mut npm_kokleri = vec![];
        if let Some(ad) = std::env::var_os("APPDATA") {
            npm_kokleri.push(PathBuf::from(ad).join("npm"));
        }
        if let Some(c) = yolda_bul("claude") {
            if let Some(d) = c.parent() {
                if c.extension().map(|e| e.eq_ignore_ascii_case("exe")).unwrap_or(false) {
                    return Some(tek(c));
                }
                npm_kokleri.push(d.to_path_buf());
            }
        }
        for k in npm_kokleri {
            let cli = k.join("node_modules").join("@anthropic-ai").join("claude-code").join("cli.js");
            if cli.is_file() {
                let node = [k.join("node.exe")]
                    .into_iter()
                    .chain(std::env::var_os("ProgramFiles").map(|p| PathBuf::from(p).join("nodejs").join("node.exe")))
                    .find(|p| p.is_file())
                    .or_else(|| yolda_bul("node"));
                if let Some(node) = node {
                    return Some(ClaudeKomut { program: node, on_ek: vec![cli.to_string_lossy().into_owned()] });
                }
            }
            // Yeni npm paketleri yerel bir claude.exe getirir.
            let exe = k.join("node_modules").join("@anthropic-ai").join("claude-code").join("bin").join("claude.exe");
            if exe.is_file() {
                return Some(tek(exe));
            }
        }
        return None;
    }
    [
        ev.join(".local/bin/claude"),
        PathBuf::from("/opt/homebrew/bin/claude"),
        PathBuf::from("/usr/local/bin/claude"),
        ev.join(".claude/local/claude"),
    ]
    .into_iter()
    .find(|p| p.is_file())
    .map(tek)
    .or_else(|| yolda_bul("claude").map(tek))
}

/// Kurulum sihirbazı ve durum yazısı için: bulunan claude'un yolu.
#[tauri::command]
fn claude_bul() -> Option<String> {
    claude_bul_ic().map(|k| match k.on_ek.first() {
        Some(cli) => cli.clone(),
        None => k.program.to_string_lossy().into_owned(),
    })
}

/// `claude -p` ile tek seferlik, araçsız, oturumsuz bir istek. Ham JSON çıktısını döndürür
/// (ayrıştırma TypeScript'te, src/claude.ts). Hata: "bulunamadi" ya da kısa açıklama.
#[tauri::command]
async fn claude(
    model: String,
    sistem: String,
    girdi: String,
    efor: Option<String>,
    sure: Option<u64>,
    calisma: Option<String>,
) -> Result<String, String> {
    tauri::async_runtime::spawn_blocking(move || claude_calistir(model, sistem, girdi, efor, sure.unwrap_or(120), calisma))
        .await
        .map_err(|e| e.to_string())?
}

fn claude_calistir(
    model: String,
    sistem: String,
    girdi: String,
    efor: Option<String>,
    sure: u64,
    calisma: Option<String>,
) -> Result<String, String> {
    let k = claude_bul_ic().ok_or_else(|| "bulunamadi".to_string())?;
    let mut c = Command::new(&k.program);
    c.args(&k.on_ek);
    c.args(["-p", "--model", &model, "--system-prompt", &sistem, "--tools", "", "--strict-mcp-config"]);
    c.args(["--setting-sources", "", "--no-session-persistence", "--output-format", "json"]);
    if let Some(e) = efor {
        c.args(["--effort", &e]);
    }
    if let Some(d) = calisma.filter(|d| Path::new(d).is_dir()) {
        c.current_dir(d);
    }
    // Sagitta bir Claude Code oturumunun içinden açıldıysa iç içe oturum sayılmasın.
    for (anahtar, _) in std::env::vars_os() {
        let a = anahtar.to_string_lossy();
        if a.starts_with("CLAUDECODE") || a.starts_with("CLAUDE_CODE_") {
            c.env_remove(&anahtar);
        }
    }
    if !cfg!(windows) {
        let ev = ev();
        let eski = std::env::var("PATH").unwrap_or_default();
        c.env("PATH", format!("{}/.local/bin:/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:{eski}", ev.display()));
    }
    c.stdin(Stdio::piped()).stdout(Stdio::piped()).stderr(Stdio::piped());
    sessiz(&mut c);
    let mut cocuk = c.spawn().map_err(|e| format!("başlatılamadı: {e}"))?;

    // Girdi ayrı iş parçacığında yazılır: claude erken çıkarsa kırık boru uygulamayı durdurmasın.
    let mut stdin = cocuk.stdin.take();
    let yazici = std::thread::spawn(move || {
        if let Some(s) = stdin.as_mut() {
            let _ = s.write_all(girdi.as_bytes());
        }
        drop(stdin);
    });
    let mut stdout = cocuk.stdout.take().ok_or("çıktı yok")?;
    let okuyucu = std::thread::spawn(move || {
        let mut v = Vec::new();
        let _ = stdout.read_to_end(&mut v);
        v
    });
    let mut stderr = cocuk.stderr.take();
    let hata_okuyucu = std::thread::spawn(move || {
        let mut s = String::new();
        if let Some(e) = stderr.as_mut() {
            let _ = e.read_to_string(&mut s);
        }
        s
    });

    let bas = Instant::now();
    loop {
        match cocuk.try_wait() {
            Ok(Some(_)) => break,
            Ok(None) if bas.elapsed() > Duration::from_secs(sure) => {
                let _ = cocuk.kill();
                let _ = cocuk.wait();
                return Err("zaman aşımı".into());
            }
            Ok(None) => std::thread::sleep(Duration::from_millis(80)),
            Err(e) => return Err(e.to_string()),
        }
    }
    let _ = yazici.join();
    let cikti = okuyucu.join().unwrap_or_default();
    let hata = hata_okuyucu.join().unwrap_or_default();
    let s = String::from_utf8_lossy(&cikti).into_owned();
    if s.trim().is_empty() {
        let h = hata.trim();
        return Err(if h.is_empty() { "çıktı yok".into() } else { h.chars().take(400).collect() });
    }
    Ok(s)
}

// MARK: - Ayarlar ve sistem

fn ayar_dosyasi(app: &tauri::AppHandle) -> PathBuf {
    let d = app.path().app_config_dir().unwrap_or_else(|_| ev().join(".sagitta"));
    let _ = fs::create_dir_all(&d);
    d.join("ayarlar.json")
}

#[tauri::command]
fn ayar_oku(app: tauri::AppHandle) -> String {
    fs::read_to_string(ayar_dosyasi(&app)).unwrap_or_else(|_| "{}".into())
}

#[tauri::command]
fn ayar_yaz(app: tauri::AppHandle, json: String) -> Result<(), String> {
    yaz(ayar_dosyasi(&app).to_string_lossy().into_owned(), json)
}

/// Klasörü Dosya Gezgini'nde (mac'te Finder) açar.
#[tauri::command]
fn klasoru_goster(yol: String) {
    let program = if cfg!(windows) { "explorer" } else if cfg!(target_os = "macos") { "open" } else { "xdg-open" };
    let mut c = Command::new(program);
    c.arg(&yol);
    let _ = c.spawn();
}

/// Bir web adresini ya da dosyayı varsayılan uygulamayla açar.
#[tauri::command]
fn ac(hedef: String) {
    if cfg!(windows) {
        let mut c = Command::new("cmd");
        c.args(["/C", "start", "", &hedef]);
        sessiz(&mut c);
        let _ = c.spawn();
    } else {
        let _ = Command::new(if cfg!(target_os = "macos") { "open" } else { "xdg-open" }).arg(&hedef).spawn();
    }
}

/// Düz metin dosyasını düzenleyicide açar (Windows'ta Not Defteri: .tidal uzantısını tanımaz).
#[tauri::command]
fn metni_ac(yol: String) {
    if cfg!(windows) {
        let mut c = Command::new("notepad.exe");
        c.arg(&yol);
        let _ = c.spawn();
    } else {
        let mut c = Command::new(if cfg!(target_os = "macos") { "open" } else { "xdg-open" });
        if cfg!(target_os = "macos") {
            c.arg("-t");
        }
        let _ = c.arg(&yol).spawn();
    }
}

#[tauri::command]
fn simdi() -> f64 {
    SystemTime::now().duration_since(UNIX_EPOCH).map(|d| d.as_millis() as f64).unwrap_or(0.0)
}

#[tauri::command]
fn yeniden_baslat(app: tauri::AppHandle) {
    app.restart();
}

#[tauri::command]
fn cik(app: tauri::AppHandle) {
    app.exit(0);
}

#[cfg_attr(mobile, tauri::mobile_entry_point)]
pub fn run() {
    tauri::Builder::default()
        .plugin(tauri_plugin_dialog::init())
        .invoke_handler(tauri::generate_handler![
            ev_dizini, oku, yaz, ekle, var_mi, klasor_olustur, sil, listele, git_var, git, git_cikti, claude_bul, claude,
            ayar_oku, ayar_yaz, klasoru_goster, ac, metni_ac, simdi, yeniden_baslat, cik
        ])
        .run(tauri::generate_context!())
        .expect("Sagitta başlatılamadı");
}

#[cfg(test)]
mod testler {
    use super::*;

    #[test]
    fn kodlamalar_cozulur() {
        assert_eq!(coz("çiçek".as_bytes()), "çiçek");
        assert_eq!(coz(&[0xEF, 0xBB, 0xBF, b'a']), "a");
        // Windows-1254: ş = 0xFE, ğ = 0xF0
        assert_eq!(coz(&[0xFE, 0xF0]), "şğ");
        // UTF-16 LE, BOM'lu
        assert_eq!(coz(&[0xFF, 0xFE, b'a', 0, 0x5F, 0x01]), "aş");
    }

    #[test]
    fn yaz_oku_listele() {
        let d = std::env::temp_dir().join(format!("sagitta-test-{}", std::process::id()));
        let _ = fs::remove_dir_all(&d);
        let y = d.join("bir yazı.txt").to_string_lossy().into_owned();
        yaz(y.clone(), "Merhaba\ndünya".into()).unwrap();
        yaz(d.join(".gizli.txt").to_string_lossy().into_owned(), "x".into()).unwrap();
        assert_eq!(oku(y.clone()).as_deref(), Some("Merhaba\ndünya"));
        let l = listele(d.to_string_lossy().into_owned());
        assert_eq!(l.len(), 1);
        assert_eq!(l[0].ad, "bir yazı.txt");
        let _ = fs::remove_dir_all(&d);
    }

    /// Gerçek Claude Code ile (giriş yapılmış olmalı): cargo test -- --ignored
    #[test]
    #[ignore]
    fn claude_cevap_verir() {
        let r = claude_calistir("haiku".into(), "Reply with exactly: ok".into(), "ping".into(), None, 90, None).unwrap();
        let v: serde_json::Value = serde_json::from_str(&r[r.find('{').unwrap()..]).unwrap();
        assert_eq!(v["is_error"], false, "{r}");
        assert!(v["result"].as_str().unwrap().to_lowercase().contains("ok"));
    }
}
