// Editörün CodeMirror tarafı (mac: YaziTextView + EditorController'ın biçim kısmı).
// - İleri mod: imleç görünmez, yalnızca sona yazılır; ⌫ not açar/kapatır; yapıştırma, geri alma yok.
// - Notlar ⟦…⟧ soluk lavanta italik, ⟦?⟧ daha küçük; bismillah satırı ortada, Arapça yazı tipiyle.
// - Claude'un düzeltmeleri: eski kelime söner, yenisi adaçayı renginde belirip mürekkebe döner.
import { defaultKeymap, history, historyKeymap, redo, undo } from "@codemirror/commands";
import { highlightSelectionMatches, search, searchKeymap } from "@codemirror/search";
import {
  Annotation,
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
import { isBismillahSatiri } from "./tema.ts";

/** Programın kendi değişiklikleri (Claude, notlar): İleri mod kilidine takılmaz. */
export const icDegisiklik = Annotation.define<boolean>();

/** Editörün dış dünyaya bağlantıları; denetleyici (denetci.ts) doldurur. */
export interface EditorKancalari {
  ileri(): boolean;
  hizliNot(): boolean;
  geriTusu(): void;
  engellendi(): void;
  degisti(): void;
}

let kanca: EditorKancalari = {
  ileri: () => false,
  hizliNot: () => true,
  geriTusu: () => {},
  engellendi: () => {},
  degisti: () => {},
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

const ileriTuslari = keymap.of([
  {
    key: "Backspace",
    run: (v) => {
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

function bicimle(state: EditorState): DecorationSet {
  const b = new RangeSetBuilder<Decoration>();
  const doc = state.doc;
  const ilk = doc.line(1);
  if (isBismillahSatiri(ilk.text)) b.add(ilk.from, ilk.from, bismillahDeco);
  const metin = doc.toString();
  if (!Notes.has(metin)) return b.finish();
  const n = Notes.scan(metin);
  const hizli = kanca.hizliNot();
  const hepsi = [...n.closed, ...(n.open ? [n.open] : [])];
  for (const r of hepsi) {
    if (r.len === 0) continue;
    const isaret = hizli && r !== n.open && Notes.kind(r, metin) === "marker";
    // Bismillah satırının dekorasyonu 0'da; aralıklar sırayla eklenir.
    b.add(r.loc, r.loc + r.len, isaret ? isaretDeco : notDeco);
  }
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
  sinif: "cm-sonen" | "cm-beliren";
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
      if (u.docChanged && u.transactions.some((t) => !t.annotation(icDegisiklik))) kanca.degisti();
    }
  },
);

/** Bütün yazıların durumlarında aynı eklenti dizisi kullanılır (setState için şart). */
export const eklentiler: Extension[] = [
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
