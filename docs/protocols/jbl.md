# JBL (Live 770NC) — protokol notu

Durum: **Deneysel** (tek model, yazarın Ubuntu/BlueZ testi).
**Kaynak [JC]**: jbl-ctl, rev `0927c9f`, README + `jbl.py`, **MIT**, okundu 25.11.2026. Önceki turda `xiaomi-jbl-jabra-technics.md` içindeydi.

| Konu | Değer | Kaynak |
|---|---|---|
| Taşıma | BLE GATT (Klasik RFCOMM değil); kontrol servisi `65786365-6c70-6f69-6e74-2e636f6d0000` | [JC] README |
| Çerçeve | `0xAA` · komut(1) · uzunluk(1) · TLV/veri | [JC] jbl.py |
| ANC / ortam | komut `0x91`, TLV `01` ANC, `02` Ambient, `03` TalkThru | [JC] |
| EQ | komut `0xA2`: preset + 10 bant float32 | [JC] |
| Diğer | uzamsal ses `0x9D`, düğme `0x77`, sesli asistan; pil okunabiliyor (komut kodu README'de belirsiz → uygulanmaz) | [JC] |
| Kimlik doğrulama | belirtilmiyor (gerekmedi) | [JC] |
| Model kapsamı | yalnız Live 770NC test edildi; diğer JBL modelleri için kaynak yok | [JC] |
| Fast Pair | Google duyurusu JBL model adı vermiyor; model düzeyinde doğrulanmış Fast Pair/Audio Switch yok (bkz. fastpair.md) | Google blog, 21.07.2022 |


## Fast Pair Audio Switch (3. tur)
JBL sürüm notları Google Audio Switch desteğini model düzeyinde belgeliyor: LIVE 770NC v4.3.0 (17.05.2024), TUNE BUDS v6.1.0 (22.11.2024), TUNE FLEX v4.6.0 (20.06.2025). Kaynak: support.jbl.com sürüm notu sayfaları 000043800 / 000047995 / 000036867 (arama özeti; LIVE 770NC sayfası doğrudan fetch'te 403 verdi). TUNE 245NC (000054356) için sayfa bulunamadı → belirsiz. Lisans: JBL/Harman destek sayfası, lisans notu yok (yalnız olgu atfı). Ayrıntı: fastpair.md.

## Ayrıntılı tablo (23.12.2026)

Yukarıdaki tablodaki EQ ve ANC yerleşimi eksikti: eski sürücünün varsaydığı `AA 91 01 <kip>` ve `AA A2 29 …` çerçeveleri kaynakla uyuşmuyordu (arayüze bağlı değildi, hiç gönderilmedi) ve düzeltildi. Uygulanan: A bölümünden pil, gürültü denetimi, EQ ön ayarı, uzamsal ses, düşük seste dinamik EQ, ses sınırlayıcı, sesli uyarı. B bölümü uygulanmadı.

İki ayrı protokol var; birbirine karıştırılmamalı. Hiçbiri tarafımızdan gerçek cihazda denenmedi.

Kaynaklar (okundu 23.12.2026):
- **L** = https://github.com/mauricioprado00/jbl-ctl, `0927c9ff70715cd6d4aee3cd63da87ddfe6e0c4d`, MIT. Köken: "The protocol was worked out from Bluetooth captures of the official Android app". Cihaz: tek JBL Live 770NC; firmware belirtilmemiş.
- **T** = https://github.com/davedumto/Hush, `2a939584fe96de8be9f26c123f226a1429697753`, Apache-2.0 (bildirim korunmalı). Köken: "built entirely from observing this app author's own headphones' real Bluetooth traffic". Cihazlar: Tune 770NC ve Tune 670NC; firmware belirtilmemiş.

## A. JBL Live 770NC (BLE)

| Konu | Değer | Kaynak |
|---|---|---|
| Taşıma | BLE GATT. Bildirim `65786365-6c70-6f69-6e74-2e636f6d0001`, yazma (yanıtlı) `65786365-6c70-6f69-6e74-2e636f6d0002`. Servis UUID'si kodda belirtilmemiş. Tarama adı `JBL Live 770NC` ile başlar | L |
| Çerçeve | `aa <komut> <uzunluk 1B> <yük>`. İstisna: `a2` (EQ) uzunluğu 2 bayt LE. Sağlama toplamı yok | L |
| Basit ayar onayı | `aa 00 02 <komut> 00` | L |
| Ret | Komut baytı `ee`, yükün ilk baytı reddedilen komut | L |
| Pil | `aa 25 01 00`; aynı komutla gelen yanıt yükünün 3. indeksi yüzde | L |
| Gürültü denetimi okuma | `aa 91 01 11`; yanıt yükü `12` + TLV: `01` ANC, `02` Ambient Aware, `03` TalkThru (0/1) | L |
| Gürültü denetimi yazma | ANC `aa 91 07 10 01 01 02 00 03 00`; Ambient `aa 91 07 10 01 00 02 01 03 00`; TalkThru `aa 91 07 10 01 00 02 00 03 01`; kapalı `aa 91 01 13` | L |
| EQ okuma | `aa a2 02 01 ff`; yanıt yükü `04 <önayar> ...`. (İstekte uzunluk `02` tek bayt, yazmada 2 bayt) | L |
| EQ yazma | `aa a2 <len16 LE> 03 <önayar> 00 00 00 00 30` + 8×`00` + 10×(`0a 01 <kazanç f32 LE> <frekans f32 LE>`) + `0a` | L |
| EQ önayarları | `00` kapalı, `01` jazz, `02` vocal, `03` bass, `06` club, `07` studio, `09` extreme-bass. Bantlar 32, 64, 125, 250, 500, 1000, 2000, 4000, 8000, 16000 Hz | L |
| Önayar kazançları (dB) | jazz `4 3 1 2.5 -1.5 -1.5 0 1 3 4`; vocal `-1.5 -3 -3 1 3.5 3.5 3 1.5 0 -1.5`; bass `4 4 3 2.5 .5 0 0 0 0 0`; club `2 1.5 1 0 0 0 0 1 1 2`; studio `-2 -1 -1 -.5 0 0 0 0 0 0`; extreme-bass `4 4.5 4.5 3.5 -1 0 0 2 2 0` | L |
| Düşük seste dinamik EQ | oku `aa 9e 01 01` (yük[1]); yaz `aa 9e 02 00 <0/1>` | L |
| Uzamsal ses | oku `aa 9d 01 01` (yük[1] açık, yük[2] kip); yaz `aa 9d 03 00 <0/1> <kip>`; kip 1 müzik, 2 film, 3 oyun | L |
| Voice Aware | oku `aa 98 01 01` (yük[1] düzey, yük[2] açık); yaz `aa 98 03 00 <düzey 1-3> <0/1>` | L |
| Tek basış döngüsü | oku `aa 77 02 01 ff` (yük[1:] TLV); yaz `aa 77 03 00 06 <x>`: `0b` ANC/Ambient, `09` üçü, `0d` Ambient/kapalı, `0c` ANC/kapalı | L |
| Otomatik oynat/duraklat | yaz `aa 35 01 <0/1>`; okuma belirtilmemiş | L |
| Kişisel ses yükseltme | oku `aa a0 01 01`; yaz `aa a0 07 00 01 <0/1> 02 <denge> 03 <kazanç 1-5>`; denge 100 = orta, 85-115 | L |
| Sol/sağ denge | oku `aa a8 01 01`; yaz `aa a8 05 00 01 <0/1> 02 <denge>`; 100 = orta | L |
| Sesli uyarı | oku `aa 93 01 04` (yanıt `05 <0/1>`); yaz `aa 93 02 03 <0/1>`; dil oku `aa 93 01 01` (yanıt `02 <dil>`, `01` İngilizce, `0b` İspanyolca) | L |
| Ses sınırlayıcı | oku `aa a5 01 01` (yük[2]); yaz `aa a5 03 00 01 <0/1>` | L |
| Otomatik kapanma | oku `aa 21 01 30`, yanıt komutu `22`: yük[10] açık, yük[11..12] dakika LE; yaz `aa 33 03 <0/1> <30/60/120> 00` | L |
| Seri no | `aa 94 01 01`; yük[1:] ASCII | L |

Yukarıdaki kısa çerçeveler jbl.py'deki kurucudan türetildi; kaynak bunları ham yakalama satırı olarak yayımlamıyor. Tek hazır sabit `aaa20201ff`. Test vektörü olarak kullanılırken "koddan türetildi" denmeli.

Yan etkili: Smart Audio & Video (`81`) yeniden bağlanmaya, sesli asistan (`77`+`34`) yeniden başlamaya yol açar; ilk sürümde alınmamalı. Seri no günlüğe yazılmamalı.

## B. JBL Tune 770NC ve 670NC (Airoha RACE, RFCOMM)

Sürücü: `Sources/JBLTuneAdapter.swift` (23.12.2026, 1.7 (21)); **Deneysel**, JBL anahtarıyla açılır, gerçek cihazda denenmedi. Alınan: gürültü modu, RACE pil isteği (yanıt vermezse macOS pili), yalnız 670NC'de ses sınırlayıcı. Bilerek alınmayan: ekolayzer (kalıcı belleğe yazan opak bloklar), kapatma, sesli uyarılar (yanıt durumu söylemiyor).

| Konu | Değer | Kaynak |
|---|---|---|
| Taşıma | Klasik Bluetooth RFCOMM, SDP adı `Airoha_APP`, kanal 21. SDP servis UUID'si belirtilmemiş | T |
| BLE kimliği | Adlar `JBL Tune 770NC-LE`, `JBL Tune 670NC-LE`; reklam servisi `5052494D-2DAB-0341-6972-6F6861424C45` | T |
| Çerçeve | `05 <tür> <len16 LE> <id16 LE> <yük>`; uzunluk id dahil. Tür `5A` komut, `5B` yanıt, `5C` olay, `5D` durum. Sağlama toplamı yok. Tek pakette birden çok çerçeve olabilir | T |
| Pil | Standart BLE Battery Service `180F` / `2A19`. 670NC'de tek okuma 0 geldi; kaynak 0 değerine güvenmiyor | T |
| Pil (RACE durum olayı) | `05 5D 05 00 D6 0C 00 00 46` = %70 | T test |
| ANC | `05 5A 06 00 06 0E 00 0A 01 00` | T |
| Ambient Aware | `05 5A 06 00 06 0E 00 0A 0A 04` | T |
| TalkThru | `05 5A 06 00 06 0E 00 0A 09 04` | T |
| Kapalı | `05 5A 04 00 06 0E 00 0B` (çelişki aşağıda) | T |
| Kip olayı | `05 5C 06 00 01 09 05 00 00 <kip>`; `00` kapalı, `01` ANC, `09` TalkThru, `0A` Ambient | T test |
| Ses sınırlayıcı | açık `05 5A 03 00 15 00 01`, kapalı `05 5A 03 00 15 00 00`; onay son baytı yineler. Yalnız 670NC'de denenmiş | T |
| Sesli uyarı | açık `05 5A 05 00 82 2C 09 00 00`, kapalı `05 5A 05 00 82 2C 09 00 FF`; onay durumu ayırt etmez. Yalnız 670NC | T |
| Yazma aralığı | Kaynak en az 0,5 sn bekliyor; `5B` onayı kip değişti demek değil, `5C` beklenmeli | T |

EQ: altı önayar, her biri 12 çerçevelik katsayı dizisi (JBLCompanion/Bluetooth/EqualizerPreset.swift). Bu nota alınmadı: uzun üretici DSP verisi, yalnız 670NC'de kulakla doğrulanmış, yarım gönderim tutarsız durum bırakabilir.

Çelişkiler:
- Kapalı kipi: README "Off has no working command on either model" der; NoiseControlCommander.swift ise çerçevenin 22.10.2026'da 770NC'de doğrulandığını söyler. Kod daha ayrıntılı, 670NC'de ayrıca denendiği yazmıyor.
- Test dosyasında `...0A 09 04` yorumu "ANC on" der; bu eski etiket, kaynak bunun TalkThru olduğunu sonradan düzeltmiş.
- Kaynak 670NC'de denenen ayarları 770NC için de "verified" sayıyor; bizde yalnız denenen modelde açılmalı.

Gönderilmemeli: uzaktan kapatma `05 5A 04 00 01 11 18 00` (kulaklığı gerçekten kapatır), belgelenmemiş RACE kimlikleri, firmware/NVRAM yazmaları.

Durum: Deneysel.
