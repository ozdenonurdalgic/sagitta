// Muzik.swift'teki Stil tablosu: bir ruh hâlinin armonisi, temposu ve canlı kodlayıcının paleti (mac ile aynı).
import type { Duygu } from "./duygu.ts";
import type { Palet } from "./uretici.ts";

export interface Stil {
  bpm: number;
  gam: number[];
  kokMidi: number;
  /** Ölçü başına akor kökü (gam derecesi). */
  ilerleyisler: number[][];
  /** Yağmur dokusu. */
  doku: number;
  palet: Palet;
}

const majör = [0, 2, 4, 5, 7, 9, 11];
const lidya = [0, 2, 4, 6, 7, 9, 11];
const eolya = [0, 2, 3, 5, 7, 8, 10];
const miksolidya = [0, 2, 4, 5, 7, 9, 10];
const frigya = [0, 1, 3, 5, 7, 8, 10];

export const stiller: Record<Duygu, Stil> = {
  // Sakin: lidya, keçeli piyano, geniş pad; yazdıkça arpej, bas ve fırça girer.
  sakin: {
    bpm: 66, gam: lidya, kokMidi: 53, ilerleyisler: [[0, 4, 5, 3], [0, 3, 4, 1], [0, 5, 3, 4], [0, 1, 0, 4]], doku: 0.12,
    palet: {
      ezgiSes: ["piyano"], ezgiOktav: 6, arpejSes: ["piyano", "kalimba"], arpejOktav: 5,
      padAkor: ["k7", "k9", "<k7 k9>"], padOktav: 5, bas: ["0 ~ ~ <~ 4>", "0 ~ ~ ~", "0 ~ 4 ~"],
      eslik: ['n "<~ [~ 7?]>" # s "cin" # octave 6 # gain 0.3 # pan 0.8 # delay 0.5  -- enerji 0-0.5'],
      ritim: [['s "~ br ~ br?" # gain 0.6 # pan 0.6  -- enerji 0.6', 's "br(3,8)" # gain 0.5  -- enerji 0.6']],
      ezgiDonusum: ["", "every 4 rev $ ", "sometimesBy 0.15 (ply 2) $ ", "every 3 (0.125 ~>) $ ", "rarely (|+ n 2) $ "],
    },
  },
  // Hüzünlü: eolya, yavaş, piyano ve yağmur; arada uzak bir çan.
  huzunlu: {
    bpm: 60, gam: eolya, kokMidi: 57, ilerleyisler: [[0, 5, 2, 6], [0, 3, 4, 0], [0, 5, 3, 4], [0, 6, 5, 4]], doku: 0.35,
    palet: {
      ezgiSes: ["piyano"], ezgiOktav: 5, ezgiLegato: 2.2, arpejSes: ["piyano"], arpejOktav: 4, arpejEnerji: 0.3,
      padAkor: ["k", "k7"], padOktav: 4, bas: ["0 ~ ~ ~", "0 ~ ~ -1"], basEnerji: 0.55,
      eslik: ['n "<~ ~ ~ 7?>" # s "cin" # octave 6 # gain 0.4 # pan 0.8 # delay 0.5', 'n "[~ k ~ ~]" # s "piyano" # octave 4 # gain 0.3 # legato 1.5 # pan 0.4  -- enerji 0.3'],
      ritim: [['s "~ ~ br ~" # gain 0.45  -- enerji 0.7']],
      ezgiDonusum: ["", "every 4 rev $ ", "sometimesBy 0.2 (0.125 ~>) $ ", "off 0.375 ((|+ n 7) . (# gain 0.25)) $ "],
    },
  },
  // Umutlu: majör, elektrik piyano akorları, kalimba ezgisi; hızlandıkça bas, hışırtı, kick.
  umutlu: {
    bpm: 78, gam: majör, kokMidi: 60, ilerleyisler: [[0, 4, 5, 3], [0, 3, 4, 4], [5, 3, 0, 4], [0, 5, 3, 4]], doku: 0.05,
    palet: {
      ezgiSes: ["kalimba", "epiyano"], ezgiOktav: 6, ezgiLegato: 1.5, arpejSes: ["epiyano", "kalimba"], arpejOktav: 5,
      padAkor: ["k", "k7"], padOktav: 4, bas: ["0 ~ 0 ~", "0 ~ ~ 4", "[0 ~] [~ 0] ~ 4"], basEnerji: 0.3,
      eslik: ['n "[k ~ ~ k] [~ k ~ ~]" # s "epiyano" # gain 0.38 # legato 1.4 # pan 0.4', 'n "~ k ~ k" # s "epiyano" # gain 0.36 # legato 0.9 # pan 0.35', 'n "k(3,8)" # s "epiyano" # gain 0.36 # legato 1.2 # pan 0.4'],
      ritim: [
        ['s "~ hh ~ hh" # gain 0.6 # pan 0.7  -- enerji 0.45', 's "hh*4?" # gain 0.5 # pan 0.7  -- enerji 0.45'],
        ['s "bd ~ ~ ~" # gain 0.55  -- enerji 0.65', 's "bd(3,8)" # gain 0.5  -- enerji 0.75'],
      ],
      ezgiDonusum: ["", "jux rev $ ", "sometimesBy 0.25 (ply 2) $ ", "off 0.25 ((|+ n 2) . (# gain 0.3)) $ ", "every 4 (0.25 ~>) $ "],
      oklidHh: true,
    },
  },
  // Coşkulu: miksolidya, daha hızlı, ritim önde.
  coskulu: {
    bpm: 92, gam: miksolidya, kokMidi: 62, ilerleyisler: [[0, 6, 3, 0], [0, 3, 6, 3], [0, 4, 6, 3]], doku: 0,
    palet: {
      ezgiSes: ["kalimba", "epiyano"], ezgiOktav: 6, ezgiLegato: 1, arpejSes: ["kalimba"], arpejOktav: 6, arpejEnerji: 0.2,
      padAkor: ["k"], padOktav: 4, bas: ["[0 ~ 0 4] [~ 0 ~ 4]", "0(3,8)", "[0 0] ~ 4 ~"], basEnerji: 0,
      eslik: ['n "[k ~ k ~] [~ k ~ k?]" # s "epiyano" # gain 0.36 # legato 0.9 # pan 0.35', 'n "k(5,8)" # s "epiyano" # gain 0.34 # legato 0.8 # pan 0.35'],
      ritim: [
        ['s "hh*8?0.8" # gain 0.5 # pan 0.7  -- enerji 0.25'],
        ['s "bd ~ [~ bd?] ~" # gain 0.55  -- enerji 0.4', 's "bd(3,8)" # gain 0.55  -- enerji 0.4'],
        ['s "~ br ~ br" # gain 0.5 # pan 0.35  -- enerji 0.55'],
      ],
      ezgiDonusum: ["", "jux rev $ ", "every 2 (fast 2) $ ", "sometimesBy 0.3 (ply 2) $ ", "iter 4 $ "],
      oklidHh: true,
    },
  },
  // Derin, gergin: frigya, alçak piyano, uzak çan, kalp atışı gibi kick.
  gergin: {
    bpm: 56, gam: frigya, kokMidi: 52, ilerleyisler: [[0, 1, 0, 6], [0, 1, 6, 5], [0, 6, 1, 0]], doku: 0.18,
    palet: {
      ezgiSes: ["piyano"], ezgiOktav: 4, ezgiLegato: 2.5, arpejSes: ["piyano"], arpejOktav: 5, arpejEnerji: 0.5,
      padAkor: ["k", "k4"], padOktav: 4, bas: ["0 ~ ~ ~", "0 ~ 1 ~"], basEnerji: 0.6,
      eslik: ['n "<~ 4 ~ ~>/2" # s "cin" # octave 6 # gain 0.35 # pan 0.2 # delay 0.5'],
      ritim: [['s "[bd bd?] ~ ~ ~" # gain 0.45  -- enerji 0.3', 's "bd ~ ~ [~ bd]" # gain 0.45  -- enerji 0.3']],
      ezgiDonusum: ["", "every 4 rev $ ", "chunk 4 (|+ n 1) $ ", "sometimesBy 0.2 (0.25 ~>) $ "],
    },
  },
};
