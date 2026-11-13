# Müzik — durum

Kod: Sources/Yazi/MuzikDesen.swift (mini-notasyon), MuzikDuygu.swift (duygu sözlüğü, yazma izi),
MuzikSentez.swift (gerçek zamanlı sentez), Muzik.swift (şef, tarzlar, otomatik mod, ayarlar).
Menü: Yazı → Müzik. Kısayol: fn M. Varsayılan kapalı (UserDefaults muzik.acik).

## Yapıldı (12 Kasım 2026)
- Desen dili: boşluk = adım, [] alt bölüm, <> döngüden döngüye sıra, * / hızlandır/yavaşlat, !n tekrar,
  ? / ?0.3 belirlenimli olasılık, virgül = katman. Hatalı desen çökmez.
- Değerler: sayı = akor kökünden gam derecesi, k / k7 / k9 = akor, bd br hh = davul.
- Çalgılar (hepsi sentez, örnek dosyası yok → lisans ve boyut sorunu yok): keçeli piyano (7 kısmi, inarmonik,
  çift tel, çekiç, keçe süzgeci), elektrik piyano (FM), pad (3 polyBLEP saw + süzgeç), kalimba, bas, kick,
  fırça, hışırtı, çan, yağmur dokusu. Ping-pong gecikme + AVAudioUnitReverb (largeHall, %32).
- 5 tarz: sakin (lidya 66), hüzünlü (eolya 60), umutlu (majör 78), coşkulu (miksolidya 92), gergin (frigya 56).
  Her katmanın min/max enerjisi var; enerji = son 60 sn yazma hızı (20–260 kar/dk → 0–1).
- Duygu: son dakikanın metni, Türkçe kök sözlüğü + noktalama; aynı tahmin iki kez üst üste (≈16 sn) gelirse geçer.
  İsteğe bağlı Claude haiku (3 dk'da bir, ≥150 karakter, varsayılan kapalı, kullanim.jsonl'e "muzik").
- Sınama: scripts/test/muzik_test.swift (desen + duygu), scripts/test/muzik_dinle.swift (her tarzı WAV'a çizer;
  reverb hariç). Ölçüm: gerçek zamanın %1,5–5'i işlemci, tepe ≤0,34 (Kısık), NaN yok.

## Sıradaki
- Kullanıcı dinlemedi. Geri bildirime göre: ses düzeyleri, tarz desenleri, piyano tınısı.
- Gerçek kayıt örnekleri istenirse: Salamander Grand Piano (CC-BY 3.0, atıf gerekir) ya da Iowa MIS (kısıtsız)
  → Resources/Muzik/Ornekler/<çalgı>/<midi>.caf, MuzikSentez'e örnek çalıcı ses türü. Uygulama boyutu büyür.
