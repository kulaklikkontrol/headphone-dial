# Sony model farkları — protokol sürümü ve yetenek sorgusu

Araştırma notu. Her satırın kaynağı aşağıdaki tek kaynaktır; kaynakta olmayan bilgi **yazılmadı**, "kaynak yok" diye işaretlendi.

**Kaynak [SHC]**: mos9527/SonyHeadphonesClient, rev `c0594bd` (README + `docs/device-support/<MODEL>.md` + `tests/`), lisans **MIT**. Okundu 25.11.2026. Sony'nin resmî modellere ait protokol belgesi yoktur; [SHC] tersine mühendislikle üretilmiş topluluk belgesidir (güvenilirlik: orta; XM3/C700N/LC900 için paket kaydı veya firmware numarası verilmiş).
Etiketler: **Doğrulandı** = kaynakta firmware/donanım testi var (bu depoda henüz bizim donanımda değil, yalnız XM5 `verifiedOnHardware`); **Deneysel** = kaynak "destekli" diyor ama firmware/kayıt belirtmiyor; **Test bekliyor** = kaynakta yok ya da "?".

## Ortak taşıma ve sürüm ayrımı [SHC README, `docs/device-support/*`]

| Konu | v1 (eski) | v2 |
|---|---|---|
| Kapsam | XM4 ve öncesi (WH-1000XM2/XM3/XM4) | XM5 ve sonrası (WF-C700N, LinkBuds Clip örnekleri) |
| Protokol numarası (init cevabı) | XM3: `0x4010` | WF-C700N: `0x03000015`; LinkBuds Clip (WF-LC900): `0x03003015` |
| Taşıma | RFCOMM, çerçeve `3E … 3C`, kaçış `3D` | aynı |
| Kontrol servisi UUID | `96CC203E-5068-46AD-B32D-E316F5E069BA` | `956C7B26-D49A-4BA8-B03F-B17D393CB6E2` |
| ModelSeries baytı | `0x00` yok, `0x10` EXTRA_BASS, `0x20` HEAR, `0x30` PREMIUM, `0x40` SPORTS, `0x50` CASUAL | aynı + `0x11` ULT_POWER_SOUND, `0x60` LINK_BUDS, `0x70` NECKBAND, `0x80` LINKPOD, `0x90` GAMING |

Yetenek sorgusu: istemci bağlanınca protokol bilgisi ve model adı/serisi istenir; cihazın ilan ettiği fonksiyonlar tek tek sorgulanır. [SHC] tablolarında "✅" = cihaz fonksiyonu ilan etti **ve** istemci istedi/cevap aldı. Cihaz ilan etmediği fonksiyona istek gönderilmez (model tablosu yerine yetenek ilanı esas alınmalı).

## Model satırları

| Model | Sürüm | Protokol no / model kimliği | Kaynak durumu | Etiket |
|---|---|---|---|---|
| WH-1000XM2 | v1 | protokol no kaynak yok (issue #61) | Kullanıcı bildirimi: tüm işlevler çalışıyor; özellik tablosu ve kayıt yok | Doğrulandı (yalnız kullanıcı bildirimi) |
| WH-1000XM3 | v1 | `0x4010`; fw 4.5.2; Linux/BlueZ; paket kaydı `tests/WH-1000XM3-4.5.2/` | Pil, ambient seviye, EQ preset, DSEE HX, dokunmatik, otomatik kapanma ✅; Multipoint ❌, Speak-to-Chat ❌ | Doğrulandı |
| WF-1000XM3 | v1 (varsayım) | kaynak yok | [SHC]'de belge yok | Test bekliyor |
| WH-1000XM4 | v1 | protokol no kaynak yok | README: "tested by @Amrsatrio", özellik tablosu yok | Deneysel |
| WF-1000XM4 | v1 veya v2 | kaynak yok | [SHC]'de belge yok | Test bekliyor |
| WH-1000XM5 | v2 | no kaynak yok (kayıt: issue #4) | Pil ✅, EQ ✅ (preset seçimi yok), dokunmatik ✅; Multipoint/Speak-to-Chat "?" | Doğrulandı (donanım: bu depoda XM5) |
| WH-1000XM6 | v2 | no kaynak yok (PR #48) | Pil, NC/AMB (yeni oto ambient seviye), Multipoint, Speak-to-Chat, EQ, dokunmatik ✅ | Deneysel |
| WF-1000XM5 | v2 | no kaynak yok | Pil, Multipoint (cihaz değiştirme), Speak-to-Chat, EQ, dokunmatik ✅ | Deneysel |
| WF-1000XM6 | v2 | no kaynak yok (issue #33) | Pil, Multipoint, Speak-to-Chat, DSEE, dokunmatik ✅; EQ 🔄 (eksik) | Deneysel |
| LinkBuds S (WF-LS900N/BC) | v2 | no kaynak yok (PR #1) | tüm yetenek satırları "?" | Test bekliyor |
| LinkBuds Fit (WF-LS910N) | v2 | kaynak yok | [SHC]'de belge yok | Test bekliyor |
| LinkBuds Open (WF-L910) | v2 | no kaynak yok; fw 1.4.1 (issue #32) | Pil, Speak-to-Chat, EQ, DSEE, Adaptive Volume ✅; iki cihaz bağlantı 🔄 ("çalma cihazı sabitlenemiyor"); bağlantı kalitesi/LC3 ❌ | Deneysel |
| LinkBuds Clip (WF-LC900) — ek bilgi, listede yok | v2 | `0x03003015`; fw 2.0.3; seri `LINK_BUDS 0x60`; kayıtlar `tests/WF-LC900-2.0.3*` | Pil (L/R+kutu), Multipoint, EQ, dokunmatik, DSEE, ambient arka plan müziği ✅; Speak-to-Chat ❌ | Doğrulandı |
| WH-CH720N | v2 | no kaynak yok (issue #7) | Pil ✅, EQ ✅ (preset seçimi yok); Multipoint "~" (resmî, uygulanmadı), Speak-to-Chat ❌, dokunmatik ❌ | Deneysel |
| ULT WEAR (WH-ULT900N) | v2 (ULT_POWER_SOUND `0x11` serisi) | kaynak yok | [SHC]'de belge yok | Test bekliyor |
| WH-XB910N | v1 veya v2 (EXTRA_BASS `0x10` serisi olası) | kaynak yok | [SHC]'de belge yok | Test bekliyor |
| WF-C510 | v2 | no kaynak yok (issue #5) | Pil, NC/AMB satırı, Multipoint, EQ, dokunmatik hareketler, kapatma ✅; Speak-to-Chat ❌ | Deneysel |
| WF-C700N | v2 | `0x03000015`; fw 2.0.5/2.0.7; seri `NO_SERIES 0x00`; paket kaydı yok | Pil (L/R+kutu), Multipoint, EQ, dokunmatik, DSEE, bağlantı kalitesi, oto kapanma ✅; Speak-to-Chat, Adaptive Volume, Auto Play, Link Auto Switch ❌ | Doğrulandı (yalnız yazılım testi, kayıt yok) |
| WF-C710N | v2 (varsayım) | kaynak yok | [SHC]'de belge yok; WF-C510 belgesi var (issue #5), C710N yok | Test bekliyor |

Notlar
- "no kaynak yok" = [SHC] protokol numarasını yazmıyor; sayı uydurulmadı. Bu depodaki `Sources/SonyModel.swift` kataloğunda XM3, WF-1000XM3, WH-XB910N, WF-C700N, WF-C710N yok (ekleme kararı sürücü aşamasında; bu belge yalnız kaynak durumunu verir).
- v1/v2 "varsayım" satırları kaynaksızdır: yalnız XM4 ve öncesinin v1 olduğu README'de yazar; ürün jenerasyonundan çıkarım olarak işaretlenmiştir.
- Bu satırlar Sony'nin resmî model adı/ürün sayfası ile çapraz doğrulanmadı; resmî model-adı kaynağı olarak helpguide.sony.net kullanılacaksa ayrı okuma gerekir.
- Hiçbir satır "çalışır/destekler" iddiası değildir; Doğrulandı = kaynak sahibinin kendi testi.

## Genel ayar yuvaları (`D1`–`D4`) modele göre değişir (23.12.2026)

Kaynak: [SHC] rev `6d6296a`, `tests/` altındaki alınan paketler ve `ProtocolV2T1.hpp` / `ProtocolV1T1.hpp` (MIT). WH-1000XM5 satırı bu deponun kendi kaydıdır.

| Model | `D1` | `D2` | `D3` |
|---|---|---|---|
| WH-1000XM5 (kendi kaydımız) | çoklu bağlantı | dokunmatik panel | sorulmadı |
| WF-1000XM5, fw 6.1.0 | `SIDETONE_SETTING` | `MULTIPOINT_SETTING` | kayıtta yok |
| LinkBuds Clip, fw 2.0.3 | kayıtta yok | `MULTIPOINT_SETTING` | `TAP_SENSITIVITY_SETTING` (liste) |
| WH-1000XM3, fw 4.5.2 (v1) | `ASSIGNABLE_KEY_SETTING` (liste) | `TOUCH_PANEL_SETTING` | kayıtta yok |

- Ad isteği: `D0 <yuva> 01` (01 = İngilizce). v2 cevabı: `D1 <yuva> <tür> <metin biçimi> <uzunluk> <ad> …`; v1 cevabı: `D1 <yuva> <metin biçimi> <uzunluk> <ad> <uzunluk> <özet> <tür> …`.
- Tür: v2'de `00` anahtar, `01` liste; v1'de `01` anahtar, `02` liste. Değer: v2'de `00` açık, v1'de `01` açık.
- Uygulama WH-1000XM5 dışındaki her modelde yuvanın adını sorar. Adı tanınmayan yuva gösterilmez ve yazılmaz. WH-1000XM5'e ad sorulmaz; okuma sırası gerçek cihazda denenmiş haliyle kalır.
- Önceki sürümler bütün v2 modellerinde XM5 düzenini varsayıyordu: WF-1000XM5'te "çoklu bağlantı" anahtarı sidetone'u, "dokunmatik panel" anahtarı çoklu bağlantıyı değiştirirdi.
- Dinleme modları (`E7 09`, `E7 06`, `E7 07`) uygulanmadı: [SHC] issue #76, WH-1000XM6'da sesli komut açıkken arka plan müziğini açmanın kulaklığı yeniden başlattığını bildiriyor.
