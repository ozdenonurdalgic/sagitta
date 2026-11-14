// Muzik.swift karşılığı: yazarken arkada çalan müzik (fn M, varsayılan kapalı). Müzik Tidal koduyla yazılır;
// canlı kodlayıcı (uretici.ts) her bölümde (8 ya da 16 ölçü) ruh hâlinin paletinden yeni bir program yazar.
// Sesler sentez.ts'te yerelde üretilir. Otomatik modda yazma hızı enerjiyi, son dakikanın duygusu ruh hâlini
// belirler. İstenirse program kullanıcının kendi Tidal dosyasından okunur (.yazi/muzik.tidal).
// mac'teki "yerel model ezgi önersin" (Apple'ın cihaz içi modeli) Windows'ta yok.
import { Ayar } from "../ayarlar.ts";
import { Claude } from "../claude.ts";
import { kalici } from "../kalici.ts";
import { karistir, oturum, tabanBol } from "./desen.ts";
import { type Duygu, duygular, duyguBasligi, duyguMu, tahmin, YazmaIzi } from "./duygu.ts";
import { type Stil, stiller } from "./stil.ts";
import { enerjide, type Kontrol, programCoz, type TidalProgram } from "./tidal.ts";
import { type Bolum, program as uretProgram, yeniTohum, Zar } from "./uretici.ts";
import { Calgi, MuzikSentez } from "./sentez.ts";

export const muzikDuzeyleri: [string, number][] = [["Fısıltı", 0.22], ["Kısık", 0.4], ["Orta", 0.65], ["Yüksek", 0.95]];
export const KOD_DOSYASI = "muzik.tidal";

/** Swift'in rounded(): yarım sıfırdan uzağa. */
const yuvarla = (x: number) => Math.sign(x) * Math.round(Math.abs(x));
const simdi = () => performance.now() / 1000;

export function calgi(s: string): Calgi | null {
  switch (s) {
    case "piyano": case "superpiano": case "piano": return Calgi.piyano;
    case "epiyano": case "rhodes": return Calgi.epiyano;
    case "pad": return Calgi.pad;
    case "kalimba": return Calgi.kalimba;
    case "bas": case "bass": return Calgi.bas;
    case "bd": case "kick": return Calgi.kick;
    case "br": case "brush": case "sn": return Calgi.firca;
    case "hh": case "shaker": return Calgi.hisirti;
    case "cin": case "bell": return Calgi.cin;
    default: return null;
  }
}

class MuzikDenetci {
  // MARK: Ayarlar (mac ile aynı anahtarlar)
  get acik() {
    return Ayar.bool("muzik.acik");
  }
  set acik(v: boolean) {
    Ayar.set("muzik.acik", v);
    if (v) this.basla();
    else this.bitir();
    this.duyur();
  }

  /** "otomatik" ya da bir Duygu */
  get mod(): string {
    return Ayar.str("muzik.mod") ?? "otomatik";
  }
  set mod(v: string) {
    Ayar.set("muzik.mod", v);
    if (duyguMu(v)) this.istenen = v;
    this.duyur();
  }

  get duzeyAdi(): string {
    return Ayar.str("muzik.duzey") ?? "Kısık";
  }
  set duzeyAdi(v: string) {
    Ayar.set("muzik.duzey", v);
    if (this.acik) this.sentez.hedefDuzey = this.duzey;
    this.duyur();
  }
  private get duzey() {
    return muzikDuzeyleri.find(([a]) => a === this.duzeyAdi)?.[1] ?? 0.4;
  }

  get claudeDuygu() {
    return Ayar.bool("muzik.claude");
  }
  set claudeDuygu(v: boolean) {
    Ayar.set("muzik.claude", v);
    this.duyur();
  }

  get yagmur() {
    return Ayar.bool("muzik.yagmur", true);
  }
  set yagmur(v: boolean) {
    Ayar.set("muzik.yagmur", v);
    this.duyur();
  }

  /** Program kullanıcının kendi Tidal dosyasından. */
  get kendiKod() {
    return Ayar.bool("muzik.kendiKod");
  }
  set kendiKod(v: boolean) {
    Ayar.set("muzik.kendiKod", v);
    this.kodMetni = null;
    if (v) void this.kodDosyasiHazirla().then(() => this.koduOku());
    this.yeniBolumIste = true;
    this.duyur();
  }

  private dinleyiciler = new Set<(program: boolean) => void>();
  /** Ayar ya da program değişince (true: yalnızca program/enerji). */
  dinle(f: (program: boolean) => void) {
    this.dinleyiciler.add(f);
    return () => this.dinleyiciler.delete(f);
  }
  private duyur(program = false) {
    for (const f of this.dinleyiciler) f(program);
  }

  // MARK: Durum
  private sentez = new MuzikSentez();
  private zamanlayici: ReturnType<typeof setInterval> | null = null;
  private olcu = 0;
  private sonrakiOlcu = 0;
  duygu: Duygu = "sakin";
  private istenen: Duygu = "sakin";
  private aday: Duygu | null = null;
  enerji = 0.15;
  private iz = new YazmaIzi();
  private sonAnaliz = 0;
  private sonClaude = -1e9;
  private claudeBekliyor = false;
  private zar = new Zar(yeniTohum());
  private tempoOynama = 0;
  bolum: Bolum | null = null;
  private yeniBolumIste = false;
  /** Kendi kod dosyasının son okunan metni (değişince yeni bölüm). */
  private kodMetni: string | null = null;
  private kodYeni = false;
  private kodOkunuyor = false;
  kodHatalari: string[] = [];

  /** Açılışta kayıtlı ayara göre başlat. */
  hazirla() {
    const m = this.mod;
    if (duyguMu(m)) {
      this.istenen = m;
      this.duygu = m;
    }
    if (this.acik) this.basla();
  }

  degistir() {
    this.acik = !this.acik;
  }

  /** Yazılan karakterler (tuş dinleyicisinden). */
  yazildi(e: KeyboardEvent) {
    if (!this.acik) return;
    const t = simdi();
    if (e.key === "Backspace") return this.iz.sil(t);
    if (e.key === "Enter") return this.iz.ekle("\n", t);
    if ([...e.key].length === 1) this.iz.ekle(e.key, t);
  }

  /** Çalan programın metni (Çalan Kod penceresi için), üstünde durum satırları. */
  get calanKod(): string {
    const b = this.bolum;
    if (!b) return "-- müzik çalmıyor (fn M)";
    let s = `-- ruh hâli: ${duyguBasligi[this.duygu].toLocaleLowerCase("tr")} · enerji ${this.enerji.toFixed(2)}`;
    s += ` · ${Math.round(b.bpm)} bpm · ölçü ${this.olcu - b.bas + 1}/${b.uzunluk} · ${b.kaynak}\n`;
    if (this.kodHatalari.length) s += this.kodHatalari.map((h) => `-- HATA ${h}`).join("\n") + "\n";
    return (
      s +
      "\n" +
      b.program.satirlar
        .map((st) => {
          const calar = enerjide(st.enerji, this.enerji) ? "" : "  -- (şu an susuyor)";
          return `${st.ad} $ ${st.kod}${calar}`;
        })
        .join("\n\n")
    );
  }

  private ilkDokunus = () => {
    if (this.acik) this.sentez.baslat();
  };

  private basla() {
    oturum.deger = this.zar.next();
    this.tempoOynama = this.zar.kapali(-4, 4);
    this.sentez.baslat();
    this.sentez.hedefDuzey = this.duzey;
    // Tarayıcı sesi ancak bir kullanıcı hareketinden sonra açar: açılışta açıksa ilk tuşta başlasın.
    window.addEventListener("keydown", this.ilkDokunus, { once: true, capture: true });
    window.addEventListener("mousedown", this.ilkDokunus, { once: true, capture: true });
    if (!this.zamanlayici) {
      this.sonrakiOlcu = this.sentez.saat + Math.trunc(0.15 * this.sentez.sr);
      this.yeniBolumIste = true;
      this.zamanlayici = setInterval(() => this.tik(), 100);
    }
    if (this.kendiKod) void this.koduOku();
  }

  private bitir() {
    this.sentez.hedefDuzey = 0;
    this.sentez.temizle(0);
    setTimeout(() => {
      if (this.acik) return;
      if (this.zamanlayici) clearInterval(this.zamanlayici);
      this.zamanlayici = null;
      this.sentez.durdur();
      this.bolum = null;
      this.duyur(true);
    }, 2500);
  }

  // MARK: Şef

  private tik() {
    const now = simdi();
    if (now - this.sonAnaliz > 8) {
      this.analiz(now);
      this.sonAnaliz = now;
    }
    if (this.kendiKod && !this.kodOkunuyor) void this.koduOku();
    if (!this.sentez.calisiyor) return;
    this.planlaIleri();
    this.sentez.doldur(0.5);
  }

  private planlaIleri() {
    const sr = this.sentez.sr;
    const saat = this.sentez.saat;
    if (this.sonrakiOlcu < saat) this.sonrakiOlcu = saat + Math.trunc(0.1 * sr);
    while (this.sonrakiOlcu < saat + Math.trunc(0.6 * sr)) {
      this.bolumGerekirse();
      const b = this.bolum;
      if (!b) return;
      const stil = stiller[this.duygu] ?? stiller.sakin;
      const uzunluk = (4 * 60) / b.bpm;
      this.planla(stil, b, this.olcu - b.bas, this.sonrakiOlcu, uzunluk, sr);
      this.sentez.gecikmeSure = (60 / b.bpm) * 0.75;
      this.sentez.parlaklik = 0.3 + 0.6 * this.enerji;
      this.sentez.hisirtiDuzey = this.yagmur ? stil.doku : 0;
      this.sonrakiOlcu += Math.trunc(uzunluk * sr);
      this.olcu += 1;
    }
  }

  /** Bölüm bittiyse, ruh hâli değiştiyse ya da kod dosyası değiştiyse yeni program. */
  private bolumGerekirse() {
    let gerek = !this.bolum || this.yeniBolumIste || this.duygu !== this.istenen;
    if (this.bolum && this.olcu - this.bolum.bas >= this.bolum.uzunluk) gerek = true;
    if (this.kendiKod && this.kodYeni) {
      this.kodYeni = false;
      gerek = true;
    }
    if (!gerek) return;
    this.yeniBolumIste = false;
    const degisti = this.duygu !== this.istenen;
    this.duygu = this.istenen;
    const stil = stiller[this.duygu] ?? stiller.sakin;
    const eski = this.bolum;
    const z = this.zar;
    // Akor dizisi: öncekinden farklı olsun; ara ara ton kayar (en çok ±2 yarım ses).
    let ilerleyis = z.sec(stil.ilerleyisler);
    if (stil.ilerleyisler.length > 1 && eski && !degisti) while (ilerleyis === eski.ilerleyis) ilerleyis = z.sec(stil.ilerleyisler);
    let transpoz = degisti ? 0 : (eski?.transpoz ?? 0);
    if (!degisti && z.olasilik(0.25)) transpoz = z.sec([-2, 0, 2].filter((x) => x !== transpoz));
    const uzunluk = z.olasilik(0.6) ? 8 : 16;
    let program: TidalProgram;
    let kaynak: string;
    if (this.kendiKod) {
      program = programCoz(this.kodMetni ?? "");
      kaynak = "kendi kodun";
    } else {
      program = programCoz(uretProgram(stil.palet, uzunluk, z, null));
      kaynak = "üretici";
    }
    this.kodHatalari = program.hatalar;
    this.bolum = { bas: this.olcu, uzunluk: this.kendiKod ? 16 : uzunluk, ilerleyis, transpoz, bpm: stil.bpm + this.tempoOynama, program, kaynak };
    this.duyur(true);
  }

  /** Kendi kod dosyasını oku; değiştiyse bir sonraki ölçüde yeni program. */
  private async koduOku() {
    this.kodOkunuyor = true;
    try {
      const m = (await kalici.oku(KOD_DOSYASI)) ?? "";
      if (m !== this.kodMetni) {
        this.kodMetni = m;
        this.kodYeni = true;
      }
    } finally {
      setTimeout(() => (this.kodOkunuyor = false), 1000);
    }
  }

  /** Kendi kod dosyası yoksa çalan programla (açıklamalı) oluştur. */
  async kodDosyasiHazirla() {
    if ((await kalici.oku(KOD_DOSYASI)) !== null) return;
    let metin = `-- Sagitta müziği: Tidal kodu. Kaydettiğinde bir sonraki ölçüde çalar.
-- n: akor kökünden gam derecesi (gam ve akorlar ruh hâlinden), "k" "k7" "k9" akor.
-- s: piyano epiyano pad kalimba bas cin · bd br hh (davul)
-- denetimler: gain pan (0-1) legato octave (5 olağan) delay
-- dönüşümler: every sometimesBy often rarely off jux ply iter chunk fast slow rev degradeBy stack cat
-- satır sonu "-- enerji 0.4" ya da "-- enerji 0-0.3": yalnızca o yazma enerjisinde çalar.

`;
    const stil = stiller[this.duygu] ?? stiller.sakin;
    metin += this.bolum
      ? this.bolum.program.satirlar.map((s) => `${s.ad} $ ${s.kod}`).join("\n\n")
      : uretProgram(stil.palet, 8, new Zar(yeniTohum()), null).replaceAll("\n", "\n\n");
    await kalici.yaz(KOD_DOSYASI, metin);
  }

  private analiz(now: number) {
    this.iz.kirp(now);
    const hedef = YazmaIzi.enerji(this.iz.hiz(now));
    // Hızlanınca çabuk, yavaşlayınca ağır ağır.
    this.enerji += (hedef - this.enerji) * (hedef > this.enerji ? 0.45 : 0.18);
    this.duyur(true);
    if (this.mod !== "otomatik") return;
    if (this.claudeDuygu && !this.claudeBekliyor && now - this.sonClaude > 180 && [...this.iz.metin].length >= 150) this.claudeyaSor(now);
    const t = tahmin(this.iz.metin);
    if (!t) {
      this.aday = null;
      return;
    }
    // Aynı öneri iki kez üst üste gelirse geç (müzik bir cümle yüzünden sıçramasın).
    if (t === this.aday && t !== this.istenen) {
      this.istenen = t;
      this.duyur();
    }
    this.aday = t;
  }

  private claudeyaSor(now: number) {
    this.claudeBekliyor = true;
    this.sonClaude = now;
    const sistem = `Bir yazarın son dakikada yazdığı metni okuyup arka plan müziği için tek bir ruh hâli seç. Yalnızca şu kelimelerden birini yaz, başka hiçbir şey yazma: ${duygular.join(", ")}.`;
    Claude.run("haiku", sistem, this.iz.metin, undefined, 40)
      .then((r) => {
        Claude.logUsage("muzik", r);
        const w = r.text.toLocaleLowerCase("tr").replace(/^[\s\p{P}]+|[\s\p{P}]+$/gu, "");
        if (duyguMu(w) && this.mod === "otomatik") {
          this.istenen = w;
          this.aday = w;
          this.duyur();
        }
      })
      .catch(() => {})
      .finally(() => (this.claudeBekliyor = false));
  }

  private planla(stil: Stil, b: Bolum, yerel: number, bas: number, uzunluk: number, sr: number) {
    const n = b.ilerleyis.length;
    const kok = b.ilerleyis[((yerel % n) + n) % n];
    const z = new Zar(karistir(oturum.deger, BigInt(this.olcu)));
    for (const st of b.program.satirlar) {
      if (!(enerjide(st.enerji, this.enerji) || (this.enerji < 0.001 && st.enerji[0] === 0))) continue;
      for (const o of st.desen.sorgu(yerel)) {
        const k = o.k;
        const c = calgi(k.s ?? "piyano");
        if (c === null) continue;
        const vurmali = c === Calgi.kick || c === Calgi.firca || c === Calgi.hisirti;
        const insan = (z.kapali(0, 1) - 0.5) * (vurmali ? 0.004 : 0.012);
        const zaman = bas + Math.trunc(Math.max(0, o.bas * uzunluk + insan) * sr);
        const guc = (k.gain ?? 0.6) * (0.82 + 0.18 * z.kapali(0, 1)) * (0.85 + 0.3 * this.enerji);
        const sure = o.sure * uzunluk * (k.legato ?? 1);
        const pan = (k.pan ?? 0.5) * 2 - 1 + z.kapali(-0.15, 0.15);
        const fs = vurmali ? [60] : this.frekanslar(k, stil, kok, b.transpoz);
        for (const f of fs) {
          this.sentez.ekle({ zaman, calgi: c, frekans: f, sure, guc: Math.min(1.2, guc), pan: Math.max(-1, Math.min(1, pan)), gonder: k.delay ?? (vurmali ? 0 : 0.15) });
        }
      }
    }
  }

  /** n = akor kökünden gam derecesi; akor varsa akor sesleri; octave 5 = stilin kök oktavı. */
  private frekanslar(k: Kontrol, stil: Stil, kok: number, transpoz: number): number[] {
    const gn = stil.gam.length;
    const taban = kok + yuvarla(k.n ?? 0);
    const oktav = yuvarla((k.octave ?? 5) - 5) * 12;
    const hz = (derece: number) => {
      const o = tabanBol(derece, gn);
      const m = stil.kokMidi + transpoz + oktav + stil.gam[derece - o * gn] + 12 * o;
      return 440 * Math.pow(2, (Math.min(108, Math.max(24, m)) - 69) / 12);
    };
    const araliklar: Record<string, number[]> = { k: [0, 2, 4], k7: [0, 2, 4, 6], k9: [0, 4, 6, 8], k6: [0, 2, 4, 5], k4: [0, 3, 4] };
    return (araliklar[k.akor ?? ""] ?? [0]).map((a) => hz(taban + a));
  }
}

export const Muzik = new MuzikDenetci();
