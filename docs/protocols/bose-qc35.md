> Sürücü: `Sources/BoseQC35Adapter.swift` (23.12.2026, 1.7 (21)). Yalnız birinci nesil QC35 (ürün `400C`); **Deneysel**, varsayılan kapalı, gerçek cihazda denenmedi. Alınan: pil, gürültü engelleme düzeyi (yalnız kulaklık okumaya yanıt verirse gösterilir), yazılım sürümü. Ürün kimliği `400C` değilse iki sorudan sonra hiçbir şey gönderilmez. Seri numarası ve adres sorulmaz.

# Bose QC35 (I) — uygulama notu (bosectl'den bağımsız)

Kaynaklar (okundu 23.12.2026):
- **Z** = https://github.com/lukasz-zet/bose-macos-utility, `a4c919f0cfce739f7408d1def190171218df0a6f`, MIT. Köken: "staring at the packets sniffed while using the official app on my iPhone". QC35; firmware belirtilmemiş.
- **A** = https://github.com/AlxLifanov/bose-utility-python, `6260fbc151695b365878b699432a9c32e73e77aa`, MIT (özgün bildirim dahil). Z'nin aktarımı ve kendi yoklaması: "Everything here was observed on one unit". QC35 (I), ürün kimliği `400C`, firmware 1.0.6 ve 3.0.3.

A'nın blok/işlev adlarını (BMAP vb.) nereden aldığı ayrıca yazmıyor; GPL ya da APK ifadesi README, PROTOCOL.md ve kaynakçasında yok. Commit geçmişinin tamamı elle okunmadı (doğrulanmadı). Bizde denenmedi.

| Konu | Değer | Kaynak |
|---|---|---|
| Taşıma | RFCOMM. Z `SPP Dev` adlı SDP kaydını arar; A'nın cihazında adsız kayıt, kanal 9. 8/9 değişebilir; sabitlenmemeli. SDP bitmeden açılmamalı | Z, A |
| Çerçeve | `<blok> <işlev> <işleç> <uzunluk> <yük>`; `01` oku, `02` yaz-ve-oku, `03` durum, `04` hata. Sağlama toplamı yok | A |
| Hata | `04` işlev yok; `05` işlem yok (çıkarım) | A |
| Açılış | `00 01 01 00`; zorunlu olup olmadığı denenmemiş | A |
| Pil | `02 02 01 00` → yük yüzde (`64` = 100) | A |
| ANC okuma | `01 06 01 00` → `01 06 03 02 <düzey> <maske>` (`0b` görülmüş; maske yorumu çıkarım) | A |
| ANC yazma | kapalı `01 06 02 01 00`; yüksek `01 06 02 01 01`; düşük `01 06 02 01 03` | Z, A |
| Firmware | `00 05 01 00` → ASCII, örnek yük `33 2e 30 2e 33` = 3.0.3 | A |
| Ürün kimliği | `00 03 01 00` → örnek yük `40 0c 01` | A |
| Ad | `01 02 01 00` → `00` + ASCII | A |

Firmware 1.0.6'da ANC okuma/yazma `01 06 04 01 04` döndürüyor; 3.0.3'te çalışıyor. Arayüz ANC'yi yalnız başarılı okumadan sonra açmalı.
QC35 II, QC45, QC Ultra bu kaynaklarla desteklenemez. Anlamı çözülmemiş işlevlere yazılmamalı. `00 06`, `00 07`, `04 09` adres/seri no döndürür; günlüğe yazılmamalı.

Durum: Deneysel.
