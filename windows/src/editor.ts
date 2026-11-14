// Editörün CodeMirror tarafı (mac: YaziTextView + EditorController'ın biçim kısmı).
// - İleri mod: imleç görünmez, yalnızca sona yazılır; ⌫ not açar/kapatır; yapıştırma, geri alma yok.
// - Notlar ⟦…⟧ soluk lavanta italik, ⟦?⟧ daha küçük; bismillah satırı ortada, Arapça yazı tipiyle.
// - Claude'un düzeltmeleri: eski kelime söner, yenisi adaçayı renginde belirip mürekkebe döner.
import { defaultKeymap, history, historyKeymap, redo, undo } from "@codemirror/commands";
import { highlightSelectionMatches, search, searchKeymap } from "@codemirror/search";
import {
  Annotation,
  type ChangeDesc,
  EditorSelection,
  EditorState,
  type Extension,
  RangeSetBuilder,
  StateEffect,
  StateField,
  type TransactionSpec,
} from "@codemirror/state";
import { Decoration, type DecorationSet, EditorView, keymap, ViewPlugin, type ViewUpdate } from "@codemirror/view";
import * as Notes from "./notes.ts";
import { temmetAraligi } from "./takvim.ts";
import { isBismillahSatiri } from "./tema.ts";

/** Programın kendi değişiklikleri (Claude, notlar): İleri mod kilidine takılmaz. */
export const icDegisiklik = Annotation.define<boolean>();

/** Editörün dış dünyaya bağlantıları; denetleyici (denetci.ts) doldurur. */
export interface EditorKancalari {
  ileri(): boolean;
  hizliNot(): boolean;
  geriTusu(): void;
  engellendi(): void;
  /** Yazarın değişikliği; `delta`: eklenen − silinen karakter. */
  degisti(delta: number): void;
  /** Temmet (bitiş) satırı biçimlensin mi. */
  temmet(): boolean;
  /** Okur Gözü açıksa açık notun [⟦ konumu, son] aralığı (not yoksa null); kapalıysa undefined. */
  okur(): { not: [number, number] | null } | undefined;
  okurGeri(): void;
  okurEngellendi(): void;
  /** Yazarın sildiği uzun parça (kesikler defteri). */
  kesik(metin: string): void;
  /** Her belge değişikliğinde (iç değişiklikler dahil): konum tutanlar kaysın. */
  esle(ch: ChangeDesc): void;
}

let kanca: EditorKancalari = {
  ileri: () => false,
  hizliNot: () => true,
  geriTusu: () => {},
  engellendi: () => {},
  degisti: () => {},
  temmet: () => false,
  okur: () => undefined,
  okurGeri: () => {},
  okurEngellendi: () => {},
  kesik: () => {},
  esle: () => {},
};

export function kancalariKur(k: EditorKancalari) {
  kanca = k;
}

// MARK: - İleri mod

const ileriFiltresi = EditorState.transactionFilter.of((tr) => {
  if (!kanca.ileri() || tr.annotation(icDegisiklik)) return tr;
  const uzunluk = tr.startState.doc.length;
  if (tr.docChanged) {
    if (tr.isUserEvent("input.paste") || tr.isUserEvent("input.drop")) {
      setTimeout(() => kanca.engellendi(), 0);
      return [];
    }
    const birlesme = tr.isUserEvent("input.type.compose");
    let gecerli = true;
    tr.changes.iterChanges((fromA, toA, _fromB, _toB, metin) => {
      const s = metin.toString();
      if (s.includes(Notes.open) || s.includes(Notes.close)) gecerli = false;
      // Ölü tuşlar ve IME (â, î…) sondaki birleşmekte olan harfi değiştirebilir.
      if (birlesme ? toA !== uzunluk : fromA !== uzunluk || toA !== uzunluk) gecerli = false;
    });
    if (!gecerli) return [];
    return [tr, { selection: EditorSelection.cursor(tr.newDoc.length), scrollIntoView: true, sequential: true }];
  }
  if (tr.selection) {
    const son = tr.newDoc.length;
    const sel = tr.newSelection.main;
    if (sel.from !== son || sel.to !== son) return [tr, { selection: EditorSelection.cursor(son), sequential: true }];
  }
  return tr;
});

// MARK: - Okur Gözü: metin salt okunur; yalnızca açık notun içine yazılır.

const okurFiltresi = EditorState.transactionFilter.of((tr) => {
  const o = kanca.okur();
  if (!o || tr.annotation(icDegisiklik)) return tr;
  if (tr.docChanged) {
    const not = o.not;
    let gecerli = !!not && !tr.isUserEvent("input.paste") && !tr.isUserEvent("input.drop");
    if (not)
      tr.changes.iterChanges((fromA, toA, _fromB, _toB, metin) => {
        const s = metin.toString();
        if (fromA <= not[0] || toA > not[1] || s.includes(Notes.open) || s.includes(Notes.close)) gecerli = false;
      });
    if (!gecerli) {
      setTimeout(() => kanca.okurEngellendi(), 0);
      return [];
    }
    return tr;
  }
  if (tr.selection && o.not) {
    const [n, e] = o.not;
    const sel = tr.newSelection.main;
    if (!(sel.empty && sel.from > n && sel.from <= e)) return [tr, { selection: EditorSelection.cursor(e), sequential: true }];
  }
  return tr;
});

const ileriTuslari = keymap.of([
  {
    key: "Backspace",
    run: (v) => {
      if (kanca.okur() && !v.composing) {
        kanca.okurGeri();
        return true;
      }
      if (!kanca.ileri() || v.composing) return false;
      kanca.geriTusu();
      return true;
    },
  },
  { key: "Delete", run: () => kanca.ileri() },
  { key: "Mod-Backspace", run: () => kanca.ileri() },
  { key: "Mod-Delete", run: () => kanca.ileri() },
  { key: "Mod-z", run: (v) => (kanca.ileri() ? true : undo(v)) },
  { key: "Mod-y", run: (v) => (kanca.ileri() ? true : redo(v)) },
  { key: "Mod-Shift-z", run: (v) => (kanca.ileri() ? true : redo(v)) },
  { key: "Mod-x", run: () => kanca.ileri() },
]);

// MARK: - Biçim: notlar, işaretler, bismillah

const notDeco = Decoration.mark({ class: "cm-not" });
const isaretDeco = Decoration.mark({ class: "cm-isaret" });
const bismillahDeco = Decoration.line({ class: "cm-bismillah", attributes: { dir: "rtl" } });
const temmetDeco = Decoration.line({ class: "cm-temmet" });

function bicimle(state: EditorState): DecorationSet {
  const b = new RangeSetBuilder<Decoration>();
  const doc = state.doc;
  const ilk = doc.line(1);
  if (isBismillahSatiri(ilk.text)) b.add(ilk.from, ilk.from, bismillahDeco);
  const metin = doc.toString();
  const t = kanca.temmet() ? temmetAraligi(metin) : null;
  let temmetSatir = t ? doc.lineAt(t.loc) : null;
  if (!Notes.has(metin)) {
    if (temmetSatir && temmetSatir.from > 0) b.add(temmetSatir.from, temmetSatir.from, temmetDeco);
    return b.finish();
  }
  const n = Notes.scan(metin);
  const hizli = kanca.hizliNot();
  const hepsi = [...n.closed, ...(n.open ? [n.open] : [])];
  for (const r of hepsi) {
    if (r.len === 0) continue;
    const isaret = hizli && r !== n.open && Notes.kind(r, metin) === "marker";
    // Bismillah satırının dekorasyonu 0'da; aralıklar sırayla eklenir.
    if (temmetSatir && temmetSatir.from > 0 && temmetSatir.from <= r.loc) {
      b.add(temmetSatir.from, temmetSatir.from, temmetDeco);
      temmetSatir = null;
    }
    b.add(r.loc, r.loc + r.len, isaret ? isaretDeco : notDeco);
  }
  if (temmetSatir && temmetSatir.from > 0) b.add(temmetSatir.from, temmetSatir.from, temmetDeco);
  return b.finish();
}

const bicimAlani = StateField.define<DecorationSet>({
  create: bicimle,
  update: (d, tr) => (tr.docChanged || tr.reconfigured ? bicimle(tr.state) : d),
  provide: (f) => EditorView.decorations.from(f),
});

/** Ayar değişince (hızlı notlar açılıp kapanınca) biçimi yeniden kur. */
export const yenidenBicimle = StateEffect.define<null>();
const bicimYenileyici = StateField.define<number>({
  create: () => 0,
  update: (v, tr) => (tr.effects.some((e) => e.is(yenidenBicimle)) ? v + 1 : v),
});

// MARK: - Solma ve belirme (applyChanges'in görsel kısmı)

export interface Boya {
  from: number;
  to: number;
  /** cm-sonen, cm-beliren (düzeltme); cm-okunan, cm-okunan-son (vurgu); cm-yanki, cm-yanki-son (yankı). */
  sinif: string;
}
export const boyaEkle = StateEffect.define<Boya[]>({
  map: (bs, ch) => bs.map((b) => ({ ...b, from: ch.mapPos(b.from, 1), to: ch.mapPos(b.to, -1) })),
});
export const boyaTemizle = StateEffect.define<{ sinif: string } | null>();

const boyaAlani = StateField.define<DecorationSet>({
  create: () => Decoration.none,
  update(d, tr) {
    d = d.map(tr.changes);
    for (const e of tr.effects) {
      if (e.is(boyaEkle)) {
        const yeni = e.value
          .filter((b) => b.to > b.from)
          .sort((a, b) => a.from - b.from)
          .map((b) => Decoration.mark({ class: b.sinif }).range(b.from, b.to));
        d = d.update({ add: yeni, sort: true });
      } else if (e.is(boyaTemizle)) {
        const sinif = e.value?.sinif;
        d = sinif ? d.update({ filter: (_f, _t, v) => v.spec.class !== sinif }) : Decoration.none;
      }
    }
    return d;
  },
  provide: (f) => EditorView.decorations.from(f),
});

// MARK: - Kurulum

const degisimDinleyici = ViewPlugin.fromClass(
  class {
    update(u: ViewUpdate) {
      if (!u.docChanged) return;
      for (const t of u.transactions) if (t.docChanged) kanca.esle(t.changes);
      const kullanici = u.transactions.filter((t) => t.docChanged && !t.annotation(icDegisiklik));
      if (kullanici.length === 0) return;
      // Kesikler defteri: yazarın 80 karakterden uzun sildiği ya da değiştirdiği parça.
      let delta = 0;
      for (const t of kullanici) {
        t.changes.iterChanges((fromA, toA, fromB, toB) => {
          if (toA - fromA >= 80) kanca.kesik(t.startState.doc.sliceString(fromA, toA));
          delta += toB - fromB - (toA - fromA);
        });
      }
      kanca.degisti(delta);
    }
  },
);

/** Bütün yazıların durumlarında aynı eklenti dizisi kullanılır (setState için şart). */
export const eklentiler: Extension[] = [
  okurFiltresi,
  ileriFiltresi,
  ileriTuslari,
  history(),
  search({ top: true }),
  highlightSelectionMatches({ minSelectionLength: 3 }),
  keymap.of([...searchKeymap, ...historyKeymap.filter((k) => !/z|y/i.test(k.key ?? "")), ...defaultKeymap]),
  EditorView.lineWrapping,
  EditorView.perLineTextDirection.of(true),
  EditorView.contentAttributes.of({ spellcheck: "false", autocorrect: "off", autocapitalize: "off", "aria-label": "Yazı" }),
  bicimAlani,
  bicimYenileyici,
  boyaAlani,
  degisimDinleyici,
];

export function durumYarat(metin: string, imlec?: number): EditorState {
  const pos = Math.min(imlec ?? metin.length, metin.length);
  return EditorState.create({ doc: metin, selection: EditorSelection.cursor(pos), extensions: eklentiler });
}

export function editorYarat(ebeveyn: HTMLElement): EditorView {
  return new EditorView({ parent: ebeveyn, state: durumYarat("") });
}

/** İç değişiklik işlemi (Claude, not işaretleri): İleri mod kilidine takılmaz. */
export function icIslem(spec: TransactionSpec): TransactionSpec {
  return { ...spec, annotations: [icDegisiklik.of(true)] };
}
