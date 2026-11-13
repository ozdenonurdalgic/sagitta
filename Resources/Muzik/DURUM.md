# Müzik — durum

Kod (Sources/Yazi): MuzikDesen (mini-notasyon), MuzikTidal (Tidal yorumlayıcı + TidalProgram), MuzikUretici
(motif/cümle/arpej + Palet → Tidal programı yazan canlı kodlayıcı), MuzikBesteci (cihaz içi Apple modeli),
MuzikDuygu (duygu sözlüğü, yazma izi), MuzikSentez (gerçek zamanlı sentez), Muzik (şef, tarzlar, ayarlar),
MuzikKod (Çalan Kod penceresi). Menü: Yazı → Müzik. fn M. Varsayılan kapalı.

## v2 (13 Kasım 2026) — kullanıcı: "Tidal gibi olacaktı", "farklı müzikler", "yerel LLM eklenebilir"
- Müzik Tidal koduyla: dN satırları, `-- enerji a-b` ile yazma enerjisine bağlı. Desteklenen: n note s sound gain pan
  legato octave delay(room); fast slow hurry rev palindrome iter ply degrade degradeBy sometimesBy sometimes often rarely
  almostNever almostAlways always never every whenmod off jux superimpose chunk stack cat slowcat fastcat silence id;
  $ # |> |< + - |+ |- ~> <~ . * /; kesitler (# gain 0.5) (|+ n 7) (0.25 ~>) (1/8) (-2).
  Mini-notasyon: [] <> * / ! ? @ _ | , (k,n,r) ~.
- Bölüm: 8 ya da 16 ölçü; akor dizisi değişir (stil başına 3–4), ara sıra ±2 yarım ses ton kayması, oturum başına
  ±4 bpm ve yeni tohum. Ezgi: motif → çeşitleme → karşıtlık → kapanış, iki cümle. Arpej şekilleri, eşlik/ritim
  çeşitleri, öklid hi-hat.
- Yerel model: FoundationModels, yapılandırılmış çıktı (4 ölçü × 8 adım, -3…9, 10 = sus + dönüşüm seçimi);
  Tidal'ı biz kurarız, incelt() ile tekrar→tutma, seyrek ruhlarda zayıf zamanlar susar; dogrula() yorumlayıp sınar.
  Deneme: 9/9 kabul, ~4 sn/öneri. Serbest metin denemesi 2/9'du (bırakıldı). Bölümlerin ~%60'ı öneri varsa onu çalar.
- Kendi kodun: .yazi/muzik.tidal, değişince sonraki ölçüde. Çalan Kod penceresi canlı.
- Sınama: scripts/test/muzik_test.swift (-D DUYGU -D TIDAL; desen, Tidal, program), scripts/test/muzik_dinle.swift
  (30 program/ruh: 30 farklı, 0 hata; WAV çizimi; %2–6 işlemci).

## Sıradaki
- Kullanıcı dinlemedi. Geri bildirime göre: paletler, ses düzeyleri, tını.
- Gerçek kayıt örnekleri istenirse: Salamander Grand Piano (CC-BY 3.0) / Iowa MIS → Resources/Muzik/Ornekler.
