# Eşdeğerlik sınaması için girdi üretir: elle seçilmiş vakalar + rastgele bozulmalar.
import json, random
random.seed(7)
el = [
  {"a": "Bugun cok guzel bir gun. Yarin da oyle olsun", "b": "Bugün çok güzel bir gün. Yarın da öyle olsun"},
  {"a": "Merhaba dunya.", "b": "Merhaba dünya. Bu yeni bir cumle ve yarim"},
  {"a": "", "b": "İlk satır.\nİkinci satır?"},
  {"a": "Kısa.", "b": "Kısa. Uzun bir cümle daha geldi ⟦x⟧ ve ⟦?⟧ işaret. Sonra ⟦xx⟧ bitti."},
  {"a": "Gökyüzü mavi idi.", "b": "Gökyüzü mavi idi. Deniz de mavi ⟦mavi yerine lacivert⟧ devam.", "edits": [["mavi idi", "lacivert idi"], ["Deniz de MAVİ", "Deniz de yeşil"]]},
  {"a": "Paragraf bir.", "b": "Paragraf bir. Yeni ⟦p⟧ paragraf burada \"tırnak\" sonu.” "},
  {"a": "Emoji 😀 burada.", "b": "Emoji 😀😀 burada ve şurada 👩‍👩‍👧."},
  {"a": "Selam. Nasılsın? Iyiyim!", "b": "Selam. Nasılsın? İyiyim! Peki sen..."},
  {"a": "Satır\n\nBoş satır", "b": "Satır\n\nBoş satır\n"},
  {"a": "a b c d e f g", "b": "a x c y e z g"},
  {"a": "Işığı gördüm. Işıklar söndü.", "b": "بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ\nIşığı gördüm, ışıklar söndü. Işıltı kaldı geriye; ışığın izi.\n\nYeni paragraf ⟦not burada. Işık⟧ ve sonu..."},
  {"a": "Kelimeler kelimeleri kovaladı.", "b": "Kelimeler kelimeleri kovaladı. Kovalamaca bitmedi; kovalayan yoruldu!\n\n“Yorgunluk” dedi, “yorgunluğu severim.”"},
  {"a": "Ara", "b": "Satır bir.\r\nSatır iki? Evet!\u2029Üçüncü paragraf… son"},
]
harf = "abcçdefgğhıijklmnoöprsştuüvyz "
def boz(s):
  t = list(s)
  for _ in range(random.randint(1, 6)):
    i = random.randrange(len(t)+1)
    op = random.random()
    if op < .4 and t: t[min(i, len(t)-1)] = random.choice(harf)
    elif op < .7: t.insert(i, random.choice(harf + ".!?\n"))
    elif t: del t[min(i, len(t)-1)]
  return "".join(t)
temel = ["Sabahın ilk ışığında masaya oturdum. Çayın buğusu cama vurdu; kalem, söyleyeceklerini benden önce biliyor gibiydi. Yazmak, biraz da beklemeyi öğrenmekmiş.",
         "Bu gun cox gozel bir gundur. Hava isti ve gunes parlaq idi.",
         "The weather is beautiful today. I walked to the sea and back again"]
for _ in range(60):
  a = random.choice(temel)
  b = boz(a)
  if random.random() < .5: b += " " + boz(random.choice(temel))[:50]
  el.append({"a": a, "b": b})
json.dump(el, open("vakalar.json", "w"), ensure_ascii=False)
print(len(el))
