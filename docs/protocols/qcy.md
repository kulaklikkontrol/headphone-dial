> Sürücü: `Sources/QCYAdapter.swift` (23.12.2026, 1.7 (21)). Yalnız MeloBuds Pro; **Deneysel**, varsayılan kapalı, gerçek cihazda denenmedi. Alınan: pil, gürültü modu, takma algılama, oyun modu. Bilerek alınmayan: ekolayzer (geri okuma yok), uyku modu (okunan değer çelişkili), denge, sıfırlama, ad değiştirme, yazılım aktarımı.

# QCY HT08 (MeloBuds Pro) — uygulama notu

Kaynak **Q** (okundu 23.12.2026): https://github.com/allansomensi/qcyx, `e3094f31bec29f6cbd0dc89bfabfe4b150956bd8`, MIT. Köken: "Strictly black-box: BLE traffic observation only, never disassembling QCY software." Cihaz: HT08; firmware belirtilmemiş.
Uyarı: README başka topluluk depolarıyla (hui1601/Quicky, OpenQCY, 521C) çapraz karşılaştırma yaptığını, ancak doğrulanmadan hiçbirini almadığını söyler. Bu yüzden yalnız "Confirmed" maddeler alındı. Başka QCY modeline taşınamaz. Bizde denenmedi.

| Konu | Değer | Kaynak |
|---|---|---|
| Taşıma | BLE GATT servis `0000a001-...`; yazma `1001`, bildirim `1002`. İkinci servis `7033` aynı karakteristik numaralarını yineler: servisle birlikte eşlenmeli | Q |
| Çerçeve | `FF <gövde uzunluğu> (<komut> <uzunluk> <yük>)+`; gövde uzunluğu sonraki tüm baytlar. Sağlama toplamı yok | Q |
| Pil | Karakteristik `00000008-0000-1000-8000-00805f9b34fb` doğrudan okunur: `[sol, sağ, kutu]`, bit 7 şarj, bit 0-6 yüzde. HT08'de kutu hep 0 (gösterilmemeli) | Q |
| ANC yazma | komut `17`, yük `<kip> <alt> <değer>`; önce aynı `17` yankısı, 2-3 sn (uyarlanırda ~6,5 sn) sonra `28 01 01` uygulandı | Q |
| ANC değerleri | Normal `02 00 00`; şeffaf+ses `03 02 00`; şeffaf ortam `03 01 <L>` (L aralığı bilinmiyor; 1, 3, 6 görülmüş); uyarlanır `01 05 00`; iç mekân `01 01 <0-2>`; günlük yol `01 02 <0-2>`; gürültülü `01 03 <0-2>`; rüzgâr `01 04 00` | Q |
| Durum okuma | Abonelikten sonra bildirim karakteristiği bir kez okunur; bloklardan `17` ve `16` alınır | Q |
| Parametre sorgusu | `FF 03 FE 01 <komut>`; yanıt bildirimde aynı komutla | Q |
| Denge | `FF 03 16 01 <0-100>`, 50 orta. Yazma onayı belirsiz | Q |
| Bildirim sesi | `FF 04 1D 02 <düzey> 00`; 4, 6, 8, `0A`. Yanıt `1D 02 <düzey> 0F` | Q |
| Zamanlı kapanma | `FF 06 14 04 <lo> <hi> 00 00`, dakika LE, `FFFF` kapalı | Q |
| Bağlantı kesilince kapanma | `FF 04 1F 02 <lo> <hi>`, `FFFF` hiç | Q |
| Takma algılama | `FF 05 2C 03 <0/1> 01 <anc 0/1>`; okuma `2C 04 <takma> 01 <anc> <durum>` | Q |
| Oyun kipi | `FF 03 09 01 <1 açık / 2 kapalı>`, yankı var | Q |
| Uyku kipi | `FF 03 10 01 <1/2>`, yankı yok | Q |
| EQ | komut `22`: önayar kimliği + 142 bayt tablo; onay yok. Özel EQ (`80`) 10 kayıt: `00 <00 ilk bant, diğerleri FF> <Hz u16 LE> <dB*100 i16 LE> 64`, kalan 72 bayt 0; -8..+8 dB; 31, 62, 125, 250, 500, 1000, 2000, 4000, 8000, 16000 Hz. MTU yükseltilmeden gönderilmez | Q |

Test vektörleri: ANC Normal `FF 05 17 03 02 00 00`. Ad yanıtı `ff 22 18 20 51 43 59 20 4d 65 6c 6f 42 75 64 73 20 50 72 6f 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00`. Bağlantı anı durum paketi:
`ff 30 2c 04 00 01 01 01 08 03 24 24 0f 09 01 02 17 03 03 02 00 10 01 00 16 01 32 04 01 02 23 01 00 24 01 00 1f 02 05 00 1d 02 08 0f 19 04 57 51 30 30` (şeffaf+ses, denge 50).

Alınmayanlar: `0C` (HT08 yok sayıyor), firmware karakteristiği `0007` (yerleşimi kaynakta varsayım), yeniden adlandırma yazması (denenmemiş), hazır EQ tabloları, ble-device.md'deki üçüncü taraf kimlikleri, `2B`, `4A`, `3B`.
**Gönderilmemeli:** `FF 02 01 00` (varsayılana sıfırlama), `FF 02 03 00` (fabrika sıfırlama), OTA.
Çelişki: uyku kipi yazma değeri 1/2 iken bağlantı paketinde `10 01 00` görünüyor; 0 değerinin anlamı belirtilmemiş.

Durum: Deneysel.
