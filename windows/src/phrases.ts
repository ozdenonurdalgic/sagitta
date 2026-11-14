// Phrases.swift karşılığı. Hazır kalıplar: dinî ifadelerin doğru yazımı ve birkaç kısaltma.
// Yerelde uygulanır (token harcamaz), silinemez; Dinî paketle gelir.
import { kacir } from "./rules.ts";

export interface Kalip {
  pattern: string;
  to: string;
  shortcut: boolean;
}
export const kalipBasligi = (k: Kalip) => (k.shortcut ? `${k.pattern}  →  ${k.to}` : k.to);

export const items: Kalip[] = [
  { pattern: "selam[uüiı]n\\s+aleyk[uü]m", to: "selamün aleyküm", shortcut: false },
  { pattern: "aleyk[uü]m\\s*(?:es)?selam", to: "aleyküm selam", shortcut: false },
  { pattern: "in[sş]all?ah", to: "inşallah", shortcut: false },
  { pattern: "ma[sş]all?ah", to: "maşallah", shortcut: false },
  { pattern: "elhamd[uü]l[iı]ll?ah", to: "elhamdülillah", shortcut: false },
  { pattern: "s[uü]bhanall?ah", to: "sübhanallah", shortcut: false },
  { pattern: "esta[gğ]f[iıuü]r[uü]llah", to: "estağfurullah", shortcut: false },
  { pattern: "b[iı]smill?ah", to: "bismillah", shortcut: false },
  { pattern: "/sav", to: "sallallahu aleyhi ve sellem", shortcut: true },
  { pattern: "/ra", to: "radıyallahu anh", shortcut: true },
  { pattern: "/cc", to: "celle celâlühû", shortcut: true },
  { pattern: "/as", to: "aleyhisselam", shortcut: true },
];

const derli = items.map((it) => {
  const body = it.shortcut ? kacir(it.pattern) : it.pattern;
  return { re: new RegExp("(?<![\\p{L}\\p{N}])" + body + "(?![\\p{L}\\p{N}])", it.shortcut ? "gu" : "giu"), it };
});

const buyuk = (s: string) => s.toLocaleUpperCase("tr-TR");
const kucuk = (s: string) => s.toLocaleLowerCase("tr-TR");

/** Kalıpları uygular. İlk harfin büyüklüğü korunur (İnsallah → İnşallah). */
export function applyPhrases(s: string): string {
  let out = s;
  for (const { re, it } of derli) {
    out = out.replace(re, (found) => {
      let to = it.to;
      if (!it.shortcut && found.length > 0) {
        const f = found[0];
        const head = to.slice(0, 1),
          rest = to.slice(1);
        to = (f !== kucuk(f) && f === buyuk(f) ? buyuk(head) : kucuk(head)) + rest;
      }
      return to;
    });
  }
  return out;
}

export const promptSuffixTR =
  "\nŞapkalı kelimeleri anlama göre yaz: hâlâ (henüz) / hala (babanın kız kardeşi), kâr (kazanç) / kar, âlem, hikâye.";
export const promptSuffix = (dil: string) => (dil === "tr" ? promptSuffixTR : "");
