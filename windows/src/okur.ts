// Reading.swift karşılığı: İskelet (fn O), Okur Gözü (fn R), Sesli okuma (fn B), Yankı haritası,
// Kesikler defteri ve Okur Gözü'nde editörün sorusu (fn I). Saf mantık okuma.ts'te.
import { EditorSelection } from "@codemirror/state";
import type { EditorView } from "@codemirror/view";
import { Claude } from "./claude.ts";
import { Depo } from "./depo.ts";
import { type Aralik } from "./diff.ts";
import { DilAyar, L } from "./dil.ts";
import { boyaEkle, boyaTemizle, icIslem } from "./editor.ts";
import { kalici } from "./kalici.ts";
import * as Notes from "./notes.ts";
import * as O from "./okuma.ts";
import { acik, type Ozellik } from "./ozellikler.ts";
import { Ayar } from "./ayarlar.ts";
import { Yazi, yaziTipiBul } from "./tema.ts";
import { el } from "./ui/parcalar.ts";
import type { Denetci, Oturum } from "./denetci.ts";
import { bekle } from "./denetci.ts";

/** İskelet ve Kesikler için kaydırılabilir satırlı kart (mac: ListCard). */
export class ListeKarti {
  readonly kok = el("div", "kart liste-kart");
  private baslik = el("div", "liste-baslik");
  private satirlar = el("div", "liste-satirlar");
  isShown = false;
  onPick: (i: number) => void = () => {};

  constructor() {
    this.kok.append(this.baslik, this.satirlar);
    this.kok.addEventListener("mousedown", (e) => e.preventDefault()); // odak yazıda kalsın
  }

  show(baslik: string, satirlar: { text: string; detail?: string; bar?: number }[]) {
    this.baslik.textContent = baslik;
    this.satirlar.replaceChildren(
      ...satirlar.map((r, i) => {
        const s = el("button", "liste-satir");
        s.type = "button";
        if (r.detail) s.append(el("div", "liste-tarih", r.detail));
        s.append(el("div", "liste-metin", r.text));
        if (r.bar !== undefined) {
          const b = el("div", "liste-cubuk");
          b.style.width = `${Math.max(1.5, Math.min(1, r.bar) * 100)}%`;
          s.append(b);
        }
        s.addEventListener("click", () => this.onPick(i));
        return s;
      }),
    );
    this.satirlar.scrollTop = 0;
    this.isShown = true;
    this.kok.classList.add("gorunur");
  }

  hide() {
    if (!this.isShown) return;
    this.isShown = false;
    this.kok.classList.remove("gorunur");
  }
}

interface Okunan {
  range: Aralik;
  say: string;
  orig: string;
}

export class Okuma {
  // Okur Gözü
  reader = false;
  private ileriOnce = false;
  /** Açık notun ⟦ yeri ve yazılan son karakterin sonrası. */
  noteStart: number | null = null;
  noteEnd = 0;
  private echoes: Aralik[] = [];
  private modeToken = 0;
  private lastBlocked = 0;

  // Kartlar
  readonly list = new ListeKarti();
  listKind: "outline" | "cuts" | null = null;

  // Sesli okuma
  private queue: Okunan[] = [];
  private index = 0;
  speaking = false;
  private spoken: Aralik | null = null;
  private utterance: SpeechSynthesisUtterance | null = null;
  private voice: SpeechSynthesisVoice | null = null;
  private paused = false;

  constructor(private d: Denetci) {}

  kur() {
    this.d.sayfa.append(this.list.kok);
    Ayar.dinle((k) => {
      if (!k.startsWith("ozellik.")) return;
      const f = k.slice(8) as Ozellik;
      if (f === "iskelet" && !acik(f) && this.listKind === "outline") this.hideList();
      if (f === "kesikler" && !acik(f) && this.listKind === "cuts") this.hideList();
      if (f === "okurGozu" && !acik(f)) this.leaveReader();
      if (f === "sesliOkuma" && !acik(f)) this.stopSpeech();
      if (f === "yanki") acik(f) ? this.applyEchoes() : this.clearEchoes();
    });
    // Sesler geç yüklenir; ilk sesli okumada hazır olsun.
    if ("speechSynthesis" in window) speechSynthesis.getVoices();
  }

  private get view(): EditorView {
    return this.d.view;
  }
  private get status() {
    return this.d.status;
  }

  /** Editör kancaları için: Okur Gözü açıksa not aralığı. */
  okurDurumu(): { not: [number, number] | null } | undefined {
    if (!this.reader) return undefined;
    return { not: this.noteStart === null ? null : [this.noteStart, this.noteEnd] };
  }

  /** Her işlemde açık notun yerini kaydırır (Claude'un ve yazarın değişiklikleri). */
  esle(degisiklikler: { mapPos(p: number, assoc?: number): number }) {
    if (this.noteStart === null) return;
    this.noteStart = degisiklikler.mapPos(this.noteStart, 1);
    this.noteEnd = Math.max(this.noteStart + 1, degisiklikler.mapPos(this.noteEnd, 1));
  }

  hideList() {
    this.listKind = null;
    this.list.hide();
  }

  /** Esc: önce okuma kartı, sonra sesli okuma. */
  dismissReadingCard(): boolean {
    if (this.listKind) {
      this.hideList();
      return true;
    }
    if (this.speaking) {
      this.stopSpeech();
      this.status.show(L("sesli okuma durdu"));
      return true;
    }
    return false;
  }

  /** Yazı değişirken okuma hâllerinin hepsi kapanır. */
  leaveReadingModes() {
    this.stopSpeech();
    if (this.listKind) this.hideList();
    if (!this.reader) return;
    this.closeReaderNote();
    this.clearEchoes(false);
    this.reader = false;
    this.modeToken++;
    this.d.editorKap.classList.remove("okur");
    if (this.ileriOnce) {
      this.ileriOnce = false;
      this.d.toggleTypewriter(true);
    }
  }

  // MARK: - Yumuşak kaydırma ve geçici renk

  /** Aralığı görünür kılar: sütunun üst üçte birine doğru yavaşça kayar. */
  glide(r: Aralik, onlyIfHidden = false) {
    const v = this.view;
    const pos = Math.min(r.loc, v.state.doc.length);
    const blok = v.lineBlockAt(pos);
    const sc = v.scrollDOM;
    const ust = blok.top + v.documentTop - sc.getBoundingClientRect().top + sc.scrollTop;
    const gorunur = sc.clientHeight;
    if (onlyIfHidden && ust >= sc.scrollTop + 40 && ust + blok.height <= sc.scrollTop + gorunur - 60) return;
    sc.scrollTo({ top: Math.max(0, ust - gorunur * 0.3), behavior: "smooth" });
  }

  /** Bir aralığın zeminini adaçayı rengiyle yumuşakça boyar (CSS animasyonu). */
  tint(r: Aralik) {
    const v = this.view;
    if (r.loc + r.len > v.state.doc.length || r.len <= 0) return;
    v.dispatch({ effects: boyaEkle.of([{ from: r.loc, to: r.loc + r.len, sinif: "cm-okunan" }]) });
  }

  /** Vurguyu söndürerek kaldırır (aralığı bilinen tek vurgu için). */
  private sondur(r: Aralik) {
    const v = this.view;
    v.dispatch({ effects: boyaTemizle.of({ sinif: "cm-okunan" }) });
    if (r.loc + r.len > v.state.doc.length) return;
    v.dispatch({ effects: boyaEkle.of([{ from: r.loc, to: r.loc + r.len, sinif: "cm-okunan-son" }]) });
    setTimeout(() => v.dispatch({ effects: boyaTemizle.of({ sinif: "cm-okunan-son" }) }), 1500);
  }

  // MARK: - İskelet (fn O)

  toggleOutline() {
    if (!acik("iskelet")) return;
    if (this.listKind === "outline") return this.hideList();
    const text = this.view.state.doc.toString();
    const items = O.outline(text);
    if (items.length === 0) return this.status.show(L("iskelet için henüz paragraf yok"));
    const most = Math.max(1, ...items.map((i) => i.words));
    const total = items.reduce((a, i) => a + i.words, 0);
    this.d.card.hide();
    this.listKind = "outline";
    this.list.onPick = (i) => {
      const it = items[i];
      if (!it) return;
      this.hideList();
      const p = it.range;
      // İleri modda (ya da açık not varken) imleç yerinde kalır, yalnızca kayar.
      if (!this.d.typewriter && this.noteStart === null && p.loc + p.len <= this.view.state.doc.length) {
        this.view.dispatch({ selection: EditorSelection.cursor(p.loc) });
        this.view.focus();
      }
      this.glide(p);
      const first = O.sentences(this.view.state.doc.toString(), p)[0] ?? p;
      this.tint(first);
      setTimeout(() => this.sondur(first), 1400);
    };
    this.list.show(
      L("iskelet · %d paragraf · %d kelime", items.length, total),
      items.map((i) => ({ text: i.first, bar: i.words / most })),
    );
  }

  // MARK: - Okur Gözü (fn R)

  toggleReader() {
    if (!acik("okurGozu")) return;
    if (this.reader) this.leaveReader();
    else void this.enterReader();
  }

  /** Yazarın yazı tipine karşıt bir yazı tipi: tırnaklıya tırnaksız, tırnaksıza tırnaklı. */
  static karsitYazi(): string {
    const y = yaziTipiBul(Yazi.ad);
    return y?.kind === "serif" ? `"IBM Plex Sans", "Segoe UI", sans-serif` : `"Literata", Georgia, serif`;
  }

  async enterReader() {
    if (!this.d.current || this.reader) return;
    this.ileriOnce = this.d.typewriter;
    if (this.ileriOnce) this.d.toggleTypewriter(false); // İleri mod ile bir arada olmaz; çıkışta geri gelir
    this.reader = true;
    this.noteStart = null;
    const my = ++this.modeToken;
    this.status.show(L("okur gözü · tıkla, ⌫ ile not bırak"), null);
    const kap = this.d.editorKap;
    kap.classList.add("sonuk");
    await bekle(350);
    if (this.modeToken !== my) return;
    document.documentElement.style.setProperty("--okur-govde", Okuma.karsitYazi());
    kap.classList.add("okur");
    this.applyEchoes(false);
    kap.classList.remove("sonuk");
    this.view.focus();
  }

  leaveReader() {
    if (!this.reader) return;
    this.closeReaderNote();
    this.reader = false;
    const my = ++this.modeToken;
    this.clearEchoes();
    this.status.show(L("okur gözü kapandı"));
    if (this.ileriOnce) {
      this.ileriOnce = false;
      this.d.toggleTypewriter(true); // akışa dön
    }
    const kap = this.d.editorKap;
    kap.classList.add("sonuk");
    setTimeout(() => {
      if (this.modeToken !== my) return;
      kap.classList.remove("okur", "sonuk");
      this.view.focus();
    }, 350);
  }

  /** Okur Gözü'nde metne dokunma denemesi. */
  blocked() {
    if (Date.now() - this.lastBlocked < 3000) return;
    this.lastBlocked = Date.now();
    this.status.show(this.noteStart === null ? L("okur gözünde metin değişmez · ⌫ ile not bırak") : L("not açık · ⌫ ile kapat"));
  }

  /** ⌫: tıklanan yerde not açar ya da açık notu kapatır. */
  toggleReaderNote() {
    if (!this.d.current) return;
    if (this.noteStart !== null) return this.closeReaderNote();
    const v = this.view;
    const ns = v.state.doc.toString();
    const sel = v.state.selection.main;
    const korunan = this.d.korunanSon(ns);
    let loc = Math.min(ns.length, Math.max(korunan, sel.empty ? sel.from : sel.to));
    // Kapalı bir notun içindeyse onun arkasına.
    const icinde = Notes.scan(ns).closed.find((n) => n.loc < loc && loc < n.loc + n.len);
    if (icinde) loc = icinde.loc + icinde.len;
    const word = (i: number) => i >= 0 && i < ns.length && /[\p{L}\p{N}]/u.test(ns[i]);
    if (word(loc - 1) && word(loc)) {
      while (word(loc)) loc++; // kelimenin ortası: kelimenin sonuna
    } else if (word(loc) && loc > 0 && ns.charCodeAt(loc - 1) === 32) {
      // Kelime başı: not, önceki kelimenin hemen ardına.
      let i = loc;
      while (i > korunan && ns.charCodeAt(i - 1) === 32) i--;
      if (i > 0 && ns.charCodeAt(i - 1) !== 10) loc = i;
    }
    this.noteStart = loc;
    this.noteEnd = loc + 1;
    v.dispatch(icIslem({ changes: { from: loc, insert: Notes.open }, selection: EditorSelection.cursor(loc + 1) }));
    // icIslem eşlemesi ⟦'i de kaydırmasın: yerini yeniden ayarla.
    this.noteStart = loc;
    this.noteEnd = loc + 1;
    this.status.show(L("not: yaz, ⌫ ile kapat"), 4);
  }

  /** Açık notu yazıldığı yerde kapatır (boşsa ⟦ geri alınır). */
  closeReaderNote() {
    const n = this.noteStart;
    if (!this.reader || n === null || !this.d.current) return;
    this.noteStart = null;
    const v = this.view;
    const ns = v.state.doc.toString();
    if (n >= ns.length || ns[n] !== Notes.open) return;
    const end = Math.min(this.noteEnd, ns.length);
    const body = ns.slice(n + 1, end);
    if (!body.trim()) {
      v.dispatch(icIslem({ changes: { from: n, to: end }, selection: EditorSelection.cursor(n) }));
      this.status.show(L("okur gözü"));
    } else {
      v.dispatch(icIslem({ changes: { from: end, insert: Notes.close }, selection: EditorSelection.cursor(end + 1) }));
      this.status.show(L("not bırakıldı · fn S ile işlenir"));
    }
    this.d.scheduleSave(this.d.current);
    this.applyEchoes(false);
  }

  // MARK: - Editörün sorusu (Okur Gözü'nde fn I)

  async askEditor(s: Oturum) {
    const ns = this.d.metin(s);
    let body = O.stripNotes(ns.slice(this.d.korunanSon(ns))).trim();
    if (!body) return this.status.show(L("okunacak bir şey yok henüz"));
    if (body.length > 16000) body = body.slice(0, 16000);
    this.hideList();
    const eski = this.d.onbellektenIlham(s, "editor", body);
    if (eski) {
      this.d.card.show(eski);
      return this.status.show(L("metin pek değişmedi, editörün son sözü"));
    }
    await this.d.flushSave(s);
    this.d.card.showThinking(L("editör okuyor…"));
    try {
      const r = await Claude.run("opus", Claude.editorPrompt(), `YAZI:\n${body}`);
      Claude.logUsage("editor", r);
      const text = r.text.trim();
      Depo.log({ yazi: s.ad, editor: text }, "ilhamlar.jsonl");
      this.d.ilhamiHatirla(s, "editor", body, text);
      this.d.card.show(text);
    } catch (e) {
      console.warn("Sagitta: editörün sorusu başarısız", e);
      this.d.card.show(L("Şu an editöre ulaşamadım. Birazdan yeniden dene."));
    }
  }

  // MARK: - Yankı haritası (Okur Gözü'nde)

  applyEchoes(fade = true) {
    if (!this.reader || !acik("yanki")) return;
    this.clearEchoes(false);
    const ranges = O.echoes(this.view.state.doc.toString());
    this.echoes = ranges;
    if (!ranges.length) return;
    this.view.dispatch({
      effects: boyaEkle.of(ranges.map((r) => ({ from: r.loc, to: r.loc + r.len, sinif: fade ? "cm-yanki" : "cm-yanki cm-hemen" }))),
    });
  }

  clearEchoes(fade = true) {
    if (!this.echoes.length) return;
    const ranges = this.echoes;
    this.echoes = [];
    const v = this.view;
    v.dispatch({ effects: [boyaTemizle.of({ sinif: "cm-yanki" }), boyaTemizle.of({ sinif: "cm-yanki cm-hemen" })] });
    if (!fade) return;
    const len = v.state.doc.length;
    v.dispatch({ effects: boyaEkle.of(ranges.filter((r) => r.loc + r.len <= len).map((r) => ({ from: r.loc, to: r.loc + r.len, sinif: "cm-yanki-son" }))) });
    setTimeout(() => {
      if (!this.echoes.length) v.dispatch({ effects: boyaTemizle.of({ sinif: "cm-yanki-son" }) });
    }, 900);
  }

  // MARK: - Sesli okuma (fn B)

  /** Yazı dilindeki cihaz içi seslerin en iyisi. Çevrim içi sesler (metni Microsoft'a gönderir) kullanılmaz.
   * Azerbaycanca ses yoksa en yakın dil olarak Türkçe. */
  static yaziSesi(): SpeechSynthesisVoice | null {
    if (!("speechSynthesis" in window)) return null;
    const diller = DilAyar.yazi === "tr" ? ["tr"] : DilAyar.yazi === "en" ? ["en"] : ["az", "tr"];
    const hepsi = speechSynthesis.getVoices().filter((v) => v.localService);
    for (const d of diller) {
      const v = hepsi.filter((x) => x.lang.toLowerCase().startsWith(d));
      if (v.length) return v.find((x) => /natural|neural/i.test(x.name)) ?? v.find((x) => x.default) ?? v[0];
    }
    return null;
  }

  toggleSpeech() {
    if (!acik("sesliOkuma")) return;
    if (this.speaking) {
      this.stopSpeech();
      return this.status.show(L("sesli okuma durdu"));
    }
    const voice = Okuma.yaziSesi();
    if (!voice) return this.status.show(L("Yazı dilinde ses yok: Windows Ayarlar → Saat ve dil → Konuşma → Ses ekle"), 6);
    const text = this.view.state.doc.toString();
    let end = text.length;
    while (end > 0 && O.isSpace(text.charCodeAt(end - 1))) end--;
    let from = this.view.state.selection.main.from;
    if (this.d.typewriter || from >= end) from = 0;
    let q = O.speechQueue(text, from);
    if (!q.length) q = O.speechQueue(text, 0);
    if (!q.length) return this.status.show(L("okunacak bir şey yok"));
    this.startSpeech(
      q.map(([r, say]) => ({ range: r, say, orig: text.slice(r.loc, r.loc + r.len) })),
      voice,
    );
    this.status.show(L("sesli okuma · boşluk duraklatır"), 4);
  }

  private startSpeech(q: Okunan[], v: SpeechSynthesisVoice) {
    this.stopSpeech();
    this.queue = q;
    this.index = 0;
    this.voice = v;
    this.speaking = true;
    this.paused = false;
    this.speakNext();
  }

  private speakNext() {
    if (!this.speaking) return;
    const ns = this.view.state.doc.toString();
    // Metin o arada değiştiyse cümleyi yakınında yeniden bul; bulunamazsa atla.
    while (this.index < this.queue.length) {
      const it = this.queue[this.index];
      if (it.range.loc + it.range.len <= ns.length && ns.slice(it.range.loc, it.range.loc + it.range.len) === it.orig) break;
      const lo = Math.max(0, it.range.loc - 3000);
      const f = ns.slice(lo, Math.min(ns.length, it.range.loc + 3000 + it.orig.length)).indexOf(it.orig);
      if (f >= 0) {
        const dlt = lo + f - it.range.loc;
        for (let j = this.index; j < this.queue.length; j++) this.queue[j].range = { ...this.queue[j].range, loc: this.queue[j].range.loc + dlt };
        break;
      }
      this.index++;
    }
    if (this.index >= this.queue.length) return this.finishSpeech();
    const it = this.queue[this.index];
    const u = new SpeechSynthesisUtterance(it.say);
    if (this.voice) {
      u.voice = this.voice;
      u.lang = this.voice.lang;
    }
    u.rate = 0.96;
    u.onend = () => {
      if (!this.speaking || u !== this.utterance) return;
      this.index++;
      setTimeout(() => this.speakNext(), 120);
    };
    u.onerror = u.onend;
    this.utterance = u;
    if (this.spoken) this.sondur(this.spoken);
    this.spoken = it.range;
    this.tint(it.range);
    this.glide(it.range, true);
    speechSynthesis.speak(u);
  }

  private finishSpeech() {
    if (!this.speaking) return;
    this.speaking = false;
    if (this.spoken) this.sondur(this.spoken);
    this.spoken = null;
    this.utterance = null;
    this.status.show(L("sesli okuma bitti"));
  }

  stopSpeech() {
    if (!this.speaking) return;
    this.speaking = false;
    this.utterance = null;
    speechSynthesis.cancel();
    if (this.spoken) this.sondur(this.spoken);
    this.spoken = null;
  }

  /** Boşluk: okuma sürerken duraklat / devam ettir. */
  pauseSpeech(): boolean {
    if (!this.speaking) return false;
    if (this.paused) {
      speechSynthesis.resume();
      this.paused = false;
      this.status.show(L("devam"));
    } else {
      speechSynthesis.pause();
      this.paused = true;
      this.status.show(L("duraklatıldı · boşluk devam ettirir"), null);
    }
    return true;
  }

  // MARK: - Kesikler defteri

  private cutsAd(s: Oturum) {
    return "kesikler/" + s.ad.replace(/\.txt$/i, "") + ".txt";
  }

  /** Yazarın 80 karakterden uzun sildiği ya da değiştirdiği parça sessizce saklanır. */
  keepCut(cut: string) {
    const s = this.d.current;
    if (!acik("kesikler") || !s || cut.trim().length < 80) return;
    void kalici.ekle(this.cutsAd(s), O.cutEntry(cut, new Date()));
  }

  async showCuts() {
    const s = this.d.current;
    if (!acik("kesikler") || !s) return;
    if (this.listKind === "cuts") return this.hideList();
    const cuts = O.parseCuts((await kalici.oku(this.cutsAd(s))) ?? "");
    if (!cuts.length) return this.status.show(L("bu yazıdan henüz kesik yok"));
    this.d.card.hide();
    this.listKind = "cuts";
    this.list.onPick = (i) => {
      const c = cuts[i];
      if (!c) return;
      void navigator.clipboard?.writeText(c[1]);
      this.status.show(L("kesik panoya kopyalandı"));
    };
    this.list.show(
      L("kesikler defteri · tıklayınca panoya kopyalanır"),
      cuts.map(([tarih, t]) => {
        let m = t.replace(/\n/g, " ¶ ");
        if ([...m].length > 220) m = [...m].slice(0, 219).join("") + "…";
        return { text: m, detail: tarih };
      }),
    );
  }
}

