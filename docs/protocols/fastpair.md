# Fast Pair Message Stream — uygulama notu

Her satırın kaynağı Google'ın resmî spesifikasyonudur (CC BY 4.0; okundu 19.11.2026, sayfalar 2025-08-12 güncel). Kısaltmalar: [MS] …/extensions/messagestream, [DI] …/extensions/deviceinformation, [HC] …/extensions/hearablecontrols, [ACK] …/extensions/acknowledgement (kök: https://developers.google.com/nearby/fast-pair/specifications).

| Konu | Değer | Kaynak |
|---|---|---|
| Taşıma | RFCOMM, servis UUID `df21fe2c-2515-4fdb-8886-f12c4d67927c` | [MS] |
| Çerçeve | grup (1) · kod (1) · veri uzunluğu (2, big-endian) · veri | [MS] |
| Grup 0x03 Device information | 0x01 model ID (3 bayt), 0x02 BLE adresi (6), 0x03 pil (3), 0x04 kalan süre (1–2, dakika), 0x09 yazılım sürümü (UTF-8) | [DI] |
| Pil baytı | bit 7 = şarj oluyor, bit 0–6 = yüzde, 0x7F = bilinmiyor; sıra: sol/tekli, sağ, kutu | [DI] |
| Grup 0x08 Hearable controls | 0x11 ANC durumunu iste (MAC yok), 0x12 ANC ayarla (MAC gerekir), 0x13 ANC durumu bildirimi | [HC] |
| ANC verisi | sürüm · arayüzde gösterilen modlar · ayarlanabilir modlar · geçerli mod; bitler MSB'den: 0x80 şeffaf, 0x40 uyarlamalı, 0x20 kapalı, 0x08 ANC | [HC] |
| Onay | FF 01 = ACK (veri: grup, kod, …), FF 02 = NAK (veri: neden, grup, kod); neden 0x00 desteklenmiyor, 0x01 meşgul, 0x02 durum izin vermiyor, 0x03 MAC hatalı, 0x04 gereksiz | [ACK] |

Uygulamada: kanal açılınca yalnız üç okuma isteği gönderilir — `08 11 00 00` (ANC durumu), `07 10 00 00` (SASS yetenek), `07 21 00 00` (SASS geçiş tercihi); hepsi MAC'siz. Gelen mesajlar okunur, hiçbir mesaj cihaza yazma tetiklemez. Durum: **Deneysel**, donanımda test edilmedi. Ayrıntı: aşağıdaki "1.6" bölümü.

## Ek: hesap anahtarı olmadan Mac'ten kullanım

Kaynaklar: [MS], [HC] (yukarıdaki gibi, Google, CC BY 4.0) ve SASS: https://developers.google.com/nearby/fast-pair/specifications/extensions/sass (Google, CC BY 4.0, okundu 25.11.2026). Not: Bu bölümdeki Mac sonucu **çıkarımdır** (spesifikasyonun doğrudan cümlesi değil).

| Konu | Değer | Kaynak |
|---|---|---|
| Grup 0x07 SASS, Tablo 4.3 "Audio switch messages" (Gönderen/Yanıtlayan · Şifreli · MAC · ACK) | 0x10 yetenek sor (iki yön; yanıt 0x11; Ş:H MAC:H ACK:H) · 0x11 yetenek bildir (Ş:H **MAC:E** ACK:E; 1 sn içinde yanıt yoksa desteklenmiyor) · 0x12 multipoint durumu ayarla (Seeker→Provider; MAC:E ACK:E) · 0x20 geçiş tercihi ayarla (MAC:E ACK:E) · 0x21 geçiş tercihi sor (**MAC yok**; yanıt 0x22) · 0x22 geçiş tercihi bildir (Provider→Seeker; **MAC yok**) · 0x30 aktif ses kaynağını değiştir (MAC:E ACK:E; yalnız multipoint; NAK nedeni 0x4 = gereksiz) · 0x31 geri dön (MAC:E ACK:E; tek nokta) · 0x32 multipoint-geçiş olayı (Provider→Seeker; MAC yok) · 0x33 bağlantı durumu sor (**MAC yok**; yanıt 0x34) · 0x34 bağlantı durumu bildir (Provider→Seeker; **şifreli**, MAC yok; anahtar `HKDF(account_key, "SASS-RRD-KEY")`) · 0x40 / 0x41 / 0x42 / 0x43 (Seeker→Provider; MAC:E ACK:E; 0x43 multipoint) | SASS sayfası Tablo 4.3 (okundu 25.11.2026; sayfada revizyon tarihi yok) / Google, CC BY 4.0 |
| MAC kuralı | "Seeker'dan Provider'a giden, ek veri taşıyan tüm Audio switch mesajları MAC ister"; gönderen Provider ise MAC gerekmez. MAC doğrulanırsa ACK (FF 01), başarısızsa NAK (FF 02) | SASS sayfası |
| Mesaj doğrulama | MAC = HMAC-SHA256 ilk 8 bayt; anahtar = hesap anahtarı ‖ 48×0x00; nonce = oturum nonce'u (grup 0x03/kod 0x0A) ‖ mesaj nonce'u | [MS], SASS |
| Hesap anahtarı | Fast Pair eşleşmesi sırasında seeker (Android/Chrome OS) tarafından atanır ve Provider'a yazılır; yalnız o seeker ve Google hesabı bilir | Fast Pair "Account Key" belgesi |
| Mac sonucu (çıkarım) | Mac Fast Pair yapmadığı için hesap anahtarı yok. **MAC'siz sorgular** (0x10, 0x21, 0x33; ANC için 0x11) hesap anahtarı olmadan gönderilebilir, ama yanıt koşulları ayrı: 0x10→0x11 düz gelir (okunabilir); 0x21→0x22 düz gelir; 0x33→0x34 **şifreli**, anahtar olmadan okunamaz. **Anahtar isteyen komutlar** (SASS 0x12, 0x20, 0x30, 0x31, 0x40–0x43; ANC ayarla 0x12) MAC taşıdığı için gönderilemez. Not: HC ANC için yukarıdaki satıra bakın (0x11 MAC'siz, 0x12 MAC'li). Spesifikasyonun "Mac yapamaz" diye bir cümlesi yok; sonuç tablodan türetilmiştir | [HC], SASS Tablo 4.3 |
| Marka desteği | Aşağıdaki "Marka ve model desteği" bölümüne bakın (üç özellik ayrı, üç kanıt düzeyi ayrı) | bkz. aşağısı |
| Sonuç | Mac için yalnız okuma (ANC durumu, pil, cihaz bilgisi); yazma yok. Durum: **Deneysel**, donanımda test edilmedi | — |

## Marka ve model desteği (2. tur)

Üç özellik birbirinden ayrı tutulur: **(a)** genel Fast Pair eşleştirme, **(b)** Hearable Controls ANC (grup 0x08, [HC]), **(c)** Audio Switch (Android'in hesap bazlı kaynak değiştirmesi; SASS üzerinden). (c) için çıkarım: Audio Switch Google hesabı + hesap anahtarı ister, Mac bunu yapamaz; tablo yalnız "markada böyle bir özellik belgelenmiş mi" sorusunu yanıtlar, Mac'te kullanılabilirliği değil. Okunma tarihi hepsinde 25.11.2026; sürüm numaraları sayfaların kendi altbilgisinden.

### 1. Model düzeyinde belgelenmiş (üretici/Google kendi sayfasında model adıyla)
| Model | (a) Eşleştirme | (b) Hearable Controls ANC | (c) Audio Switch | Kaynak (rev) / lisans |
|---|---|---|---|---|
| Sony LinkBuds S | Fast Pair gerekli koşul olarak yazıyor ("connect your headset and device via Google Fast Pair") | belge yok | **Evet**, Android 8.0+ | https://helpguide.sony.net/mdr/linkbudss/v1/en/contents/TP1000843201.html (belge no 5-035-792-11(8), © 2022) / Sony yardım kılavuzu, lisans notu yok (yalnız telif; yalnız olgu atfı) |
| Sony WH-1000XM6 | aynı ifade | belge yok | **Evet**, Android 8+ | https://helpguide.sony.net/mdr/2984/v1/en/contents/TP1001872732.html (belge no 5-063-141-11(5), © 2025) / aynı |
| Sony LinkBuds (WF-L900) | aynı ifade; sayfa modeli adıyla anmıyor, genel "LinkBuds" kılavuzu | belge yok | Evet (genel kılavuz), Android 8.0+ | https://helpguide.sony.net/mdr/linkbuds/v1/en/contents/TP1000941136.html (5-031-118-11(4), © 2022) / aynı |
| Sony WF-1000XM5 | aynı ifade | belge yok | **Evet**, Android 8.0+ | https://helpguide.sony.net/mdr/2963/v1/en/contents/TP1001106283.html (belge no 5-048-298-11(7), © 2023; sayfa okundu) / Sony yardım kılavuzu, yalnız olgu atfı |
| Sony WF-1000XM6 | aynı ifade | belge yok | **Evet**, Android 8.0+ (arama özetinden; sayfa doğrudan fetch edilmedi) | https://helpguide.sony.net/mdr/2985/v1/en/contents/F035_Switching_audio_between_multiple_devices_with_audio_switch.html (revizyon alınamadı) / aynı |
| Sony LinkBuds Fit | aynı ifade | belge yok | **Evet**, Android 8.0+ (arama özeti; fetch edilmedi) | https://helpguide.sony.net/mdr/2975/v1/en/contents/TP1001617427.html (revizyon alınamadı) / aynı |
| Sony LinkBuds Open | aynı ifade | belge yok | **Evet**, Android 8.0+ (arama özeti; fetch edilmedi) | https://helpguide.sony.net/mdr/2964/v1/en/contents/TP1001303918.html (revizyon alınamadı) / aynı |
| JBL LIVE 770NC | belge yok | belge yok | **Evet**: v4.3.0 (17.05.2024) "Google Audio Switch (AS) support" (arama özeti; sayfa 403 verdi) | https://support.jbl.com/howto/live-770nc-software-update-release-notes-us/000043800.html / JBL/Harman sürüm notu, lisans notu yok |
| JBL TUNE BUDS | belge yok | belge yok | **Evet**: v6.1.0 (22.11.2024), Audio Switch (arama özeti) | https://support.jbl.com/howto/tune-buds-software-update-release-notes-us/000047995.html / aynı |
| JBL TUNE FLEX | belge yok | belge yok | **Evet**: v4.6.0 (20.06.2025), Audio Switch (arama özeti) | https://support.jbl.com/ca/en/howto/tune-flex-software-update-release-notes-us/000036867.html / aynı |
| Google Pixel Buds 2a, Pro 2, Pro | Fast Pair'lı | ANC satırı var (hepsi Evet) fakat sayfa bunun Hearable Controls ile olduğunu söylemiyor | **Evet**: Audio Switch özel kılavuzu 12319417'nin kapsamı yalnız bu aile | https://support.google.com/googlepixelbuds/answer/12319417 (güncelleme tarihi yok) / Google destek, lisans notu yok |
| Google Pixel Buds A-Series | Fast Pair'lı | ANC: Hayır | **Belirsiz**: 7685360 tablosundaki "Yes" özelliğe özel kılavuz 12319417 ile desteklenmiyor (kılavuz kapsamı A-Series'i içermiyor); açık model kanıtı yok | https://support.google.com/googlepixelbuds/answer/7685360 / aynı |

Not: Sony sayfaları "audio switch'in teknik özellikleri önceden bildirilmeden değişebilir" diyor. Hiçbir Sony sayfası Hearable Controls (grup 0x08) veya SASS'ı adıyla anmıyor.

### 2. Model adı verilmeyen duyuru
| İddia | Kaynak | Not |
|---|---|---|
| "Select Sony and JBL headphones" Audio Switch alacak ("in the coming weeks") | Google blogu, 21.07.2022, A. Hsiao: https://www.blog.google/products/android/better-together-audio-switching/ | Model adı **yok**; JBL için hiçbir model doğrulanmış sayılmaz; 2022 tarihli, güncel durum bilinmiyor. JBL modelleri artık bölüm 1'de (LIVE 770NC, TUNE BUDS, TUNE FLEX sürüm notları). JBL TUNE 245NC için sürüm notu aramada bulunamadı → belirsiz |

### 3. Desteği belirsiz (kaynak yok)
Sony WH-1000XM3/XM4/XM5, WF-1000XM3/XM4, WH-CH720N, ULT WEAR, WH-XB910N, WF-C700N/C710N: Fast Pair / Audio Switch / Hearable Controls için Sony kılavuz sayfasına ulaşılamadı (Sony UK destek makalesi 00282699 HTTP 403 verdi, atlandı) veya fetch edilmedi; Fit/Open/XM6/XM5 artık bölüm 1'de → **Test bekliyor**. Tüm diğer markalar (Bose, Nothing, Samsung, Jabra, Technics, Huawei, Xiaomi…): resmî Google/üretici kaynağında model listesi yok.

Sonuç: ANC için Hearable Controls (b) hiçbir marka için model düzeyinde belgelenmiş değil; (c) model düzeyinde Sony (LinkBuds S/LinkBuds/Fit/Open, WF-1000XM5/XM6, WH-1000XM6), JBL (LIVE 770NC, TUNE BUDS, TUNE FLEX) ve Pixel Buds 2a/Pro 2/Pro'da belgeli; A-Series belirsiz. Mac'te yalnız okuma geçerli (yukarıdaki sonuç).

## 1.6: zaman aşımı, NAK ve salt okunur bölüm

Kaynaklar yukarıdakilerle aynı ([MS], [DI], [HC], [ACK], SASS; Google, CC BY 4.0). Yeni komut yok, hâlâ **yalnız okuma**; hesap anahtarı kullanılmaz ve saklanmaz.

| Konu | Uygulamadaki davranış | Dayanak |
|---|---|---|
| İstek ↔ yanıt | `08 11` → `08 13`, `07 10` → `07 11`, `07 21` → `07 22` (`FastPairMessage.reply(to:)`); yanıt gelince istek bekleyenlerden düşer. Yalnız ayrıştırılabilen yanıt sayılır: 4 bayttan kısa `08 13` günlüğe "geçersiz ANC yanıtı" diye yazılır, istek beklemeye devam eder | [HC], SASS Tablo 4.3 |
| Zaman aşımı | Her okuma 3 sn bekler (SASS 0x10 için sayfa 1 sn diyor; yavaş bağlantılar için pay bırakıldı). Yanıt gelmezse istek "desteklenmiyor" sayılır, aynı bağlantıda tekrar sorulmaz, günlüğe yazılır. Süreyi bir zamanlayıcı tutar (bağlantı sessizken de tetiklenir, kanal kapanınca iptal edilir). Süre dolduktan sonra gelen **geçerli** yanıt yine kullanılır ve "desteklenmiyor" işaretini kaldırır | SASS ("1 sn içinde yanıt yoksa desteklenmiyor"); süre bizim seçimimiz |
| NAK | `FF 02` verisi `[neden, grup, kod]`; grup/kod bekleyen bir okumaya denk geliyorsa o okuma "desteklenmiyor" olur. Diğer NAK'lar yalnız günlüğe yazılır | [ACK] |
| Hatalı uzunluk | Veri uzunluğu 512 bayttan büyükse tampon tümden atılır (başlangıç baytı olmadığından yeniden eşlenemez); eksik gelen mesaj sonraki okumayla tamamlanır | [MS] çerçeve tanımı; üst sınır bizim seçimimiz |
| Sony önceliği | Sony sürücüsü açıksa ve cihaz Sony kataloğuna uyuyorsa Fast Pair katmanı devreye girmez (`matchScore` 0); Sony sürücüsü kapatılırsa katman yine denenebilir | Uygulama kuralı |
| Arayüz | Ayarlar → Deneysel marka adaptörleri → Google Fast Pair açıkken salt okunur bölüm: model ID, yazılım, pil (sol/sağ/kutu ya da tek; şarjda ⚡︎, bilinmiyorsa –), kalan süre, ANC modu ve desteklenen modlar, yanıt vermeyen istekler. Değiştirilebilir kontrol yok | [DI], [HC] |

Durum: **Deneysel**, varsayılan kapalı, donanımda test edilmedi. Test vektörleri: `Tests/FastPairAdapterTests.swift` (spesifikasyon örnekleri + elle kurulmuş bölünmüş/uzun/NAK durumları).
