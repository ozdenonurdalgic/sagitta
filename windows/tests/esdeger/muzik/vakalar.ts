// Müzik eşdeğerlik girdileri.
import { stiller } from "../../../src/muzik/stil.ts";
const desen = ["0 2 4 ~", "0 [2 4] 7", "<0 3 5>", "<a <b c>>", "hh*4", "[a b c d]/2", "0!3 2", "[0, 4, 7]", "<a b>*2", "x?", "x?0.3",
  "x(3,8)", "x(5,8,2)", "bd(3,8,-1)", "a@3 b", "a _ _ b", "[a | b | c]", "[[ bozuk", "", "~ ~", "<~ [~ 7?]>", "[0 ~] [~ 0] ~ 4",
  "hh*8?0.8", "<~ 4 ~ ~>/2", "k7'2 k9", "[a b]!2 c@2", "<[0 1] [2 3]>/3", "a*0 b", "0 .5 -1.25 1e3", "ğüş ç*2"];
const tidal = [
  'd1 $ n "k7" # s "pad" # legato 1.15 # gain 0.55',
  'd2 $ every 4 rev $ sometimesBy 0.2 (ply 2) $ n "<[0 ~ 2 4] [4 ~ 2 0]>" # s "piyano" # legato 2  -- enerji 0',
  'd3 $ s "bd(3,8)" # gain 0.5  -- enerji 0.6\nd4 $ jux rev $ n "0 2 4" # s "kalimba"  -- enerji 0.2-0.7',
  'd1 $ off 0.375 ((|+ n 7) . (# gain 0.25)) $ n "0 2" # s "piyano"',
  'd1 $ stack [n "0 4" # s "pad", s "hh*4"]\nd2 $ cat [n "0", n "2 3"] # s "bas"\nd3 $ fastcat [n "0", n "1"]',
  'd1 $ whenmod 4 2 (fast 2) $ n "0 1 2" # s "epiyano"\nd2 $ chunk 4 (|+ n 1) $ n "0 1 2 3"\nd3 $ iter 4 $ n "0 1 2 3"',
  'd1 $ (0.25 ~>) $ n "0 1"\nd2 $ (1/8) <~ n "0 1"\nd3 $ n "0 1" + n "2"\nd4 $ n "0 1" |- n "<1 2>"',
  'd1 $ palindrome $ n "0 1 2"\nd2 $ degradeBy 0.5 $ s "hh*8"\nd3 $ degrade $ s "hh*8"\nd4 $ superimpose (fast 2) $ n "0 2"',
  'd1 $ slow 2 $ n "0 1 2 3"\nd2 $ hurry 2 $ n "0 1"\nd3 $ often (# gain 0.9) $ n "0*4"\nd4 $ rarely (ply 2) $ n "0 1"',
  'd1 $ n "0" # s "pad" # pan "0 1" # octave "<4 5>" # delay 0.3 # room 0.2\nd2 $ silence\nd3 $ id $ n (-0.25)',
  'hush\n-- yorum\nd1 $ bilinmeyen "0"\nd2 $ n "0" #\nbozuk satır\nd3 $ n "0 1"\n   # s "kalimba"\nd4 $ n "0" |< gain 0.3',
  'd5 $ n "0 2" # s "cin"  -- ENERJI 0.4\nd6 $ n "[0, 4]" # s "bas" -- enerji 0.9-0.2\nd7 $ fast "2" $ n "0"',
];
const duygu = ["bugün çok yalnızım, gözyaşlarım durmuyor, onu özledim", "harika bir gün! dans ettik, güldük, çok mutluyuz!", "masa",
  "Sabah güneşi doğdu, yeni bir umut... İnşallah yarın daha güzel olur.", "KORKU ve öfke: savaş, deprem, fırtına!!", "İstanbul'da IŞIK; ılık rüzgâr, deniz, çay",
  "ölüm... kayıp... veda…", "sessiz sakin akşam, kitap ve kahve", "", "!!!!", "i̇ğne çiçek"];
console.log(JSON.stringify({ desen, tidal, duygu, paletler: Object.values(stiller).map((s) => s.palet) }));
