// EditorController (Editor.swift + EditorExtras.swift) karşılığı: açık yazılar, kaydetme,
// İleri mod, notlar, düzeltme turu, ilham, Claude'un son düzeltmesini geri alma, çıkış.
import { EditorSelection, type EditorState } from "@codemirror/state";
import type { EditorView } from "@codemirror/view";
import { Claude, ClaudeHatasi } from "./claude.ts";
import { Depo } from "./depo.ts";
import * as Diff from "./diff.ts";
import { type Aralik, type Change, son } from "./diff.ts";
import { DilAyar, L } from "./dil.ts";
import { boyaEkle, boyaTemizle, durumYarat, editorYarat, icIslem, kancalariKur, yenidenBicimle } from "./editor.ts";
import { Ayar } from "./ayarlar.ts";
import { kalici } from "./kalici.ts";
import * as Notes from "./notes.ts";
import { acik, paketAcik } from "./ozellikler.ts";
import { applyPhrases, promptSuffix as kalipEki } from "./phrases.ts";
import { Rules, ruleTitle } from "./rules.ts";
import { isBismillahSatiri } from "./tema.ts";
import { Baselines, Touch } from "./touch.ts";
import { baslik, DurumYazisi, el, IlhamKarti, KenarCubugu } from "./ui/parcalar.ts";
import { dosyaAdi, pencere } from "./yerel.ts";
import { Okuma } from "./okur.ts";
import { excludingTemmet, Rituel, sparingTemmet } from "./rituel.ts";
import { ZeminGorunumu } from "./zemin.ts";
import { DerinOkuma } from "./derin.ts";

type BatchKind = "duzeltme" | "not";

/** Açık bir yazı. Görünürken metnin aslı editördedir; arka plandayken `state`te. */
export class Oturum {
  state: EditorState;
  private _baseline: string;
  busy = false;
  lastBatch: Change[] = [];
  lastBatchKind: BatchKind = "duzeltme";
  rejectedOnce = false;
  pendingSince: number | null = null;
  saveTimer: ReturnType<typeof setTimeout> | null = null;
  lastSaved: string;
  /** Açıldığı andaki metin (yarın satırı yalnızca bir şey yazıldıysa sorulur). */
  readonly acilisMetni: string;

  constructor(
    readonly yol: string,
    metin: string,
    baseline: string,
  ) {
    this.state = durumYarat(metin);
    this._baseline = baseline;
    this.lastSaved = metin;
    this.acilisMetni = metin;
  }

  get ad() {
    return dosyaAdi(this.yol);
  }

  /** Claude'un en son baktığı metin. Şimdiki metinle farkı = yeni yazılanlar. Diske de yazılır. */
  get baseline() {
    return this._baseline;
  }
  set baseline(v: string) {
    if (v === this._baseline) return;
    this._baseline = v;
    void Baselines.save(this.ad, v);
    this.pendingSince = null;
  }
}

/** Kontrol aralığı: 5 dakika. */
const ARALIK = 300_000;

export class Denetci {
  readonly kenar = new KenarCubugu();
  readonly status = new DurumYazisi();
  readonly card = new IlhamKarti();
  readonly sayfa = el("main", "sayfa");
  readonly editorKap = el("div", "editor-kap");
  view!: EditorView;
  sessions = new Map<string, Oturum>();
  current: Oturum | null = null;
  private shownYol: string | null = null;
  private zamanlayici: ReturnType<typeof setInterval> | null = null;
  ayarlariAc: () => void = () => {};
  readonly okuma = new Okuma(this);
  readonly rituel = new Rituel(this);
  zemin!: ZeminGorunumu;
  /** Derin okuma (fn 3, derin.ts). */
  derin!: DerinOkuma;
  private ilhamOnbellek: Record<string, { baglam: string; ilham: string }> = {};

  get typewriter(): boolean {
    return Ayar.bool("daktilo", true);
  }
  set typewriter(v: boolean) {
    Ayar.set("daktilo", v);
  }

  kur(kok: HTMLElement) {
    this.sayfa.append(this.editorKap, this.status.kok, this.card.kok);
    kok.append(this.kenar.kok, this.sayfa);
    this.view = editorYarat(this.editorKap);
    this.zemin = new ZeminGorunumu({ okur: () => this.okuma.reader, derin: () => this.derin?.acik ?? false, yazi: this.view.dom });
    this.sayfa.prepend(this.zemin.kok);
    this.derin = new DerinOkuma({
      kaynak: () => {
        const metin = this.view.state.doc.toString();
        return { metin, imlec: this.typewriter ? metin.length : this.view.state.selection.main.head };
      },
      surum: () => this.view.state.doc,
      okur: () => this.okuma.reader,
      kartAcik: () => this.card.isShown,
      kartiKapat: () => void this.dismissCard(),
      durum: (m) => this.status.show(m),
      yaziyaHazir: () => this.view.hasFocus && !this.view.composing,
    });
    this.editorKap.after(this.derin.kok);
    kancalariKur({
      ileri: () => this.typewriter,
      hizliNot: () => acik("hizliNot"),
      geriTusu: () => this.toggleNote(),
      engellendi: () => this.status.show(L("İleri modda yapıştırma yok, elle yaz · fn D serbest")),
      degisti: (delta) => {
        if (this.current) this.scheduleSave(this.current);
        this.card.dim();
        // Güncelleme bitince (CodeMirror güncelleme sırasında yeni işlem kabul etmez).
        queueMicrotask(() => this.rituel.textChanged(delta));
      },
      temmet: () => acik("temmet"),
      okur: () => this.okuma.okurDurumu(),
      okurGeri: () => this.okuma.toggleReaderNote(),
      okurEngellendi: () => this.okuma.blocked(),
      kesik: (m) => this.okuma.keepCut(m),
      esle: (ch) => this.okuma.esle(ch),
    });
    this.okuma.kur();
    void this.rituel.kur();
    this.ileriSinifi();
    this.kenar.onSelect = (yol) => void this.switchTo(yol);
    // Bir pencere (ayarlar, sihirbaz) kapanınca yazıya dönülsün.
    document.addEventListener("sagitta-pencere-kapandi", () => this.view.focus());
    Ayar.dinle((k) => {
      if (k === "ozellik.hizliNot") this.yenidenBicimle();
    });
    void kalici.oku("ilham_onbellek.json").then((s) => {
      try {
        if (s) this.ilhamOnbellek = JSON.parse(s);
      } catch {
        /* bozuksa boş başla */
      }
    });
  }

  yenidenBicimle() {
    this.view.dispatch({ effects: yenidenBicimle.of(null) });
  }

  // MARK: - Yazılar

  async openInitial() {
    const list = await Depo.list();
    const yol = list[0]?.yol ?? (await Depo.yeniYazi());
    await this.show(await this.session(yol));
    await this.kenariYenile();
    this.zamanlayici = setInterval(() => this.periodicCheck(), ARALIK);
    void this.rituel.startThreshold();
  }

  async session(yol: string): Promise<Oturum> {
    const var_ = this.sessions.get(yol);
    if (var_) return var_;
    const metin = await Depo.oku(yol);
    const ad = dosyaAdi(yol);
    let b = await Baselines.load(ad);
    if (b === null) {
      b = metin;
      void Baselines.save(ad, metin);
    }
    const s = new Oturum(yol, metin, b.replace(/\r\n?/g, "\n"));
    this.sessions.set(yol, s);
    return s;
  }

  metin(s: Oturum): string {
    return s === this.current ? this.view.state.doc.toString() : s.state.doc.toString();
  }

  /** Değişiklikleri (başlangıç metnindeki aralıklarla) uygular; görünür yazıda editöre, değilse durumuna. */
  private degistir(s: Oturum, plan: [Aralik, Change][]) {
    const changes = plan.map(([r, c]) => ({ from: r.loc, to: son(r), insert: c.to }));
    if (s === this.current) this.view.dispatch(icIslem({ changes }));
    else s.state = s.state.update(icIslem({ changes })).state;
  }

  async show(s: Oturum) {
    this.shownYol = s.yol;
    this.card.hide();
    if (this.current && this.current !== s) {
      this.okuma.leaveReadingModes();
      this.rituel.endThreshold();
    }
    const swap = () => {
      if (this.current) this.current.state = this.view.state;
      this.view.setState(s.state);
      this.current = s;
      if (this.typewriter) this.imleciSonaKoy();
      this.rituel.refreshYaprak();
      this.view.focus();
    };
    if (!this.current) {
      swap();
      return;
    }
    // Yazı değişirken metin yavaşça söner ve yenisi belirir.
    this.editorKap.classList.add("sonuk");
    await bekle(300);
    swap();
    this.editorKap.classList.remove("sonuk");
  }

  async switchTo(yol: string) {
    if (yol === (this.shownYol ?? this.current?.yol)) return;
    const old = this.current;
    if (old) {
      await this.flushSave(old);
      void this.check(old, { includeTail: true });
    }
    this.kenar.sec(yol);
    await this.show(await this.session(yol));
  }

  async newDocument() {
    if (this.current) {
      await this.flushSave(this.current);
      void this.check(this.current, { includeTail: true });
    }
    const yol = await Depo.yeniYazi();
    await this.show(await this.session(yol));
    await this.kenariYenile();
    Depo.commit();
  }

  imleciSonaKoy() {
    const n = this.view.state.doc.length;
    this.view.dispatch(icIslem({ selection: EditorSelection.cursor(n), scrollIntoView: true }));
  }

  async kenariYenile() {
    const list = await Depo.list();
    const basliklar = new Map<string, string>();
    for (const s of this.sessions.values()) basliklar.set(s.yol, baslik(this.metin(s).slice(0, 1200)));
    this.kenar.doldur(list, this.current?.yol ?? null, basliklar, (yol) => this.rituel.bitti(dosyaAdi(yol)));
  }

  scheduleSave(s: Oturum) {
    if (s.saveTimer) clearTimeout(s.saveTimer);
    s.saveTimer = setTimeout(async () => {
      s.saveTimer = null;
      if (await this.save(s)) void this.kenariYenile();
    }, 1200);
  }

  async flushSave(s: Oturum) {
    if (s.saveTimer) clearTimeout(s.saveTimer);
    s.saveTimer = null;
    if (await this.save(s)) void this.kenariYenile();
  }

  /** Değiştiyse diske yazar; yazdıysa true. */
  async save(s: Oturum): Promise<boolean> {
    const text = this.metin(s);
    if (text === s.lastSaved) return false;
    s.lastSaved = text;
    try {
      await Depo.yaz(s.yol, text);
    } catch (e) {
      s.lastSaved = "";
      this.status.show(L("Kaydedilemedi: %@", String(e)), 6);
      return false;
    }
    return true;
  }

  // MARK: - Bismillah satırı

  /** Bismillah paragrafının bittiği yer (Claude oraya hiç dokunmaz). */
  static protectedEnd(ns: string): number {
    if (!ns.length) return 0;
    const p = Diff.paragraphRange(ns, 0);
    return isBismillahSatiri(ns.slice(p.loc, son(p))) ? son(p) : 0;
  }

  korunanSon(ns: string) {
    return Denetci.protectedEnd(ns);
  }

  // MARK: - İleri mod (fn D)

  private ileriSinifi() {
    this.editorKap.classList.toggle("ileri", this.typewriter);
  }

  /** fn D. `hedef` verilirse o hâle geçer (Okur Gözü giriş/çıkışı). */
  toggleTypewriter(hedef?: boolean) {
    if (hedef === undefined && this.okuma.reader) this.okuma.leaveReader();
    if (hedef !== undefined && hedef === this.typewriter) return;
    this.typewriter = !this.typewriter;
    this.ileriSinifi();
    if (this.typewriter) {
      this.imleciSonaKoy();
      this.status.show(L("İleri mod: yalnızca ileri · ⌫ not açar, ⌫ kapatır"), 4);
    } else {
      const s = this.current;
      if (s && Notes.scan(this.metin(s)).open) this.appendMarker(Notes.close, s);
      this.status.show(L("serbest mod · fn D ile akışa dön"));
    }
    this.view.focus();
  }

  /** ⌫: not aç ya da kapat. */
  toggleNote() {
    const s = this.current;
    if (!s) return;
    const ns = this.metin(s);
    this.appendMarker(Notes.isOpen(ns, ns.length) ? Notes.close : Notes.open, s);
  }

  appendMarker(m: string, s: Oturum) {
    const n = s === this.current ? this.view.state.doc.length : s.state.doc.length;
    if (s === this.current) {
      this.view.dispatch(icIslem({ changes: { from: n, insert: m }, selection: EditorSelection.cursor(n + m.length), scrollIntoView: true }));
    } else {
      s.state = s.state.update(icIslem({ changes: { from: n, insert: m } })).state;
    }
    this.scheduleSave(s);
  }

  // MARK: - Düzeltme (git gibi: son bakılan hâl ile şimdiki arasındaki fark)

  periodicCheck() {
    for (const s of this.sessions.values()) {
      const t = this.metin(s);
      if (t === s.baseline && !Notes.has(t)) continue;
      if (acik("turEsigi") && !this.roundDue(s)) continue;
      void this.check(s, { includeTail: false });
    }
  }

  /** Akıllı tur açıksa: bu yazı için periyodik tur zamanı geldi mi? */
  roundDue(s: Oturum): boolean {
    const text = this.metin(s);
    if (text === s.baseline) {
      s.pendingSince = null;
      return true;
    }
    if (Notes.blocking(text, acik("hizliNot"))) return true;
    const since = s.pendingSince ?? Date.now();
    s.pendingSince = since;
    return Diff.roundDue(s.baseline, text, Denetci.protectedEnd(text), (Date.now() - since) / 1000);
  }

  /** fn S */
  async checkNow() {
    const s = this.current;
    if (!s) return;
    await this.flushSave(s);
    const t = this.metin(s);
    if (t === s.baseline && !Notes.blocking(t, acik("hizliNot"))) {
      this.status.show(L("her şey yerli yerinde"));
      Depo.commit();
      return;
    }
    await this.check(s, { includeTail: true, manual: true });
  }

  /** Bir düzeltme turu. Bitince (Claude'a ulaşılamasa da) döner. */
  async check(s: Oturum, o: { includeTail: boolean; manual?: boolean; notesHandled?: boolean; quickHandled?: boolean }): Promise<void> {
    if (s.busy) return;
    const { includeTail, manual = false } = o;
    // Okur Gözü'nde açık not: periyodik tur bekler, fn S/çıkış onu yerinde kapatır.
    if (this.okuma.reader && s === this.current && this.okuma.noteStart !== null) {
      if (!includeTail) return;
      this.okuma.closeReaderNote();
    }
    // Önce notlar: açık not varsa yazar hâlâ yazıyordur (elle ya da çıkışta kapatılır).
    if (Notes.scan(this.metin(s)).open) {
      if (!includeTail) return;
      this.appendMarker(Notes.close, s);
    }
    const quick = acik("hizliNot");
    // Hızlı notlar (⟦x⟧ ⟦xx⟧ ⟦p⟧) Claude'a gitmeden burada uygulanır.
    if (quick && !o.quickHandled && (await this.applyQuickNotes(s))) {
      return this.check(s, { ...o, quickHandled: true });
    }
    if (Notes.blocking(this.metin(s), quick)) {
      // Notlar işlenemediyse düzeltmeye gönderme; sonraki tura kalsın.
      if (o.notesHandled) {
        if (s === this.current) this.status.hide();
        return;
      }
      if (!(await this.processNotes(s))) return;
      return this.check(s, { ...o, notesHandled: true });
    }
    const text = this.metin(s);
    if (text === s.baseline) return;
    const ns = text;
    const protect = Denetci.protectedEnd(ns);
    const oldBase = s.baseline;
    const r = Diff.region(oldBase, ns, includeTail, protect);
    if (!r) {
      s.baseline = text;
      return;
    }
    let [reg, tail] = r;
    if (reg.len === 0) {
      if (tail === null) s.baseline = text;
      if (manual) this.status.show(L("her şey yerli yerinde"));
      return;
    }
    // Çok uzun bölge bir cümle sonunda kesilir; kalanı sonraki tura bekler.
    let clipped = reg.len > 12000;
    reg = Diff.clip(reg, ns, 12000);
    // Temmet satırına Claude dokunmaz; ondan sonrası bekleyen kalır.
    const beforeTemmet = son(reg);
    reg = excludingTemmet(reg, ns);
    if (son(reg) < beforeTemmet) clipped = true;
    if (quick) {
      // ⟦?⟧ içindeki "?" cümle sonu sayılmasın: işaret bölünmesin.
      reg = Notes.expand(reg, ns);
      if (tail !== null) tail = Math.max(tail, son(reg));
    }

    const original = ns.slice(reg.loc, son(reg));
    const ctxStart = Math.max(protect, reg.loc - 400);
    let context = ns.slice(ctxStart, reg.loc);
    const preStart = Math.max(0, reg.loc - 40);
    const pre = ns.slice(preStart, reg.loc);
    const post = ns.slice(son(reg), son(reg) + Math.min(40, ns.length - son(reg)));
    // Yazarın değiştirme kuralları (/bs → …) yerelde uygulanır; Claude düzeltilmiş hâli görür.
    const kaliplar = paketAcik("dini") && DilAyar.yazi === "tr";
    let prepared = Rules.apply(original);
    if (kaliplar) prepared = applyPhrases(prepared);
    // ⟦?⟧ işaretleri Claude'a gitmez; dönüşte yerlerine konur.
    const [sendText, marks] = quick ? Notes.strip(prepared) : [prepared, [] as [number, string][]];
    if (quick) context = Notes.strip(context)[0];
    const input = `BAĞLAM:\n${context || "(yok)"}\n\nMETİN:\n${sendText}`;
    const system = Claude.correctionPrompt() + Rules.promptSuffix + kalipEki(DilAyar.yazi);

    /** Yanıtı (ya da reddedildiyse hazırlanmış metni) uygular, "son bakılan hâl"i ilerletir. */
    const finish = async (reply: string, rejected: boolean) => {
      let corrected = reply;
      if (kaliplar) corrected = applyPhrases(corrected);
      corrected = Notes.reinsert(marks, sendText, corrected);
      let forward = sparingTemmet(Diff.changes(original, corrected, pre, post, preStart), text);
      // Alt+Z ile geri alınmış çiftler bir daha uygulanmaz.
      if (acik("dokunma")) forward = forward.filter((c) => !Touch.contains(c.from, c.to));
      const [fixed, applied] = Diff.applyReporting(forward, text);
      const delta = applied.reduce((a, c) => a + c.to.length - c.from.length, 0);
      if (rejected && !s.rejectedOnce) {
        // Şüpheli yanıt: bölge bakılmamış sayılır, bir sonraki turda bir kez daha denenir.
        s.rejectedOnce = true;
      } else {
        s.rejectedOnce = false;
        if (clipped) {
          const cut = Math.max(0, Math.min(fixed.length, son(reg) + delta));
          const sfx = Diff.commonSuffix(oldBase, ns, ns.length - son(reg));
          s.baseline = fixed.slice(0, cut) + oldBase.slice(oldBase.length - sfx);
        } else if (tail !== null) {
          s.baseline = fixed.slice(0, Math.max(0, Math.min(fixed.length, tail + delta)));
        } else {
          s.baseline = fixed;
        }
      }
      if (forward.length === 0) {
        if (s === this.current) this.status.show(manual ? L("her şey yerli yerinde") : "", 1.5);
        Depo.commit();
        return;
      }
      const { inverse } = await this.applyChanges(forward, s);
      s.lastBatch = inverse;
      s.lastBatchKind = "duzeltme";
      await this.flushSave(s);
      Depo.commit();
      if (s === this.current) this.status.hide();
    };

    // Yalnızca ⟦?⟧ işaretinden ibaret bölge Claude'a gitmez.
    if (!sendText.trim()) return finish(sendText, false);

    s.busy = true;
    if (s === this.current) this.status.show(L("düzeltiliyor"), null);
    let reply: string | null = null;
    try {
      const r = await Claude.run("sonnet", system, input, "low");
      Claude.logUsage("duzeltme", r);
      reply = Denetci.clean(r.text);
    } catch (e) {
      console.warn("Sagitta: düzeltme başarısız", e);
      if (s === this.current) this.status.show(this.ulasilamadi(e), 4);
    } finally {
      s.busy = false;
    }
    if (reply === null) return;
    if (Denetci.plausible(sendText, reply)) await finish(reply, false);
    else {
      console.warn("Sagitta: şüpheli yanıt atlandı", reply.slice(0, 200));
      await finish(sendText, true); // kurallar yine de uygulansın
    }
  }

  private ulasilamadi(e: unknown) {
    return e instanceof ClaudeHatasi && e.tur === "bulunamadi" ? L("claude bulunamadı") : L("Claude'a ulaşılamadı, sonra denerim");
  }

  /** Hızlı notları (⟦x⟧ ⟦xx⟧ ⟦p⟧) Claude'a gitmeden uygular. İş yaptıysa true. */
  async applyQuickNotes(s: Oturum): Promise<boolean> {
    const text = this.metin(s);
    if (!Notes.has(text)) return false;
    const changes = Notes.quickChanges(text, Denetci.protectedEnd(text));
    if (changes.length === 0) return false;
    s.busy = true;
    const { inverse } = await this.applyChanges(changes, s, (c) => !c.from.includes(Notes.open));
    s.busy = false;
    // Alt+Z silinen kelimeyi geri getirsin, notu getirmesin.
    const undo = inverse.filter((c) => !c.to.includes(Notes.open));
    if (undo.length) {
      s.lastBatch = undo;
      s.lastBatchKind = "not";
    }
    await this.flushSave(s);
    return true;
  }

  /** Notları Claude'a gönderir, istenen değişiklikleri uygular, notları siler. Notlar işlendiyse true. */
  async processNotes(s: Oturum): Promise<boolean> {
    const ns = this.metin(s);
    const quick = acik("hizliNot");
    const closed = Notes.forClaude(ns, quick);
    if (closed.length === 0) return true;
    const first = closed[0],
      last = closed[closed.length - 1];
    const start = Math.max(Denetci.protectedEnd(ns), first.loc - 6000);
    let pencereMetni = ns.slice(start, son(last));
    if (quick) pencereMetni = Notes.strip(pencereMetni)[0];
    const sent = closed.map((r) => ns.slice(r.loc, son(r)));

    s.busy = true;
    if (s === this.current) this.status.show(L("notlar işleniyor"), null);
    let text: string;
    try {
      const r = await Claude.run("sonnet", Claude.notesPrompt(), `METİN:\n${pencereMetni}`, "low");
      Claude.logUsage("notlar", r);
      text = r.text;
    } catch (e) {
      console.warn("Sagitta: notlar işlenemedi", e);
      s.busy = false;
      if (s === this.current) this.status.show(L("Claude'a ulaşılamadı, notlar bekliyor"), 4);
      return false;
    }
    s.busy = false;
    const obj = Notes.json(text);
    const edits = Notes.parse(obj);
    const added = Rules.add(Rules.parse(obj));
    const simdi = this.metin(s);
    const changes = sparingTemmet(Notes.changes(edits, sent, simdi), simdi);
    if (changes.length === 0) return true;
    // Silinen notların tersi üretilmez; düzenlemelerin tersi doğru bağlamla kurulur.
    const { applied, inverse } = await this.applyChanges(changes, s, (c) => !c.from.includes(Notes.open));
    s.lastBatch = inverse.filter((c) => !c.to.includes(Notes.open));
    s.lastBatchKind = "not";
    const edited = applied.filter((c) => !c.from.includes(Notes.open));
    // Claude'un yazdığı yeni hâl zaten düzgün; düzeltme turu onu yeniden göndermesin.
    s.baseline = Diff.apply(edited, s.baseline);
    await this.flushSave(s);
    Depo.commit();
    if (s === this.current) {
      if (added.length) this.status.show(L("kural eklendi: %@", ruleTitle(added[0])), 4);
      else if (edits.length === 0) this.status.show(L("notu anlayamadım"), 3);
    }
    return true;
  }

  static clean(t: string): string {
    let s = t.trim();
    if (s.startsWith("```")) {
      s = s.split("\n").slice(1).join("\n");
      if (s.endsWith("```")) s = s.slice(0, -3);
      s = s.trim();
    }
    if (s.startsWith("METİN:")) s = s.slice(6).trim();
    return s;
  }

  /** Model metni yeniden yazmaya kalkarsa uygulama. Türkçe karakter ve büyük/küçük harf düzeltmeleri sayılmaz. */
  static plausible(a: string, b: string): boolean {
    const la = [...a].length,
      lb = [...b].length;
    if (la === 0 || lb === 0) return false;
    if (lb / la < 0.75 || lb / la > 1.33) return false;
    const fa = Denetci.fold(a),
      fb = Denetci.fold(b);
    const changed = Diff.hunks(fa, fb).reduce((t, h) => t + (h.o[1] - h.o[0]), 0);
    return changed <= Math.max(16, fa.length * 0.4);
  }

  static fold(s: string): string {
    return s
      .replace(/[ıİ]/g, "i")
      .replace(/[əƏ]/g, "e")
      .normalize("NFD")
      .replace(/[\u0300-\u036f]/g, "")
      .toLowerCase();
  }

  /** Değişiklikleri uygular. Görünen yazıda: önce eski kelime söner, sonra yenisi adaçayı
   * renginde belirip yavaşça mürekkebe döner. */
  async applyChanges(changes: Change[], s: Oturum, undoable?: (c: Change) => boolean): Promise<{ applied: Change[]; inverse: Change[] }> {
    const ters = (p: [Aralik, Change][], before: string) => (undoable ? Diff.inverseKeeping(p, before, undoable) : Diff.inverse(p, before));
    const visible = s === this.current && document.visibilityState === "visible";
    if (!visible) {
      const before = this.metin(s);
      const p = Diff.plan(changes, before, null);
      this.degistir(s, p);
      return { applied: p.map(([, c]) => c), inverse: ters(p, before) };
    }
    const imlec = (): Aralik => {
      const m = this.view.state.selection.main;
      return { loc: m.from, len: m.to - m.from };
    };
    const first = Diff.plan(changes, this.view.state.doc.toString(), imlec());
    if (first.length === 0) return { applied: [], inverse: [] };

    // 1) Eskiler söner.
    this.view.dispatch({ effects: boyaEkle.of(first.map(([r]) => ({ from: r.loc, to: son(r), sinif: "cm-sonen" as const }))) });
    await bekle(450);
    this.view.dispatch({ effects: boyaTemizle.of({ sinif: "cm-sonen" }) });
    if (s !== this.current) return this.applyChanges(changes, s, undoable); // bu arada başka yazıya geçildi
    // 2) Değiştir (bu arada metin kaydıysa yeniden konumlandır).
    const beforeText = this.view.state.doc.toString();
    const p = Diff.plan(changes, beforeText, imlec());
    this.degistir(s, p);
    // Yeni aralıklar (baştan sona, kaymayı hesaba katarak).
    let delta = 0;
    const taze: { from: number; to: number; sinif: "cm-beliren" }[] = [];
    for (let k = p.length - 1; k >= 0; k--) {
      const [r, c] = p[k];
      taze.push({ from: r.loc + delta, to: r.loc + delta + c.to.length, sinif: "cm-beliren" });
      delta += c.to.length - r.len;
    }
    // 3) Yeniler adaçayı renginde belirir, 4) sonra yavaşça mürekkebe döner (CSS animasyonu, 2,9 sn).
    this.view.dispatch({ effects: boyaEkle.of(taze) });
    this.derin?.duzeltildi(taze.map((t) => ({ loc: t.from, len: t.to - t.from })));
    setTimeout(() => this.view.dispatch({ effects: boyaTemizle.of({ sinif: "cm-beliren" }) }), 3000);
    return { applied: p.map(([, c]) => c), inverse: ters(p, beforeText) };
  }

  /** fn Z: Claude'un son düzeltme grubunu geri alır (normal Ctrl+Z'ye dokunmaz). */
  async undoClaude() {
    const s = this.current;
    if (!s) return;
    if (s.lastBatch.length === 0) {
      this.status.show(L("geri alınacak düzeltme yok"));
      return;
    }
    const batch = s.lastBatch,
      kind = s.lastBatchKind;
    s.lastBatch = [];
    const { applied } = await this.applyChanges(batch, s);
    // Dokunma sözlüğü: geri alınan "özgün → Claude'un hâli" çiftleri bir daha uygulanmaz.
    if (kind === "duzeltme" && acik("dokunma")) Touch.add(applied.map((c) => ({ from: c.to, to: c.from })));
    // Geri alınanı Claude bir daha düzeltmesin: "son bakılan hâl"e de işle.
    s.baseline = Diff.apply(applied, s.baseline);
    await this.flushSave(s);
    Depo.commit();
    this.status.show(applied.length === 0 ? L("metin değişmiş, geri alınamadı") : L("Claude'un son düzeltmesi geri alındı"));
  }

  // MARK: - İlham (fn I)

  async inspire() {
    const s = this.current;
    if (!s || this.card.isThinking) return;
    if (this.okuma.reader) return this.okuma.askEditor(s);
    await this.flushSave(s);
    Depo.commit("ilham istendi");
    const ns = this.view.state.doc.toString();
    const protect = Denetci.protectedEnd(ns);
    const cursor = Math.max(protect, Math.min(this.view.state.selection.main.from, ns.length));
    const bStart = Math.max(protect, cursor - 3000);
    const before = ns.slice(bStart, cursor);
    const after = ns.slice(cursor, cursor + Math.min(500, ns.length - cursor));
    const body = (before + after).trim();
    const input = body ? `YAZI (imlecin olduğu yer ‸ ile işaretli):\n${before}‸${after}` : Claude.emptyPageInput();
    const baglam = before + "‸" + after;

    const eski = this.onbellektenIlham(s, "ilham", baglam);
    if (eski) {
      this.card.show(eski);
      this.status.show(L("metin pek değişmedi, son ilham"));
      return;
    }
    this.card.showThinking();
    try {
      const r = await Claude.run("opus", Claude.inspirationPrompt(), input);
      Claude.logUsage("ilham", r);
      const text = r.text.trim();
      Depo.log({ yazi: s.ad, ilham: text }, "ilhamlar.jsonl");
      this.ilhamiHatirla(s, "ilham", baglam, text);
      this.card.show(text);
    } catch (e) {
      console.warn("Sagitta: ilham başarısız", e);
      this.card.show(L("Şu an periye ulaşamadım. Bir nefes al, birazdan yeniden dene."));
    }
  }

  /** İlham önbelleği: metin son ilhamdan beri 200 karakterden az değiştiyse son ilham. */
  onbellektenIlham(s: Oturum, tur: string, baglam: string): string | null {
    const e = this.ilhamOnbellek[tur + ":" + s.ad];
    if (!acik("ilhamOnbellek") || !e?.ilham || kabaFark(e.baglam, baglam) >= 200) return null;
    return e.ilham;
  }

  ilhamiHatirla(s: Oturum, tur: string, baglam: string, ilham: string) {
    if (!acik("ilhamOnbellek")) return;
    this.ilhamOnbellek[tur + ":" + s.ad] = { baglam, ilham };
    void kalici.yaz("ilham_onbellek.json", JSON.stringify(this.ilhamOnbellek));
  }

  dismissCard(): boolean {
    if (this.okuma.dismissReadingCard()) return true;
    if (!this.card.isShown) return false;
    this.card.hide();
    return true;
  }

  // MARK: - Tam ekran (fn T)

  async toggleFocusMode() {
    const tam = await pencere.tamEkran();
    document.documentElement.classList.toggle("tam-ekran", tam);
    this.view.focus();
  }

  // MARK: - Çıkış

  /** Uygulama kapanırken: her şeyi kaydet, son kontrolü yap, commit et (en fazla 25 sn). */
  async finishAll() {
    // Yarın için tek satır (açıksa): önce sorulur, sonra kapanış sürer.
    await this.rituel.askTomorrow();
    if (this.zamanlayici) clearInterval(this.zamanlayici);
    const isler: Promise<void>[] = [];
    for (const s of this.sessions.values()) {
      await this.flushSave(s);
      if (this.metin(s) !== s.baseline) isler.push(this.check(s, { includeTail: true }));
    }
    await Promise.race([Promise.allSettled(isler), bekle(25_000)]);
    for (const s of this.sessions.values()) await this.flushSave(s);
    Depo.commit();
    await Promise.race([Depo.bekle(), bekle(5000)]);
    await Ayar.kaydet();
  }
}

/** İki metin arasındaki kaba fark (ortak baş ve son dışında kalan). */
export function kabaFark(a: string, b: string): number {
  let p = 0;
  while (p < a.length && p < b.length && a.charCodeAt(p) === b.charCodeAt(p)) p++;
  let s = 0;
  while (s < a.length - p && s < b.length - p && a.charCodeAt(a.length - 1 - s) === b.charCodeAt(b.length - 1 - s)) s++;
  return Math.max(a.length, b.length) - p - s;
}

export const bekle = (ms: number) => new Promise<void>((r) => setTimeout(r, ms));
