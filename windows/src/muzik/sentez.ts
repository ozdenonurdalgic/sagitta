// MuzikSentez.swift karşılığı: müzik sentezleyicisi, tümü yerelde üretilir (indirme yok). Çalgılar: keçeli piyano,
// elektrik piyano (FM), pad (üç saw + süzgeç), kalimba, bas, yumuşak davul (kick, fırça, hışırtı), çan.
// Sonra stereo gecikme → yankı (büyük salon). Ses mac'teki gibi örnek örnek hesaplanır; Web Audio'ya bloklar hâlinde
// (yarım saniye önden) verilir. Yankı: ConvolverNode, yerelde üretilmiş bir salon yanıtıyla.

export enum Calgi {
  piyano,
  epiyano,
  pad,
  kalimba,
  bas,
  kick,
  firca,
  hisirti,
  cin,
}

export interface Nota {
  /** Örnek cinsinden mutlak zaman. */
  zaman: number;
  calgi: Calgi;
  frekans: number;
  /** Saniye (bırakma öncesi). */
  sure: number;
  guc: number;
  pan: number;
  /** Gecikmeye gönderim. */
  gonder: number;
}

class Ses {
  aktif = false;
  calgi = Calgi.piyano;
  f = 0;
  guc = 0;
  panL = 0.7;
  panR = 0.7;
  gonder = 0;
  yas = 0;
  uzunluk = 0;
  p0 = 0;
  p1 = 0;
  p2 = 0;
  p3 = 0;
  lp = 0;
  lp2 = 0;
  bp = 0;
}

const ikiPi = 2 * Math.PI;
const { sin, exp, min, max, cos, pow, tanh } = Math;

export class MuzikSentez {
  readonly sr = 48000;
  private ctx: AudioContext | null = null;
  private cikis: GainNode | null = null;

  private readonly sesSayisi = 64;
  private sesler = Array.from({ length: 64 }, () => new Ses());
  private kuyruk: Nota[] = [];

  private readonly gecikmeBoyu = 48000 * 2;
  private gecL = new Float32Array(this.gecikmeBoyu);
  private gecR = new Float32Array(this.gecikmeBoyu);
  private gecYaz = 0;

  /** Üretilen son örnek (planlayıcı buna göre ileriyi yazar). */
  saat = 0;
  hedefDuzey = 0;
  gecikmeSure = 0.375;
  hisirtiDuzey = 0;
  parlaklik = 0.5;
  private duzey = 0;
  private tohum = 0x12345678;
  private dokuLP = 0;
  private dokuLP2 = 0;
  /** Bir sonraki bloğun AudioContext zamanı. */
  private sonraki = 0;
  private readonly blok = 2048;

  get calisiyor(): boolean {
    return this.ctx?.state === "running";
  }

  baslat() {
    if (!this.ctx) this.kur();
    void this.ctx?.resume();
  }

  /** Sessizliğe indikten sonra durdur (pil ve işlemci için). */
  durdur() {
    void this.ctx?.suspend();
  }

  ekle(n: Nota) {
    if (this.kuyruk.length < 512) this.kuyruk.push(n);
  }

  /** Bekleyen notaları boşalt. */
  temizle(sonrasi: number) {
    this.kuyruk = this.kuyruk.filter((n) => n.zaman < sonrasi);
  }

  private kur() {
    try {
      const ctx = new AudioContext({ sampleRate: this.sr, latencyHint: "playback" });
      const kuru = ctx.createGain();
      const islak = ctx.createGain();
      const yanki = ctx.createConvolver();
      yanki.buffer = salonYaniti(ctx);
      // AVAudioUnitReverb wetDryMix 32.
      kuru.gain.value = 0.68;
      islak.gain.value = 0.32 * 1.6;
      kuru.connect(ctx.destination);
      yanki.connect(islak).connect(ctx.destination);
      const cikis = ctx.createGain();
      cikis.connect(kuru);
      cikis.connect(yanki);
      this.ctx = ctx;
      this.cikis = cikis;
    } catch {
      this.ctx = null;
    }
  }

  /** Çalma zamanının yarım saniye önüne kadar ses üretip sıraya koy. */
  doldur(onde = 0.5) {
    const ctx = this.ctx;
    if (!ctx || !this.cikis || ctx.state !== "running") return;
    const simdi = ctx.currentTime;
    if (this.sonraki < simdi + 0.03) this.sonraki = simdi + 0.05; // takıldıysa yeniden hizala
    while (this.sonraki < simdi + onde) {
      const b = ctx.createBuffer(2, this.blok, this.sr);
      const l = new Float32Array(this.blok),
        r = new Float32Array(this.blok);
      this.uret(l, r, this.blok);
      b.copyToChannel(l, 0);
      b.copyToChannel(r, 1);
      const s = ctx.createBufferSource();
      s.buffer = b;
      s.connect(this.cikis);
      s.start(this.sonraki);
      this.sonraki += this.blok / this.sr;
    }
  }

  get sessiz(): boolean {
    return this.duzey < 0.0005 && this.hedefDuzey === 0;
  }

  // MARK: - Üretim

  private gurultu(): number {
    let t = this.tohum;
    t ^= t << 13;
    t >>>= 0;
    t ^= t >>> 17;
    t ^= t << 5;
    t >>>= 0;
    this.tohum = t;
    return (t / 4294967295) * 2 - 1;
  }

  private kuyruktanAl(son: number) {
    if (!this.kuyruk.length) return;
    this.kuyruk.sort((a, b) => a.zaman - b.zaman);
    while (this.kuyruk.length && this.kuyruk[0].zaman < son) this.baslatNota(this.kuyruk.shift()!);
  }

  private baslatNota(n: Nota) {
    // Boş ses yoksa en yaşlı sesi çal.
    let sec = -1,
      enYasli = -1;
    for (let i = 0; i < this.sesSayisi; i++) {
      if (!this.sesler[i].aktif) {
        sec = i;
        break;
      }
      if (this.sesler[i].yas > enYasli) {
        enYasli = this.sesler[i].yas;
        sec = i;
      }
    }
    if (sec < 0) return;
    const s = new Ses();
    s.aktif = true;
    s.calgi = n.calgi;
    s.f = n.frekans;
    s.guc = n.guc;
    const a = ((n.pan + 1) * Math.PI) / 4;
    s.panL = cos(a);
    s.panR = sin(a);
    s.gonder = n.gonder;
    s.uzunluk = Math.trunc(max(0.01, n.sure) * this.sr);
    if (n.calgi === Calgi.piyano) s.p3 = max(0.6, min(4.5, 3.2 * pow(220 / n.frekans, 0.4)));
    // Zamanında başlamadıysa baştan çal; erken gelmişse bekle.
    s.yas = min(0, this.saat - n.zaman);
    this.sesler[sec] = s;
  }

  uret(l: Float32Array, r: Float32Array, n: number) {
    this.kuyruktanAl(this.saat + n);
    const dt = 1 / this.sr;
    const gecN = max(1, min(this.gecikmeBoyu - 1, Math.trunc(this.gecikmeSure * this.sr)));
    const doku = this.hisirtiDuzey;
    const sesler = this.sesler;
    for (let i = 0; i < n; i++) {
      let L = 0,
        R = 0,
        G = 0;
      for (let v = 0; v < this.sesSayisi; v++) {
        const s = sesler[v];
        if (!s.aktif) continue;
        const x = this.ornek(s, dt);
        L += x * s.panL;
        R += x * s.panR;
        G += x * s.gonder;
      }
      // Doku: yumuşak yağmur (süzülmüş gürültü + seyrek damla).
      if (doku > 0) {
        const w = this.gurultu();
        this.dokuLP += 0.08 * (w - this.dokuLP);
        this.dokuLP2 += 0.02 * (this.dokuLP - this.dokuLP2);
        let d = (this.dokuLP - this.dokuLP2) * 0.9;
        if (this.tohum % 9000 === 0) d += this.gurultu() * 0.4;
        L += d * doku * 0.5;
        R += (d * 0.8 + this.gurultu() * 0.004) * doku * 0.5;
      }
      // Stereo ping-pong gecikme.
      const okuma = (this.gecYaz - gecN + this.gecikmeBoyu) % this.gecikmeBoyu;
      const dl = this.gecL[okuma],
        dr = this.gecR[okuma];
      this.gecL[this.gecYaz] = G * 0.5 + dr * 0.38;
      this.gecR[this.gecYaz] = dl * 0.38;
      this.gecYaz = (this.gecYaz + 1) % this.gecikmeBoyu;
      L += dl * 0.55;
      R += dr * 0.55;

      this.duzey += (this.hedefDuzey - this.duzey) * 0.00004; // ~0,6 sn'de yumuşak geçiş
      l[i] = tanh(L * 0.55) * this.duzey;
      r[i] = tanh(R * 0.55) * this.duzey;
    }
    this.saat += n;
  }

  /** Tek sesin bir örneği. */
  private ornek(s: Ses, dt: number): number {
    s.yas += 1;
    if (s.yas <= 0) return 0;
    const t = s.yas * dt;
    const birakildi = s.yas > s.uzunluk;
    const tb = birakildi ? (s.yas - s.uzunluk) * dt : 0;
    const f = s.f,
      g = s.guc;
    let y = 0;
    switch (s.calgi) {
      case Calgi.piyano: {
        // Keçeli piyano: hafif inarmonik kısmiler, üst kısmiler daha çabuk söner; çift tel vuruşu.
        const tau = s.p3;
        const parlak = 0.42 + 0.35 * g;
        let amp = 1;
        let e1 = exp(-t / (tau * 0.18)),
          e2 = exp(-t / tau);
        const r1 = exp((-t * 0.65) / (tau * 0.18)),
          r2 = exp((-t * 0.65) / tau);
        for (let k = 1; k <= 7; k++) {
          const fk = f * k * (1 + 0.00035 * k * k);
          if (fk > 9000 || amp < 0.002) break;
          const env = 0.55 * e1 + 0.45 * e2;
          y += amp * env * sin(ikiPi * fk * t);
          if (k <= 2) y += amp * 0.5 * env * sin(ikiPi * fk * 1.0009 * t);
          amp *= parlak / (k * 0.35 + 0.65);
          e1 *= r1;
          e2 *= r2;
        }
        y *= 0.32;
        // Çekiç: kısa, boğuk vuruş.
        if (t < 0.02) {
          s.lp += 0.25 * (this.gurultu() - s.lp);
          y += s.lp * exp(-t / 0.004) * 0.25 * g;
        }
        y *= min(1, t / 0.0015);
        if (birakildi) {
          y *= exp(-tb / 0.28);
          if (tb > 1.4) s.aktif = false;
        }
        if (t > tau * 4 || (birakildi && tb > 1.4)) s.aktif = false;
        const fc = 1800 + 3200 * g;
        s.lp2 += (1 - exp(-ikiPi * fc * dt)) * (y - s.lp2);
        y = s.lp2;
        break;
      }
      case Calgi.epiyano: {
        const I = (0.6 + 1.6 * g) * exp(-t / 0.5) + 0.25;
        s.p0 += f * dt;
        if (s.p0 > 1) s.p0 -= 1;
        const mod = sin(ikiPi * s.p0);
        y = sin(ikiPi * s.p0 + I * mod) * exp(-t / 2.4);
        y += sin(ikiPi * f * 14 * t) * 0.05 * g * exp(-t / 0.04);
        y *= 0.45 * min(1, t / 0.002);
        y *= 1 + 0.12 * sin(ikiPi * 4.5 * t);
        if (birakildi) {
          y *= exp(-tb / 0.2);
          if (tb > 1) s.aktif = false;
        }
        if (t > 8) s.aktif = false;
        break;
      }
      case Calgi.pad: {
        const saw = (p: "p0" | "p1" | "p2", h: number) => {
          const inc = h * dt;
          s[p] += inc;
          if (s[p] >= 1) s[p] -= 1;
          const q = s[p];
          let v = 2 * q - 1;
          if (q < inc) {
            const x = q / inc;
            v -= x + x - x * x - 1;
          } else if (q > 1 - inc) {
            const x = (q - 1) / inc;
            v -= x * x + x + x + 1;
          }
          return v;
        };
        const sw = saw("p0", f * 0.996) + saw("p1", f) + saw("p2", f * 1.004);
        s.p3 += f * 0.5 * dt;
        if (s.p3 >= 1) s.p3 -= 1;
        const x = sw / 3 + 0.5 * sin(ikiPi * s.p3);
        const fc = 350 + 1400 * this.parlaklik * (0.85 + 0.15 * sin(ikiPi * 0.07 * t));
        const k = 2 * sin(Math.PI * min(fc, this.sr / 6) * dt);
        s.lp += k * s.bp;
        const hp = x - s.lp - 0.9 * s.bp;
        s.bp += k * hp;
        const atak = min(1, t / 2.2);
        let env = atak * atak * (3 - 2 * atak);
        if (birakildi) {
          env *= exp(-tb / 1.6);
          if (tb > 6) s.aktif = false;
        }
        y = s.lp * env * 0.22;
        break;
      }
      case Calgi.kalimba:
        y = sin(ikiPi * f * t) * exp(-t / 0.9) + 0.35 * sin(ikiPi * f * 5.95 * t) * exp(-t / 0.09) + 0.15 * sin(ikiPi * f * 3.02 * t) * exp(-t / 0.25);
        y *= 0.4 * min(1, t / 0.001);
        if (t > 4) s.aktif = false;
        break;
      case Calgi.bas: {
        s.p0 += f * dt;
        if (s.p0 >= 1) s.p0 -= 1;
        const x = sin(ikiPi * s.p0) + 0.22 * sin(2 * ikiPi * s.p0) + 0.06 * sin(3 * ikiPi * s.p0);
        let env = min(1, t / 0.012) * (0.7 + 0.3 * exp(-t / 0.25));
        if (birakildi) {
          env *= exp(-tb / 0.12);
          if (tb > 0.8) s.aktif = false;
        }
        s.lp += (1 - exp(-ikiPi * 700 * dt)) * (x - s.lp);
        y = s.lp * env * 0.55;
        break;
      }
      case Calgi.kick: {
        const ff = 44 + 70 * exp(-t / 0.035);
        s.p0 += ff * dt;
        y = sin(ikiPi * s.p0) * exp(-t / 0.28) * 0.7 * min(1, t / 0.002);
        if (t > 1) s.aktif = false;
        break;
      }
      case Calgi.firca: {
        const w = this.gurultu();
        const k = 2 * sin(Math.PI * 3500 * dt);
        s.lp += k * s.bp;
        const hp = w - s.lp - 1.2 * s.bp;
        s.bp += k * hp;
        const env = min(1, t / 0.012) * exp(-t / 0.09);
        y = s.bp * env * 0.16;
        if (t > 0.6) s.aktif = false;
        break;
      }
      case Calgi.hisirti: {
        const w = this.gurultu();
        s.lp += 0.35 * (w - s.lp);
        y = (w - s.lp) * exp(-t / 0.028) * 0.12 * min(1, t / 0.003);
        if (t > 0.3) s.aktif = false;
        break;
      }
      case Calgi.cin:
        y = sin(ikiPi * f * t) * exp(-t / 2.5) + 0.4 * sin(ikiPi * f * 2.76 * t) * exp(-t / 1.1) + 0.2 * sin(ikiPi * f * 5.4 * t) * exp(-t / 0.4);
        y *= 0.16 * min(1, t / 0.003);
        if (t > 7) s.aktif = false;
        break;
    }
    return y * g;
  }
}

/** Büyük salon yankısı: üstel sönen, yavaşça koyulaşan stereo gürültü (~3 sn). */
function salonYaniti(ctx: BaseAudioContext): AudioBuffer {
  const sure = 3.2,
    n = Math.floor(ctx.sampleRate * sure);
  const b = ctx.createBuffer(2, n, ctx.sampleRate);
  let tohum = 0x9e3779b9;
  const rnd = () => {
    tohum ^= tohum << 13;
    tohum >>>= 0;
    tohum ^= tohum >>> 17;
    tohum ^= tohum << 5;
    tohum >>>= 0;
    return (tohum / 4294967295) * 2 - 1;
  };
  for (let c = 0; c < 2; c++) {
    const d = b.getChannelData(c);
    let lp = 0;
    const onGecikme = Math.floor(ctx.sampleRate * 0.025);
    for (let i = onGecikme; i < n; i++) {
      const t = (i - onGecikme) / ctx.sampleRate;
      // Yüksek frekanslar daha çabuk söner: zamanla koyulaşan süzgeç.
      const k = 0.6 * exp(-t / 1.1) + 0.08;
      lp += k * (rnd() - lp);
      d[i] = lp * exp(-t / 0.75) * 0.5;
    }
  }
  return b;
}
