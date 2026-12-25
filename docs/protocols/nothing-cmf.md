# CMF Buds Pro 2 — protokol notu

Yalnız CMF Buds Pro 2. Diğer Nothing ve CMF modelleri desteklenmiyor: doğrulanabilir bir kaynak bulunamadı. Uygulama: `Sources/CapturedAdapters.swift` (`CMFAdapter`): pil, gürültü modu, EQ ön ayarı, firmware (günlük). Özel EQ ve hareketler uygulanmadı.

Kaynak **N** (okundu 23.12.2026): https://github.com/arslanovngc/nada, `415eb848461126d9576febfbf8bd11ddcdc83b44`, MIT. Köken: "Every protocol detail is checked against real captures". Cihaz: CMF Buds Pro 2, firmware 1.0.1.74, Nothing X 3.10.3 yakalaması 30.11.2026, 322 çerçeve.
Uyarı: .gitignore "never commit captures or APKs" diyor ve katkı metni başka açık projelerin başvuru için okunabileceğini söylüyor. Çözülmüş uygulama kullanıldığına dair ifade bulunmadı. Diğer Nothing/CMF modelleri bu kaynakta denenmedi. Bizde denenmedi.

| Konu | Değer | Kaynak |
|---|---|---|
| Taşıma | RFCOMM, servis `aeac4a03-dff5-498f-843a-34487cf133eb`, kanal 15 (SDP'den okunmalı) | N |
| Çerçeve | `55 60 01 <komut u16 LE> <len u16 LE> <op id> <yük> <CRC16 LE>`. Toplu çerçeve bayrağı `00 01`, CRC yok | N |
| CRC | CRC-16/MODBUS. Telefon→kulaklık: başlık+yük. Kulaklık→telefon: **yalnız yük** (boş yük → `ff ff`) | N |
| Yanıt | İstek kimliğinden `8000` silinir, op id aynı. Bildirimler `E0xx`, op id 0 | N |
| Pil | istek `C007`; yanıt `4007`, bildirim `E001`: `<sayı> (<yuva> <düzey>)*`; yuva 2 sol, 3 sağ, 4 kutu; bit 7 şarj | N |
| ANC okuma | `C01E` yük `03`; yanıt `02 04 00 01 <kip> 00` (tek yanıt görülmüş, kaynak "tentative") | N |
| ANC yazma | `F00F` yük `01 <kip> 00`, onay `700F`, bildirim `E003` | N |
| ANC değerleri | 1 yüksek, 2 orta, 3 düşük, 4 uyarlanır, 5 kapalı, 7 şeffaf | N |
| EQ önayarı | oku `C050` → 1 bayt; yaz `F01D` yük `<id> 00`, onay `701D`. 0 Dirac Opteo, 1 Rock, 2 Electronic, 3 Pop, 4 Enhance Vocals, 5 Classical, 6 Custom | N |
| Özel EQ | yaz `F041`, okuma yanıtı `4044`; 53 bayt: `03`, ön kazanç f32, 3×(idx, kazanç, frekans, Q f32), 9×`00`. idx 0 = 140 Hz Q0.8; 1 = 980 Hz Q0.66; 2 = 3500 Hz Q1.0. Yazılan ön kazanç -max(0, kazançlar) ("tentative") | N |
| Hareketler | oku `C018` → `<sayı> (cihaz, bağlam, hareket, eylem)*`; yaz `F003`, yalnız değişen girişler. Cihaz 2 sol, 3 sağ, 4 kutu düğmesi; bağlam 1 normal, 9 çağrı | N |
| Hareket kodları | 1 tek, 2 çift, 3 üç, 7 basılı, 9 çift dokun-tut, `0A` çevirme | N |
| Eylem kodları | 1 yok, 2 oynat/duraklat, 8 geri, 9 ileri, `0A` üç gürültü kipi, `0B` asistan, `11` düşük gecikme, `12`/`13` ses +/-, `14` ANC+kapalı, `15` şeffaf+kapalı, `16` şeffaf+ANC, `17` ses çevirme, `19` mikrofon kapat, `1A` kapat/reddet | N |
| Firmware | `C042` → ASCII | N |
| Eşli cihazlar | `C028` yük `00` → `01 00 <sayı> (<bayrak> <adres LE 6B> <ad uzunluğu> <ad>)*`; bayrak bit `10` bağlı | N |

Test vektörleri (kaynağın testlerinden aynen):

| Anlam | Baytlar |
|---|---|
| Pil isteği | `55 60 01 07 c0 00 00 0f 2d 1b` |
| Pil yanıtı (100/100) | `55 60 01 07 40 05 00 0f 02 02 64 03 64 1c bc` |
| ANC okuma | `55 60 01 1e c0 01 00 10 03 90 d9` |
| ANC uyarlanır | `55 60 01 0f f0 03 00 1c 01 04 00 fc eb` |
| ANC yüksek | `55 60 01 0f f0 03 00 1d 01 01 00 fe 47` |
| ANC orta | `55 60 01 0f f0 03 00 1e 01 02 00 fe f3` |
| ANC onayı | `55 60 01 0f 70 00 00 1c ff ff` |
| ANC durumu kapalı (yük) | `02 04 00 01 05 00` |
| EQ Pop | `55 60 01 1d f0 02 00 0a 03 00 8a 5b` |
| EQ okuma | `55 60 01 50 c0 00 00 13 59 1e` |
| Firmware 1.0.1.74 | `55 60 01 42 40 08 00 0e 31 2e 30 2e 31 2e 37 34 d8 35` |
| Özel EQ tiz +1 | `55 60 01 41 f0 35 00 10 03 00 00 80 bf 01 00 00 00 00 00 00 75 44 c3 f5 28 3f 02 00 00 80 3f 00 c0 5a 45 00 00 80 3f 00 00 00 00 00 00 00 0c 43 cd cc 4c 3f 00 00 00 00 00 00 00 00 00 fc 0d` |

Gönderilmemeli: anlamı bilinmeyenler `F004`, `F070`, `FC21`, `FC22`, `C00E` dahil listelenen okunmamış komutlar; `7C22` toplu çerçeveleri. Kaynak sıfırlama/firmware komutu vermiyor. `F00A` saat eşitlemesi gerekli değil.
Seri no ve model dizgesi: kaynakta bulunamamış. Kulak içi algılama, düşük gecikme, ultra bas: belirsiz.

Durum: Deneysel.
