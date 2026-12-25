# Kulaklık destek listesi

`tools/build_support_list.py` üretir; elle düzenlemeyin. Kaynak veriler: `brands-data/*.json` ve `adapter-support.json`.

**55 marka, 430 model.** Gerçek cihazda denenen: 1 model (Sony WH-1000XM5). Ayar değiştirilebilen: 42, yalnız bilgi gösterilen: 5, yalnız günlüğe yazılan: 1, yalnız ortak katman: 382.

- **Ortak katman** her Bluetooth kulaklıkta vardır: bağlan/bırak, sesi Mac'e al, Mac ses düzeyi; macOS bildiriyorsa pil. Kulaklığın kendi ayarlarını değiştirmez.
- **Doğrulandı** yalnız kendi cihazımızda denenen modeldir. **Deneysel** satırlardaki işlevler o modelde bizim tarafımızdan denenmedi.
- **Kontrol kaynağı** protokol bilgisinin geldiği yer, **Ürün bilgisi** üreticinin sayfasıdır.
- "—" bilginin ya da işlevin olmadığını gösterir. Kulaklık özelliği sütununda eksik bir özellik, üretici kaynağında bulunamadığı anlamına da gelebilir.
- Fast Pair ve Sony dışındaki marka sürücüleri Ayarlar → Deneysel marka adaptörleri altından açılır.
- **DSEE** anahtarı yalnız TestFlight sürümünde gösterilir; App Store sürümünde gizlidir.

## Özet

| Marka | Model | Sürücü | Ayar değiştirilebilen | Yalnız bilgi | Yalnız günlük | Yalnız ortak katman |
|---|---|---|---|---|---|---|
| Sony | 19 | Sony | 19 | 0 | 0 | 0 |
| Apple | 11 | yok | 0 | 0 | 0 | 11 |
| Beats | 14 | yok | 0 | 0 | 0 | 14 |
| Bose | 15 | Bose (varsayılan kapalı) | 15 | 0 | 0 | 0 |
| Samsung | 13 | Samsung (varsayılan kapalı) | 0 | 4 | 0 | 9 |
| Sennheiser | 18 | Sennheiser (varsayılan kapalı) | 1 | 0 | 0 | 17 |
| Jabra | 20 | yok | 0 | 0 | 0 | 20 |
| Google Pixel Buds | 5 | yok | 0 | 0 | 0 | 5 |
| soundcore | 19 | yok | 0 | 0 | 0 | 19 |
| JBL | 15 | JBL (varsayılan kapalı) | 3 | 0 | 0 | 12 |
| Nothing | 20 | CMF (yalnız Buds Pro 2) (varsayılan kapalı) | 1 | 0 | 0 | 19 |
| Marshall | 11 | yok | 0 | 0 | 0 | 11 |
| Bang & Olufsen | 8 | yok | 0 | 0 | 0 | 8 |
| beyerdynamic | 10 | yok | 0 | 0 | 0 | 10 |
| Audio-Technica | 5 | yok | 0 | 0 | 0 | 5 |
| AKG | 5 | yok | 0 | 0 | 0 | 5 |
| Shure | 5 | yok | 0 | 0 | 0 | 5 |
| Skullcandy | 23 | yok | 0 | 0 | 0 | 23 |
| HUAWEI | 18 | Huawei (varsayılan kapalı) | 0 | 0 | 1 | 17 |
| Technics | 6 | Technics (varsayılan kapalı) | 0 | 1 | 0 | 5 |
| Xiaomi | 18 | REDMI (yalnız Buds 8 Pro) (varsayılan kapalı) | 1 | 0 | 0 | 17 |
| OnePlus | 9 | yok | 0 | 0 | 0 | 9 |
| 1MORE | 5 | yok | 0 | 0 | 0 | 5 |
| Amazfit (Zepp) | 1 | yok | 0 | 0 | 0 | 1 |
| Amazon (Echo Buds) | 1 | yok | 0 | 0 | 0 | 1 |
| Baseus | 6 | yok | 0 | 0 | 0 | 6 |
| boAt | 6 | yok | 0 | 0 | 0 | 6 |
| Bowers & Wilkins | 5 | yok | 0 | 0 | 0 | 5 |
| Denon | 4 | yok | 0 | 0 | 0 | 4 |
| EarFun | 6 | yok | 0 | 0 | 0 | 6 |
| Edifier | 6 | yok | 0 | 0 | 0 | 6 |
| final | 6 | yok | 0 | 0 | 0 | 6 |
| Focal | 2 | yok | 0 | 0 | 0 | 2 |
| Grado | 1 | yok | 0 | 0 | 0 | 1 |
| Haylou | 6 | yok | 0 | 0 | 0 | 6 |
| HONOR | 5 | yok | 0 | 0 | 0 | 5 |
| HyperX | 4 | yok | 0 | 0 | 0 | 4 |
| JLab | 6 | yok | 0 | 0 | 0 | 6 |
| LG | 1 | yok | 0 | 0 | 0 | 1 |
| Logitech | 4 | yok | 0 | 0 | 0 | 4 |
| Master & Dynamic | 6 | yok | 0 | 0 | 0 | 6 |
| Microsoft Surface | 3 | yok | 0 | 0 | 0 | 3 |
| Moondrop | 4 | yok | 0 | 0 | 0 | 4 |
| Motorola | 1 | yok | 0 | 0 | 0 | 1 |
| Noise | 6 | yok | 0 | 0 | 0 | 6 |
| OPPO | 6 | yok | 0 | 0 | 0 | 6 |
| Philips | 3 | yok | 0 | 0 | 0 | 3 |
| Poly (Plantronics) | 3 | yok | 0 | 0 | 0 | 3 |
| QCY | 6 | QCY (yalnız MeloBuds Pro) (varsayılan kapalı) | 1 | 0 | 0 | 5 |
| Razer | 5 | yok | 0 | 0 | 0 | 5 |
| realme | 7 | realme (yalnız Buds Air7 Pro) (varsayılan kapalı) | 1 | 0 | 0 | 6 |
| Shokz | 6 | yok | 0 | 0 | 0 | 6 |
| SoundPEATS | 6 | yok | 0 | 0 | 0 | 6 |
| TOZO | 4 | yok | 0 | 0 | 0 | 4 |
| UGREEN | 2 | yok | 0 | 0 | 0 | 2 |

## Sony

| Model | Kulaklığın özellikleri | Uygulamadan ayarlanan | Uygulamada gösterilen | Kontrol kaynağı | Ürün bilgisi | Test |
|---|---|---|---|---|---|---|
| Sony WH-1000XM2 | ANC, ortam sesi, çoklu bağlantı | ANC/ortam sesi, EQ, yanıt verdiği diğer ayarlar | pil, codec, yazılım sürümü | SonyHeadphonesClient issue 61 (kullanıcı bildirimi) | [1](https://helpguide.sony.net/mdr/wh1000xm2/v1/en/index.html) [2](https://helpguide.sony.net/mdr/wh1000xm2/v1/en/contents/TP0001513209.html) | Deneysel (kaynağın sahibi veya kullanıcısı denemiş) |
| Sony WH-1000XM3 | ANC, ortam sesi, uyarlanır, çoklu bağlantı | ANC/ortam sesi, ortam düzeyi, EQ, DSEE HX, dokunmatik panel, CUSTOM tuşu, otomatik kapanma, sesli bildirim, bağlantı önceliği, kapatma | pil, codec, yazılım sürümü | SonyHeadphonesClient `6d6296a` (MIT); docs/protocols/sony-models.md | [1](https://helpguide.sony.net/mdr/wh1000xm3/v1/en/print.pdf) | Deneysel (kaynağın sahibi veya kullanıcısı denemiş) |
| WH-1000XM4 | ANC, ortam sesi, uyarlanır, çoklu bağlantı, takma algılama | yanıt verdiği ayarlar (kaynakta özellik tablosu yok) | pil, codec, yazılım sürümü | SonyHeadphonesClient `6d6296a` (MIT); docs/protocols/sony-models.md | [1](https://helpguide.sony.net/mdr/wh1000xm4/v1/en/print.pdf) [2](https://helpguide.sony.net/mdr/wh1000xm4/v1/en/index.html) | Deneysel (kaynak listeliyor, ayrıntılı test yok) |
| WH-1000XM5 | ANC, ortam sesi, uyarlanır, çoklu bağlantı, takma algılama | ANC/ortam sesi, ortam düzeyi, EQ, DSEE, Speak-to-Chat, çoklu bağlantı, cihaz listesi ve kaynak değiştirme, NC/AMB tuşu, hızlı erişim, sesli asistan, çıkarınca duraklatma, otomatik kapanma, sesli bildirim, bağlantı önceliği, kapatma | pil, codec, yazılım sürümü | Kendi cihaz kaydı: docs/licensing/evidence/xm5-capture-2026-11-11.txt | [1](https://helpguide.sony.net/mdr/wh1000xm5/v1/en/print.pdf) [2](https://helpguide.sony.net/mdr/wh1000xm5/v1/en/index.html) [3](https://helpguide.sony.net/mdr/wh1000xm5/v1/tr/print.pdf) | **Doğrulandı** (kendi cihazımız). Dokunmatik panel ayarı gösterilmez: kulaklık (yazılım 2.5.1) paneli yaklaşık bir saniye sonra yeniden açıyor |
| WH-1000XM6 | ANC, ortam sesi, uyarlanır, çoklu bağlantı, takma algılama, Fast Pair | ANC/ortam sesi, otomatik ortam sesi, EQ, Speak-to-Chat, çoklu bağlantı, dokunmatik panel, NC/AMB tuşu, sesli asistan, kapatma | pil, codec, yazılım sürümü | SonyHeadphonesClient `6d6296a` (MIT); docs/protocols/sony-models.md | [1](https://helpguide.sony.net/mdr/2984/v1/en/print.pdf) [2](https://helpguide.sony.net/mdr/2984/v1/en/index.html) [3](https://support.google.com/android/answer/9417604) | Deneysel (kaynağın sahibi veya kullanıcısı denemiş) |
| Sony WF-1000XM3 | ANC, ortam sesi, uyarlanır, takma algılama | yalnız kulaklığın yanıt verdiği ayarlar | pil, yazılım sürümü, codec | SonyHeadphonesClient `6d6296a` (MIT); docs/protocols/sony-models.md | [1](https://helpguide.sony.net/mdr/wf1000xm3/v1/en/print.pdf) | Deneysel (model için kaynak yok) |
| WF-1000XM4 | ANC, ortam sesi, uyarlanır, çoklu bağlantı, takma algılama | yalnız kulaklığın yanıt verdiği ayarlar | pil, yazılım sürümü, codec | SonyHeadphonesClient `6d6296a` (MIT); docs/protocols/sony-models.md | [1](https://helpguide.sony.net/mdr/wf1000xm4/v1/en/print.pdf) [2](https://helpguide.sony.net/mdr/wf1000xm4/v1/en/index.html) | Deneysel (model için kaynak yok) |
| WF-1000XM5 | ANC, ortam sesi, uyarlanır, çoklu bağlantı, takma algılama, Fast Pair | ANC/ortam sesi, EQ, DSEE, Speak-to-Chat, çoklu bağlantı, aramada kendi sesini duyma, çıkarınca duraklatma, otomatik kapanma, sesli bildirim, kapatma | sol/sağ/kutu pili, codec, yazılım sürümü | SonyHeadphonesClient `6d6296a` (MIT); docs/protocols/sony-models.md | [1](https://helpguide.sony.net/mdr/2963/v1/en/print.pdf) [2](https://helpguide.sony.net/mdr/2963/v1/en/index.html) [3](https://helpguide.sony.net/mdr/2963/v1/tr/print.pdf) [4](https://support.google.com/android/answer/9417604) | Deneysel (kaynağın sahibi veya kullanıcısı denemiş) |
| WF-1000XM6 | ANC, ortam sesi, uyarlanır, çoklu bağlantı, takma algılama, Fast Pair | ANC/ortam sesi, DSEE, Speak-to-Chat, çoklu bağlantı, kapatma | sol/sağ/kutu pili, codec, yazılım sürümü | SonyHeadphonesClient `6d6296a` (MIT); docs/protocols/sony-models.md | [1](https://helpguide.sony.net/mdr/2985/v1/en/print.pdf) [2](https://helpguide.sony.net/mdr/2985/v1/en/index.html) [3](https://support.google.com/android/answer/9417604) | Deneysel (kaynağın sahibi veya kullanıcısı denemiş). Kaynakta EQ eksik |
| LinkBuds S | ANC, ortam sesi, uyarlanır, çoklu bağlantı, takma algılama, Fast Pair | yalnız kulaklığın yanıt verdiği ayarlar | pil, yazılım sürümü, codec | SonyHeadphonesClient `6d6296a` (MIT); docs/protocols/sony-models.md | [1](https://helpguide.sony.net/mdr/linkbudss/v1/en/print.pdf) [2](https://helpguide.sony.net/mdr/linkbudss/v1/en/index.html) [3](https://helpguide.sony.net/mdr/linkbudss/v1/tr/print.pdf) [4](https://support.google.com/android/answer/9417604) | Deneysel (model için kaynak yok) |
| LinkBuds Fit | ANC, ortam sesi, uyarlanır, çoklu bağlantı, takma algılama, Fast Pair | yalnız kulaklığın yanıt verdiği ayarlar | pil, yazılım sürümü, codec | SonyHeadphonesClient `6d6296a` (MIT); docs/protocols/sony-models.md | [1](https://helpguide.sony.net/mdr/2975/v1/en/print.pdf) [2](https://helpguide.sony.net/mdr/2975/v1/en/index.html) [3](https://support.google.com/android/answer/9417604) | Deneysel (model için kaynak yok) |
| LinkBuds Open | çoklu bağlantı, takma algılama, Fast Pair | EQ, DSEE, Speak-to-Chat, çıkarınca duraklatma, sesli bildirim, kapatma | sol/sağ/kutu pili, yazılım sürümü | SonyHeadphonesClient `6d6296a` (MIT); docs/protocols/sony-models.md | [1](https://helpguide.sony.net/mdr/2964/v1/en/print.pdf) [2](https://helpguide.sony.net/mdr/2964/v1/en/index.html) [3](https://support.google.com/android/answer/9417604) | Deneysel (kaynağın sahibi veya kullanıcısı denemiş) |
| Sony LinkBuds Clip | çoklu bağlantı | 10 bantlı EQ, DSEE, çoklu bağlantı, bağlantı önceliği, sesli bildirim, kapatma | sol/sağ/kutu pili, codec, yazılım sürümü | SonyHeadphonesClient `6d6296a` (MIT); docs/protocols/sony-models.md | [1](https://helpguide.sony.net/mdr/2999/v1/en/print.pdf) [2](https://www.sony.co.uk/headphones/gallery) | Deneysel (kaynağın sahibi veya kullanıcısı denemiş). Dinleme modları uygulanmadı |
| WH-CH720N | ANC, ortam sesi, uyarlanır, çoklu bağlantı | ANC/ortam sesi, EQ, kapatma | pil, codec, yazılım sürümü | SonyHeadphonesClient `6d6296a` (MIT); docs/protocols/sony-models.md | [1](https://helpguide.sony.net/mdr/2966/v1/en/print.pdf) [2](https://helpguide.sony.net/mdr/2966/v1/en/index.html) [3](https://helpguide.sony.net/mdr/2966/v1/tr/print.pdf) | Deneysel (kaynağın sahibi veya kullanıcısı denemiş) |
| Sony WH-XB910N | ANC, ortam sesi, uyarlanır, çoklu bağlantı | yalnız kulaklığın yanıt verdiği ayarlar | pil, yazılım sürümü, codec | SonyHeadphonesClient `6d6296a` (MIT); docs/protocols/sony-models.md | [1](https://helpguide.sony.net/mdr/whxb910n/v1/en/print.pdf) | Deneysel (model için kaynak yok) |
| Sony WF-C510 | ortam sesi, çoklu bağlantı | ortam sesi, EQ, çoklu bağlantı, kapatma | sol/sağ/kutu pili, codec, yazılım sürümü | SonyHeadphonesClient `6d6296a` (MIT); docs/protocols/sony-models.md | [1](https://helpguide.sony.net/mdr/2982/v1/en/print.pdf) | Deneysel (kaynağın sahibi veya kullanıcısı denemiş) |
| Sony WF-C700N | ANC, ortam sesi, uyarlanır, çoklu bağlantı | ANC/ortam sesi, EQ, DSEE, çoklu bağlantı, bağlantı önceliği, otomatik kapanma, sesli bildirim, kapatma | sol/sağ/kutu pili, codec, yazılım sürümü | SonyHeadphonesClient `6d6296a` (MIT); docs/protocols/sony-models.md | [1](https://helpguide.sony.net/mdr/2968/v1/en/print.pdf) [2](https://helpguide.sony.net/mdr/2968/v1/tr/contents/TP1000784540.html) [3](https://helpguide.sony.net/mdr/2968/v1/tr/contents/TP1000785223.html) [4](https://helpguide.sony.net/mdr/2968/v1/tr/contents/TP1001273509.html) [5](https://www.sony.co.uk/headphones/products/wf-c700n/spec) | Deneysel (kaynağın sahibi veya kullanıcısı denemiş). Yazılım 2.0.5 ANC komutunu kabul edip uygulamıyor; 2.0.7'de düzeltilmiş |
| Sony WF-C710N | ANC, ortam sesi, uyarlanır, çoklu bağlantı, takma algılama | yalnız kulaklığın yanıt verdiği ayarlar | pil, yazılım sürümü, codec | SonyHeadphonesClient `6d6296a` (MIT); docs/protocols/sony-models.md | [1](https://helpguide.sony.net/mdr/2986/v1/en/print.pdf) [2](https://www.sony.co.uk/headphones/products/wf-c710n/spec) [3](https://www.sony.co.uk/headphones/products/wf-c710n?sku=wfc710np.ce7) | Deneysel (model için kaynak yok) |
| ULT WEAR | ANC, ortam sesi, uyarlanır, çoklu bağlantı, takma algılama | yalnız kulaklığın yanıt verdiği ayarlar | pil, yazılım sürümü, codec | SonyHeadphonesClient `6d6296a` (MIT); docs/protocols/sony-models.md | [1](https://helpguide.sony.net/mdr/2981/v1/en/print.pdf) [2](https://helpguide.sony.net/mdr/2981/v1/en/index.html) | Deneysel (model için kaynak yok) |

## Apple

| Model | Kulaklığın özellikleri | Uygulamadan ayarlanan | Uygulamada gösterilen | Kontrol kaynağı | Ürün bilgisi | Test |
|---|---|---|---|---|---|---|
| AirPods 4 | takma algılama | — | — | — | [1](https://support.apple.com/en-us/121203) [2](https://support.apple.com/en-us/109525) [3](https://support.apple.com/en-us/108786) [4](https://support.apple.com/tr-tr/108786) [5](https://support.apple.com/en-us/guide/airpods/dev57e5b7e58/web) | Deneysel (yalnız ortak katman) |
| AirPods 4 with Active Noise Cancellation | ANC, ortam sesi, uyarlanır, takma algılama | — | — | — | [1](https://support.apple.com/en-us/121204) [2](https://support.apple.com/en-us/109525) [3](https://support.apple.com/en-us/guide/airpods/dev9812f5cc3/web) [4](https://support.apple.com/tr-tr/guide/airpods/dev9812f5cc3/web) [5](https://support.apple.com/en-us/108786) [6](https://support.apple.com/tr-tr/108786) [7](https://support.apple.com/en-us/guide/airpods/dev57e5b7e58/web) | Deneysel (yalnız ortak katman) |
| AirPods 5 | ANC, ortam sesi, uyarlanır, takma algılama | — | — | — | [1](https://www.apple.com/airpods-5/specs/) [2](https://www.apple.com/newsroom/2026/09/apple-introduces-airpods-5-with-best-in-class-open-ear-active-noise-cancellation/) [3](https://support.apple.com/en-us/109525) [4](https://support.apple.com/en-us/guide/airpods/dev9812f5cc3/web) [5](https://support.apple.com/tr-tr/guide/airpods/dev9812f5cc3/web) [6](https://support.apple.com/en-us/108786) [7](https://support.apple.com/tr-tr/108786) [8](https://support.apple.com/en-us/guide/airpods/dev57e5b7e58/web) | Deneysel (yalnız ortak katman) |
| AirPods 5 with Wireless Charging Case | ANC, ortam sesi, uyarlanır, takma algılama | — | — | — | [1](https://www.apple.com/airpods-5/specs/) [2](https://support.apple.com/en-us/109525) [3](https://support.apple.com/en-us/guide/airpods/dev9812f5cc3/web) [4](https://support.apple.com/tr-tr/guide/airpods/dev9812f5cc3/web) [5](https://support.apple.com/en-us/108786) [6](https://support.apple.com/tr-tr/108786) [7](https://support.apple.com/en-us/guide/airpods/dev57e5b7e58/web) | Deneysel (yalnız ortak katman) |
| AirPods Pro 2 (Lightning or USB-C MagSafe Charging Case) | ANC, ortam sesi, uyarlanır, takma algılama | — | — | — | [1](https://support.apple.com/en-us/111851) [2](https://support.apple.com/en-us/111834) [3](https://support.apple.com/en-us/109525) [4](https://support.apple.com/en-us/guide/airpods/dev9812f5cc3/web) [5](https://support.apple.com/tr-tr/guide/airpods/dev9812f5cc3/web) [6](https://support.apple.com/en-us/guide/airpods/dev9f2bcc0ad/web) [7](https://support.apple.com/en-us/108786) [8](https://support.apple.com/tr-tr/108786) [9](https://support.apple.com/en-us/guide/airpods/dev57e5b7e58/web) | Deneysel (yalnız ortak katman) |
| AirPods Pro 3 | ANC, ortam sesi, uyarlanır, takma algılama | — | — | — | [1](https://support.apple.com/en-us/125135) [2](https://www.apple.com/airpods-pro/specs/) [3](https://support.apple.com/en-us/109525) [4](https://support.apple.com/en-us/guide/airpods/dev9812f5cc3/web) [5](https://support.apple.com/tr-tr/guide/airpods/dev9812f5cc3/web) [6](https://support.apple.com/en-us/guide/airpods/dev9f2bcc0ad/web) [7](https://support.apple.com/en-us/108786) [8](https://support.apple.com/tr-tr/108786) [9](https://support.apple.com/en-us/guide/airpods/dev57e5b7e58/web) | Deneysel (yalnız ortak katman) |
| AirPods Max (Lightning 2020 / USB-C 2024) | ANC, ortam sesi, takma algılama | — | — | — | [1](https://support.apple.com/en-us/121205) [2](https://support.apple.com/en-us/109525) [3](https://support.apple.com/en-us/guide/airpods/dev9812f5cc3/web) [4](https://support.apple.com/tr-tr/guide/airpods/dev9812f5cc3/web) [5](https://support.apple.com/en-us/104983) [6](https://support.apple.com/tr-tr/104983) [7](https://support.apple.com/en-us/guide/airpods/dev3e3e8821d/web) | Deneysel (yalnız ortak katman) |
| AirPods Max 2 | ANC, ortam sesi, uyarlanır, takma algılama | — | — | — | [1](https://www.apple.com/airpods-max/specs/) [2](https://www.apple.com/newsroom/2026/03/apple-introduces-airpods-max-2-powered-by-h2/) [3](https://support.apple.com/en-us/109525) [4](https://support.apple.com/en-us/guide/airpods/dev9812f5cc3/web) [5](https://support.apple.com/tr-tr/guide/airpods/dev9812f5cc3/web) [6](https://support.apple.com/en-us/104983) [7](https://support.apple.com/tr-tr/104983) [8](https://support.apple.com/en-us/guide/airpods/dev3e3e8821d/web) | Deneysel (yalnız ortak katman) |
| AirPods 2 | dinleme modu bilgisi yok | — | — | — | [1](https://support.apple.com/en-us/111856) | Deneysel (yalnız ortak katman) |
| AirPods 3 | dinleme modu bilgisi yok, takma algılama | — | — | — | [1](https://support.apple.com/en-us/111863) | Deneysel (yalnız ortak katman) |
| AirPods Pro (1st generation) | ANC, ortam sesi | — | — | — | [1](https://support.apple.com/en-us/111861) | Deneysel (yalnız ortak katman) |

## Beats

| Model | Kulaklığın özellikleri | Uygulamadan ayarlanan | Uygulamada gösterilen | Kontrol kaynağı | Ürün bilgisi | Test |
|---|---|---|---|---|---|---|
| Beats Studio Pro | ANC, ortam sesi, Fast Pair | — | Fast Pair açılırsa: pil, yazılım sürümü, ANC durumu | — | [1](https://www.beatsbydre.com/headphones/studio-pro-wireless) [2](https://support.apple.com/guide/beats/use-beatsstudiopro-dev9148780ba/26/web/26) [3](https://support.apple.com/tr-tr/guide/beats/use-beatsstudiopro-dev9148780ba/26/web/26) [4](https://support.apple.com/guide/beats/devc8a939c17/web) [5](https://support.apple.com/guide/beats/aside/dev77a53661e/26/web/26) [6](https://support.apple.com/guide/beats/aside/dev48cd72543/26/web/26) [7](https://support.apple.com/guide/beats/dev1695611e8/web) | Deneysel (yalnız ortak katman) |
| Beats Solo 4 | Fast Pair | — | Fast Pair açılırsa: pil, yazılım sürümü, ANC durumu | — | [1](https://www.beatsbydre.com/headphones/solo4-wireless) [2](https://support.apple.com/guide/beats/use-beatssolo4-dev484e78f99/26/web/26) [3](https://support.apple.com/guide/beats/pair-beats-dev46c519179/26/web/26) [4](https://support.apple.com/guide/beats/devc8a939c17/web) [5](https://support.apple.com/guide/beats/aside/dev77a53661e/26/web/26) | Deneysel (yalnız ortak katman) |
| Beats Solo Buds | Fast Pair | — | Fast Pair açılırsa: pil, yazılım sürümü, ANC durumu | — | [1](https://www.beatsbydre.com/earbuds/solo-buds) [2](https://support.apple.com/guide/beats/use-beatssolobuds-dev9529a95f9/26/web/26) [3](https://support.apple.com/guide/beats/pair-beats-dev46c519179/26/web/26) [4](https://support.apple.com/tr-tr/guide/beats/pair-beats-dev46c519179/26/web/26) [5](https://support.apple.com/guide/beats/devc8a939c17/web) [6](https://support.apple.com/guide/beats/aside/dev77a53661e/26/web/26) | Deneysel (yalnız ortak katman) |
| Beats Studio Buds + | ANC, ortam sesi, Fast Pair | — | Fast Pair açılırsa: pil, yazılım sürümü, ANC durumu | — | [1](https://www.beatsbydre.com/earbuds/studio-buds-plus-wireless-noise-cancelling) [2](https://support.apple.com/guide/beats/use-beats-studiobuds-dev9b90b5e73/26/web/26) [3](https://support.apple.com/guide/beats/pair-beats-dev46c519179/26/web/26) [4](https://support.apple.com/guide/beats/devc8a939c17/web) [5](https://support.apple.com/guide/beats/aside/dev77a53661e/26/web/26) [6](https://support.apple.com/guide/beats/aside/dev48cd72543/26/web/26) | Deneysel (yalnız ortak katman) |
| Powerbeats Pro 2 | ANC, ortam sesi, takma algılama | — | — | — | [1](https://www.beatsbydre.com/earbuds/powerbeats-pro-2) [2](https://support.apple.com/guide/beats/use-powerbeatspro2-dev1b2a821db/26/web/26) [3](https://support.apple.com/tr-tr/guide/beats/use-powerbeatspro2-dev1b2a821db/26/web/26) [4](https://support.apple.com/guide/beats/pair-beats-dev46c519179/26/web/26) [5](https://support.apple.com/guide/beats/devc8a939c17/web) [6](https://support.apple.com/guide/beats/aside/dev48cd72543/26/web/26) [7](https://support.apple.com/guide/beats/aside/dev77a53661e/26/web/26) | Deneysel (yalnız ortak katman) |
| Beats Fit Pro | ANC, ortam sesi, takma algılama | — | — | — | [1](https://www.beatsbydre.com/earbuds/beats-fit-pro) [2](https://support.apple.com/guide/beats/use-beatsfitpro-or-powerbeatsfit-dev6f7b5266d/26/web/26) [3](https://support.apple.com/guide/beats/pair-beats-dev46c519179/26/web/26) [4](https://support.apple.com/guide/beats/devc8a939c17/web) [5](https://support.apple.com/guide/beats/aside/dev48cd72543/26/web/26) [6](https://support.apple.com/guide/beats/aside/dev77a53661e/26/web/26) | Deneysel (yalnız ortak katman) |
| Powerbeats Fit | ANC, ortam sesi, takma algılama | — | — | — | [1](https://www.beatsbydre.com/earbuds/powerbeats-fit) [2](https://support.apple.com/guide/beats/use-beatsfitpro-or-powerbeatsfit-dev6f7b5266d/web) [3](https://support.apple.com/guide/beats/about-charging-and-playback-time-devc8a939c17/web) [4](https://support.apple.com/guide/beats/switch-beats-between-apple-devices-devee8a2c156/web) [5](https://support.apple.com/guide/beats/pair-beats-dev46c519179/web) | Deneysel (yalnız ortak katman) |
| Beats 360 | ANC, ortam sesi, Fast Pair | — | Fast Pair açılırsa: pil, yazılım sürümü, ANC durumu | — | [1](https://support.apple.com/guide/beats/use-beats-360-ew8rpn8weury/web) [2](https://support.apple.com/guide/beats/about-charging-and-playback-time-devc8a939c17/web) [3](https://support.apple.com/guide/beats/switch-beats-between-apple-devices-devee8a2c156/web) [4](https://support.apple.com/guide/beats/pair-beats-dev46c519179/web) | Deneysel (yalnız ortak katman) |
| Beats Studio3 Wireless | ANC | — | — | — | [1](https://www.beatsbydre.com/support/headphones/studio-wireless) [2](https://www.beatsbydre.com/content/dam/beats-support/apac/studio3-wireless-quick-start-guide-apac.pdf) [3](https://www.beatsbydre.com/headphones/studio3-wireless) | Deneysel (yalnız ortak katman) |
| Beats Solo3 Wireless | dinleme modu bilgisi yok | — | — | — | [1](https://support.apple.com/en-us/102326) | Deneysel (yalnız ortak katman) |
| Beats Solo Pro | ANC, ortam sesi | — | — | — | [1](https://www.beatsbydre.com/support/headphones/solo-pro) [2](https://www.apple.com/ie/shop/product/MRJ82ZM/A/beats-solo-pro-wireless-noise-cancelling-headphones-grey) | Deneysel (yalnız ortak katman) |
| Beats Studio Buds | ANC, ortam sesi | — | — | — | [1](https://www.beatsbydre.com/support/earbuds/studio-buds) | Deneysel (yalnız ortak katman) |
| Powerbeats Pro | dinleme modu bilgisi yok | — | — | — | [1](https://www.beatsbydre.com/support/earbuds/powerbeats-pro) [2](https://support.apple.com/en-ca/102258) | Deneysel (yalnız ortak katman) |
| Beats Flex | dinleme modu bilgisi yok | — | — | — | [1](https://www.beatsbydre.com/au/earbuds/beats-flex) [2](https://support.apple.com/guide/beats/which-beats-do-i-have-dev1695611e8/web) | Deneysel (yalnız ortak katman) |

## Bose

| Model | Kulaklığın özellikleri | Uygulamadan ayarlanan | Uygulamada gösterilen | Kontrol kaynağı | Ürün bilgisi | Test |
|---|---|---|---|---|---|---|
| QuietComfort Ultra Headphones (2nd Gen) | ANC, ortam sesi, çoklu bağlantı, takma algılama, Fast Pair | dinleme modu, EQ, ses kaynağı | pil, gürültü engelleme düzeyi | bosectl `d712d95` (MIT); docs/protocols/bose.md | [1](https://www.bose.com/p/headphones/bose-quietcomfort-ultra-headphones-2nd-gen/QCUH2-HEADPHONEARN.html) [2](https://assets.bosecreative.com/m/25e14a61f0feef02/original/897194_OG_QCUH2-HEADPHONEARN_EN.pdf) [3](https://www.bose.com/pressroom/bose-unveils-the-next-generation-of-the-quietcomfort-ultra-headphones) | Deneysel (kaynak listeliyor, ayrıntılı test yok). Bulut doğrulaması isteyen ayarlar gönderilmez |
| QuietComfort Ultra Headphones | ANC, ortam sesi, çoklu bağlantı, takma algılama, Fast Pair | dinleme modu, EQ, ses kaynağı | pil, gürültü engelleme düzeyi | bosectl `d712d95` (MIT); docs/protocols/bose.md | [1](https://www.bose.com/p/headphones/bose-quietcomfort-ultra-headphones/QCUH-HEADPHONEARN.html) [2](https://assets.bosecreative.com/m/8f024ac3c0159c1/original/884885_OG_QCUH-HEADPHONEARN_en.pdf) [3](https://www.bose.com/pressroom/bose-announces-new-quietcomfort-ultra-headphones-and-earbuds) | Deneysel (kaynak listeliyor, ayrıntılı test yok). Bulut doğrulaması isteyen ayarlar gönderilmez |
| QuietComfort Ultra Earbuds (2nd Gen) | ANC, ortam sesi, çoklu bağlantı, takma algılama, Fast Pair | dinleme modu, EQ, ses kaynağı | pil, gürültü engelleme düzeyi | bosectl `d712d95` (MIT); docs/protocols/bose.md | [1](https://www.bose.com/p/earbuds/bose-quietcomfort-ultra-earbuds-2nd-gen/QCUE2-HEADPHONEIN.html) [2](https://assets.bosecreative.com/m/36b7ddda21b6edfd/original/898447_OG_QCUE2-HEADPHONEIN_EN.pdf) [3](https://www.bose.com/pressroom/bose-announces-the-quietcomfort-ultra-earbuds-2nd-gen) | Deneysel (kaynak listeliyor, ayrıntılı test yok). Bulut doğrulaması isteyen ayarlar gönderilmez |
| QuietComfort Ultra Earbuds | ANC, ortam sesi, çoklu bağlantı, takma algılama, Fast Pair | dinleme modu, EQ, ses kaynağı | pil, gürültü engelleme düzeyi | bosectl `d712d95` (MIT); docs/protocols/bose.md | [1](https://www.bose.co.uk/p/earbuds/bose-quietcomfort-ultra-earbuds/QCUE-HEADPHONEIN.html) [2](https://assets.bosecreative.com/m/51931c9822b3f4f4/original/885502_OG_QCUE-HEADPHONEIN_ml.pdf) [3](https://www.bose.com/pressroom/bose-announces-new-quietcomfort-ultra-headphones-and-earbuds) | Deneysel (kaynak listeliyor, ayrıntılı test yok). Bulut doğrulaması isteyen ayarlar gönderilmez |
| QuietComfort Headphones | ANC, ortam sesi, çoklu bağlantı | dinleme modu, EQ, ses kaynağı | pil, gürültü engelleme düzeyi | bosectl `d712d95` (MIT); docs/protocols/bose.md | [1](https://www.bose.com/p/headphones/quietcomfort-acoustic-noise-cancelling-headphones/QC-HEADPHONEARN.html) [2](https://assets.bosecreative.com/m/4579082941b4e207/original/885443_OG_QC-HEADPHONEARN_en.pdf) [3](https://www.bose.com/pressroom/bose-announces-new-quietcomfort-ultra-headphones-and-earbuds) | Deneysel (kaynak listeliyor, ayrıntılı test yok). Bulut doğrulaması isteyen ayarlar gönderilmez |
| QuietComfort 45 | ANC, ortam sesi, çoklu bağlantı | dinleme modu, EQ, ses kaynağı | pil, gürültü engelleme düzeyi | bosectl `d712d95` (MIT); docs/protocols/bose.md | [1](https://www.bose.com/p/headphones/bose-quietcomfort-45-headphones/QC45-HEADPHONEARN.html) [2](https://assets.bosecreative.com/m/59a9456630858ca6/original/869288_og_quietcomfort-45_ml.pdf) [3](https://www.bose.com/pressroom/bose-introduces-quietcomfort-45) | Deneysel (kaynak listeliyor, ayrıntılı test yok). Bulut doğrulaması isteyen ayarlar gönderilmez |
| Bose Noise Cancelling Headphones 700 | ANC, ortam sesi, çoklu bağlantı | dinleme modu, EQ, ses kaynağı | pil, gürültü engelleme düzeyi | bosectl `d712d95` (MIT); docs/protocols/bose.md | [1](https://assets.bosecreative.com/m/49261efac1f18f33/original/827452_OG_NC700-HEADPHONEARN_enUS.pdf) | Deneysel (kaynak listeliyor, ayrıntılı test yok). Bulut doğrulaması isteyen ayarlar gönderilmez |
| QuietComfort Earbuds II | ANC, ortam sesi, takma algılama | dinleme modu, EQ, ses kaynağı | pil, gürültü engelleme düzeyi | bosectl `d712d95` (MIT); docs/protocols/bose.md | [1](https://assets.bosecreative.com/m/745107c24879581d/original/875097_og_bose-quietcomfort-earbuds-ii_ml.pdf) [2](https://www.bose.com/pressroom/quietcomfort-earbuds-ii) | Deneysel (model için kaynak yok). Kaynak bu modeli anmıyor; yanıt vermeyen ayar kullanılamaz |
| QuietComfort 35 II | dinleme modu bilgisi yok | dinleme modu, EQ, ses kaynağı | pil, gürültü engelleme düzeyi | bosectl `d712d95` (MIT); docs/protocols/bose.md | [1](https://support.bose.com/article/quietcomfort-35-ii-specifications) | Deneysel (model için kaynak yok). Kaynak bu modeli anmıyor; yanıt vermeyen ayar kullanılamaz |
| QuietComfort 35 (I) | dinleme modu bilgisi yok | ANC (yüksek, düşük, kapalı) | pil | bose-utility-python `6260fbc`, bose-macos-utility `a4c919f` (MIT); docs/protocols/bose-qc35.md | [1](https://support.bose.com/article/qc35-headphonearn-charging-your-headphones---ka08c000001bujtaaa) | Deneysel (kaynağın sahibi veya kullanıcısı denemiş). ANC, kulaklığın 3.0.3 yazılımıyla gözlendi; 1.0.6'da yok |
| QuietComfort Earbuds (2020) | ANC, ortam sesi | dinleme modu, EQ, ses kaynağı | pil, gürültü engelleme düzeyi | bosectl `d712d95` (MIT); docs/protocols/bose.md | [1](https://www.bose.com/pressroom/bose-introduces-quietcomfort-earbuds-and-sport-earbuds) | Deneysel (model için kaynak yok). Kaynak bu modeli anmıyor; yanıt vermeyen ayar kullanılamaz |
| Sport Earbuds | dinleme modu bilgisi yok | dinleme modu, EQ, ses kaynağı | pil, gürültü engelleme düzeyi | bosectl `d712d95` (MIT); docs/protocols/bose.md | [1](https://www.bose.com/pressroom/bose-introduces-quietcomfort-earbuds-and-sport-earbuds) | Deneysel (model için kaynak yok). Kaynak bu modeli anmıyor; yanıt vermeyen ayar kullanılamaz |
| Ultra Open Earbuds | dinleme modu bilgisi yok, çoklu bağlantı | dinleme modu, EQ, ses kaynağı | pil, gürültü engelleme düzeyi | bosectl `d712d95` (MIT); docs/protocols/bose.md | [1](https://www.bose.com/p/earbuds/bose-ultra-open-earbuds/ULT-HEADPHONEOPN.html) | Deneysel (model için kaynak yok). Kaynak bu modeli anmıyor; yanıt vermeyen ayar kullanılamaz |
| Ultra Open Earbuds (2nd Gen) | dinleme modu bilgisi yok | dinleme modu, EQ, ses kaynağı | pil, gürültü engelleme düzeyi | bosectl `d712d95` (MIT); docs/protocols/bose.md | [1](https://www.bose.com/p/earbuds/bose-ultra-open-earbuds-2nd-gen/ULT2-HEADPHONEOPN.html) | Deneysel (model için kaynak yok). Kaynak bu modeli anmıyor; yanıt vermeyen ayar kullanılamaz |
| QuietComfort SC Headphones | ANC, ortam sesi, çoklu bağlantı | dinleme modu, EQ, ses kaynağı | pil, gürültü engelleme düzeyi | bosectl `d712d95` (MIT); docs/protocols/bose.md | [1](https://www.bose.com/p/headphones/bose-quietcomfort-sc-headphones/QCSC-HEADPHONEARN.html) | Deneysel (model için kaynak yok). Kaynak bu modeli anmıyor; yanıt vermeyen ayar kullanılamaz |

## Samsung

| Model | Kulaklığın özellikleri | Uygulamadan ayarlanan | Uygulamada gösterilen | Kontrol kaynağı | Ürün bilgisi | Test |
|---|---|---|---|---|---|---|
| Galaxy Buds3 Pro | ANC, ortam sesi, uyarlanır, takma algılama | — | — | — | [1](https://www.samsung.com/uk/audio-sound/galaxy-buds/galaxy-buds3-pro-silver-sm-r630nzaaeua/) [2](https://downloadcenter.samsung.com/content/UM/202410/20241031153230962/R530_R630_UG_CA_ENG_D4.pdf) [3](https://downloadcenter.samsung.com/content/UM/202507/20250715141035883/SM-R530_R630_UG_EU_Eng_Rev.1.4_250625.pdf) [4](https://downloadcenter.samsung.com/content/UM/202507/20250715141035883/SM-R530_R630_UG_MEA_Tur_Rev.1.4_250709.pdf) [5](https://www.samsung.com/tr/support/model/SM-R630NZAATUR/) [6](https://www.samsung.com/us/support/answer/ANS10003394/) | Deneysel (yalnız ortak katman) |
| Galaxy Buds3 | ANC, takma algılama | — | — | — | [1](https://www.samsung.com/uk/audio-sound/galaxy-buds/galaxy-buds3-silver-sm-r530nzaaeua/) [2](https://downloadcenter.samsung.com/content/UM/202410/20241031153230962/R530_R630_UG_CA_ENG_D4.pdf) [3](https://downloadcenter.samsung.com/content/UM/202507/20250715141035883/SM-R530_R630_UG_MEA_Tur_Rev.1.4_250709.pdf) | Deneysel (yalnız ortak katman) |
| Galaxy Buds3 FE | ANC, ortam sesi | — | — | — | [1](https://www.samsung.com/uk/audio-sound/galaxy-buds/galaxy-buds3-fe-grey-sm-r420nzaaeua/) [2](https://news.samsung.com/global/samsung-introduces-galaxy-buds3-fe-with-iconic-design-enhanced-sound-and-galaxy-ai-integration) [3](https://www.samsung.com/us/support/answer/ANS10003393/) | Deneysel (yalnız ortak katman) |
| Galaxy Buds FE | ANC, ortam sesi, takma algılama | — | — | — | [1](https://www.samsung.com/ca/audio-sound/galaxy-buds/galaxy-buds-fe-graphite-sm-r400nzaaxac/) [2](https://downloadcenter.samsung.com/content/UM/202505/20250508153518260/SM-R400N_UM_EU_Eng_Rev.1.1_250428.pdf) [3](https://downloadcenter.samsung.com/content/UM/202505/20250508153518260/SM-R400N_UM_MEA_Tur_Rev.1.1_250508.pdf) [4](https://www.samsung.com/tr/support/model/SM-R400NZAATUR/) [5](https://news.samsung.com/global/samsung-galaxy-s23-fe-galaxy-tab-s9-fe-and-galaxy-buds-fe-bring-standout-features-to-even-more-users) | Deneysel (yalnız ortak katman) |
| Galaxy Buds2 Pro | ANC, ortam sesi, takma algılama | — | — | — | [1](https://www.samsung.com/uk/business/audio-sound/galaxy-buds/galaxy-buds2-pro-graphite-sm-r510nzaaeua/) [2](https://downloadcenter.samsung.com/content/UM/202209/20220915160109332/SM-R510_UM_EU_Eng_Rev.1.0_220915.pdf) [3](https://downloadcenter.samsung.com/content/UM/202210/20221017161540574/SM-R510_UM_MEA_Tur_Rev.1.0_220929.pdf) [4](https://www.samsung.com/tr/support/model/SM-R510NZAATUR/) [5](https://www.samsung.com/at/support/mobile-devices/galaxy-buds2-pro-vs-buds2-vs-buds-pro/) [6](https://news.samsung.com/global/editorial-galaxy-buds2-pro-three-key-features-of-samsungs-top-of-the-line-earbuds-you-dont-want-to-miss) | Deneysel (yalnız ortak katman) |
| Galaxy Buds2 | ANC, ortam sesi, takma algılama | — | — | — | [1](https://www.samsung.com/in/audio-sound/galaxy-buds/galaxy-buds2-graphite-sm-r177nzkainu/) [2](https://downloadcenter.samsung.com/content/UM/202108/20210813101112196/SM-R177_UM_EU_Eng_Rev.1.0_210809.pdf) [3](https://downloadcenter.samsung.com/content/UM/202108/20210818161700081/SM-R177_UM_MEA_Tur_Rev.1.0_210813.pdf) [4](https://www.samsung.com/tr/support/model/SM-R177NZKATUR/) [5](https://www.samsung.com/at/support/mobile-devices/galaxy-buds2-pro-vs-buds2-vs-buds-pro/) [6](https://news.samsung.com/global/galaxy-history-%E2%91%A1-evolution-of-the-galaxy-buds-series-listening-innovation-that-eliminated-wires) | Deneysel (yalnız ortak katman) |
| Samsung Galaxy Buds Pro (SM-R190) | ANC, ortam sesi, takma algılama | — | sol/sağ/kutu pili | GalaxyBuds-BatteryLevel `e01596e` (MIT); docs/protocols/samsung.md | [1](https://org.downloadcenter.samsung.com/downloadfile/ContentsFile.aspx?CDSite=UNI_UK&OriginYN=N&ModelType=N&ModelName=SM-R190&CttFileID=8170363&CDCttType=UM&VPath=UM%2F202106%2F20210603110459508%2FSM-R190_UM_EU_Eng_Rev.1.1_210603.pdf) [2](https://news.samsung.com/global/meet-galaxy-buds-pro-epic-sound-for-every-moment) [3](https://www.samsung.com/uk/business/audio-sound/galaxy-buds/galaxy-buds-pro-r190-sm-r190nzkaeua/) | Deneysel (kaynak listeliyor, ayrıntılı test yok) |
| Samsung Galaxy Buds Live (SM-R180) | ANC, takma algılama | — | sol/sağ/kutu pili | GalaxyBuds-BatteryLevel `e01596e` (MIT); docs/protocols/samsung.md | [1](https://org.downloadcenter.samsung.com/downloadfile/ContentsFile.aspx?CDSite=UNI_UK&OriginYN=N&ModelType=N&ModelName=SM-R180&CttFileID=7789655&CDCttType=UM&VPath=UM%2F202008%2F20200814102929569%2FSM-R180_UM_EU_Eng_Rev.1.1_200814.pdf) [2](https://news.samsung.com/global/galaxy-watch3-and-galaxy-buds-live-now-available) [3](https://www.samsung.com/ie/business/audio-sound/galaxy-buds/galaxy-buds-live-r180-sm-r180nznaeua/) | Deneysel (kaynak listeliyor, ayrıntılı test yok) |
| Samsung Galaxy Buds+ (SM-R175) | ortam sesi, takma algılama | — | sol/sağ/kutu pili | GalaxyBuds-BatteryLevel `e01596e` (MIT); docs/protocols/samsung.md | [1](https://org.downloadcenter.samsung.com/downloadfile/ContentsFile.aspx?CDSite=UNI_UK&OriginYN=N&ModelType=N&ModelName=SM-R175&CttFileID=7758877&CDCttType=UM&VPath=UM%2F202007%2F20200716144946114%2FSM-R175_UM_EU_Eng_Rev.1.2_200714.pdf) [2](https://news.samsung.com/us/galaxy-buds-plus-unpacked2020-experience-sound-new-way/) [3](https://www.samsung.com/es/business/audio-sound/galaxy-buds/galaxy-buds-plus-r175-sm-r175nzwaeu2/) [4](https://www.samsung.com/ca/support/mobile-devices/galaxy-buds-differences/) | Deneysel (kaynak listeliyor, ayrıntılı test yok) |
| Samsung Galaxy Buds (SM-R170) | ortam sesi, takma algılama | — | sol/sağ pili | GalaxyBuds-BatteryLevel `e01596e` (MIT); docs/protocols/samsung.md | [1](https://org.downloadcenter.samsung.com/downloadfile/ContentsFile.aspx?CDSite=UNI_PH&OriginYN=N&ModelType=N&ModelName=SM-R170&CttFileID=7703699&CDCttType=UM&VPath=UM%2F202005%2F20200512111754813%2FSM-R170_UM_EU_Eng_Rev.1.2_200508.pdf) [2](https://news.samsung.com/global/samsung-introduces-three-new-wearables-for-balanced-and-connected-living) [3](https://www.samsung.com/ca/support/mobile-devices/galaxy-buds-differences/) | Deneysel (kaynak listeliyor, ayrıntılı test yok) |
| Galaxy Buds4 Pro | ANC, ortam sesi, uyarlanır | — | — | — | [1](https://www.samsung.com/us/audio-sound/galaxy-buds4-pro/) [2](https://www.samsung.com/in/audio-sound/galaxy-buds/galaxy-buds4-pro-black-sm-r640nzkainu/) | Deneysel (yalnız ortak katman) |
| Galaxy Buds4 | ANC, ortam sesi, uyarlanır | — | — | — | [1](https://www.samsung.com/us/audio-sound/galaxy-buds4/) [2](https://www.samsung.com/in/audio-sound/galaxy-buds/galaxy-buds4-black-sm-r540nzkainu/) | Deneysel (yalnız ortak katman) |
| Galaxy Buds Core | ANC, ortam sesi | — | — | — | [1](https://www.samsung.com/in/audio-sound/galaxy-buds/galaxy-buds-core-black-sm-r410nzkainu/) | Deneysel (yalnız ortak katman) |

## Sennheiser

| Model | Kulaklığın özellikleri | Uygulamadan ayarlanan | Uygulamada gösterilen | Kontrol kaynağı | Ürün bilgisi | Test |
|---|---|---|---|---|---|---|
| MOMENTUM 4 Wireless | ANC, uyarlanır, ortam sesi | ANC, ortam sesi, uyarlanır ANC, rüzgâr azaltma, bas güçlendirme, 5 bantlı EQ | pil, model, yazılım sürümü | momentum-anc `cc9d4a1`, omarchy-momentum4 `3710f15` (MIT); docs/protocols/sennheiser.md | [1](https://support.sennheiser-hearing.com/hc/en-us/articles/37791406604189-MOMENTUM-4-Wireless-Specifications) [2](https://support.sennheiser-hearing.com/hc/en-us/articles/34973152956061-Will-the-ANC-Transparent-Hearing-feature-be-affected-by-windy-conditions) | Deneysel (kaynağın sahibi veya kullanıcısı denemiş) |
| MOMENTUM True Wireless 4 | ANC, ortam sesi, çoklu bağlantı | — | — | — | [1](https://support.sennheiser-hearing.com/hc/en-us/articles/37818069144221-MOMENTUM-True-Wireless-4-Specifications) [2](https://us.sennheiser-hearing.com/pages/mtw4-faq) | Deneysel (yalnız ortak katman) |
| ACCENTUM Wireless | ANC | — | — | — | [1](https://support.sennheiser-hearing.com/hc/en-us/articles/37817763029789-ACCENTUM-Wireless-Specifications) | Deneysel (yalnız ortak katman) |
| ACCENTUM Plus Wireless | ANC, uyarlanır, ortam sesi, çoklu bağlantı, takma algılama | — | — | — | [1](https://support.sennheiser-hearing.com/hc/en-us/articles/37817890197021-ACCENTUM-Plus-Wireless-Specifications) [2](https://us.sennheiser-hearing.com/products/accentum-plus) [3](https://cdn.shopify.com/s/files/1/0322/8962/0101/files/ACCENTUM_Plus_Manual_TR.pdf) | Deneysel (yalnız ortak katman) |
| ACCENTUM Open | — | — | — | — | [1](https://support.sennheiser-hearing.com/hc/en-us/articles/37845317107997-ACCENTUM-Open-Specifications) | Deneysel (yalnız ortak katman) |
| CX Plus True Wireless | — | — | — | — | [1](https://newsroom.sennheiser.com/cx-plus-true-wireless-superior-sound-no-compromise-oq5uhc) | Deneysel (yalnız ortak katman) |
| MOMENTUM 3 Wireless | ANC, ortam sesi, takma algılama | — | — | — | [1](https://newsroom.sennheiser.com/a-third-generation-of-superior-sound-258396) | Deneysel (yalnız ortak katman) |
| MOMENTUM True Wireless 2 | ANC, ortam sesi, takma algılama | — | — | — | [1](https://newsroom.sennheiser.com/earbuds-that-put-sound-first-298607) [2](https://sg.sennheiser-hearing.com/blogs/stories/sennheiser-momentum-true-wireless-2-improved-listening-experience) | Deneysel (yalnız ortak katman) |
| MOMENTUM True Wireless 3 | ANC, ortam sesi, uyarlanır | — | — | — | [1](https://global.sennheiser-hearing.com/products/momentum-true-wireless-3) [2](https://cdn.sennheiser-hearing.com/product-documents/product-downloads/momentum-true-wireless-3/instruction_manual/Instruction_Manual_MOMENTUM_True_Wireless_3.pdf) | Deneysel (yalnız ortak katman) |
| MOMENTUM True Wireless 5 | ANC, ortam sesi, uyarlanır, çoklu bağlantı | — | — | — | [1](https://us.sennheiser-hearing.com/products/momentum-true-wireless-5) | Deneysel (yalnız ortak katman) |
| MOMENTUM 5 Wireless | ANC, ortam sesi, uyarlanır | — | — | — | [1](https://us.sennheiser-hearing.com/products/momentum-5-wireless) [2](https://cdn.sennheiser-hearing.com/product-documents/product-downloads/momentum-5-wireless/1779187603497-MOMENTUM-5_Manual_EN.pdf) | Deneysel (yalnız ortak katman) |
| MOMENTUM Sport | ANC, ortam sesi, uyarlanır | — | — | — | [1](https://eu.sennheiser-hearing.com/en-at/products/momentum-sport) [2](https://mx.sennheiser-hearing.com/products/momentum-sport-refurbished) | Deneysel (yalnız ortak katman) |
| HDB 630 | ANC, ortam sesi, uyarlanır | — | — | — | [1](https://us.sennheiser-hearing.com/products/hdb-630) | Deneysel (yalnız ortak katman) |
| ACCENTUM True Wireless | ANC, ortam sesi | — | — | — | [1](https://ae.sennheiser-hearing.com/products/accentum-true-wireless) | Deneysel (yalnız ortak katman) |
| HD 450BT | ANC | — | — | — | [1](https://global.sennheiser-hearing.com/products/hd-450bt) [2](https://cdn.sennheiser-hearing.com/product-documents/product-downloads/hd-450bt/Instruction%20manual%20HD%20450BT/Instruction_manual_HD_450BT.pdf) | Deneysel (yalnız ortak katman) |
| HD 350BT | dinleme modu bilgisi yok | — | — | — | [1](https://global.sennheiser-hearing.com/products/hd-350bt) | Deneysel (yalnız ortak katman) |
| PXC 550-II Wireless | ANC | — | — | — | [1](https://cdn.sennheiser-hearing.com/product-documents/product-downloads/pxc-550-ii-wireless/instruction_manual/Instruction_manual_PXC_550_II.pdf) [2](https://global.sennheiser-hearing.com/products/pxc-550-ii-wireless) | Deneysel (yalnız ortak katman) |
| CX True Wireless | dinleme modu bilgisi yok | — | — | — | [1](https://global.sennheiser-hearing.com/collections/over-ear-headphones/products/cx-true-wireless) | Deneysel (yalnız ortak katman) |

## Jabra

| Model | Kulaklığın özellikleri | Uygulamadan ayarlanan | Uygulamada gösterilen | Kontrol kaynağı | Ürün bilgisi | Test |
|---|---|---|---|---|---|---|
| Jabra Elite 10 Gen 2 | ANC, ortam sesi, çoklu bağlantı, takma algılama, Fast Pair | — | Fast Pair açılırsa: pil, yazılım sürümü, ANC durumu | — | [1](https://www.jabra.com/supportpages/jabra-elite-10-gen-2) [2](https://www.jabra.com/_/media/Jabra_VXi_Product-Documentation/Jabra-Elite-10-Gen2/User-Manuals/RevD/Jabra-Elite10-Gen2-User-Manual_EN_English_RevD.pdf) [3](https://www.jabra.com/_/media/Jabra_VXi_Product-Documentation/Jabra-Elite-10-Gen2/User-Manuals/RevD/Jabra-Elite10-Gen2-User-Manual_TR_Turkish_RevD.pdf) [4](https://www.jabra.com/_/media/Jabra_VXi_Product-Documentation/Jabra-Elite-10-Gen2/Technical-specifications/RevA/EN-Jabra-Elite-10-G2-Tech-Specs-A4-WEB-240524.pdf) [5](https://www.jabra.com/_/media/Jabra_VXi_Product-Documentation/Jabra-Elite-10-Gen2/Technical-specifications/RevA/TR-Jabra-Elite-10-G2-Tech-Specs-A4-WEB-240524.pdf) [6](https://www.jabra.com/_/media/Jabra_VXi_Product-Documentation/Jabra-Elite-10-Gen2/Datasheets/RevB/EN-Jabra-Elite-10-Gen-2-Data-sheet-A4-180225_WEB.pdf) | Deneysel (yalnız ortak katman) |
| Jabra Elite 8 Active Gen 2 | ANC, ortam sesi, çoklu bağlantı, takma algılama, Fast Pair | — | Fast Pair açılırsa: pil, yazılım sürümü, ANC durumu | — | [1](https://www.jabra.com/en-sg/supportpages/jabra-elite-8-active-gen-2) [2](https://www.jabra.com/_/media/Jabra_VXi_Product-Documentation/Jabra-Elite-8-Active-Gen2/User-Manuals/RevD/Jabra-Elite8-Active-Gen2-User-Manual_EN_English_RevD.pdf) [3](https://www.jabra.com/_/media/Jabra_VXi_Product-Documentation/Jabra-Elite-8-Active-Gen2/User-Manuals/RevD/Jabra-Elite8-Active-Gen2-User-Manual_TR_Turkish_RevD.pdf) [4](https://www.jabra.com/_/media/Jabra_VXi_Product-Documentation/Jabra-Elite-8-Active-Gen2/Technical-specifications/RevA/EN-Jabra-Elite-8-Active-G2-Tech-Specs-A4-WEB-240524.pdf) [5](https://www.jabra.com/_/media/Jabra_VXi_Product-Documentation/Jabra-Elite-8-Active-Gen2/Datasheets/RevB/EN-Jabra-Elite-8-Active-Gen-2-Data-sheet-A4-180225_WEB.pdf) | Deneysel (yalnız ortak katman) |
| Jabra Elite 5 | ANC, ortam sesi, çoklu bağlantı, takma algılama, Fast Pair | — | Fast Pair açılırsa: pil, yazılım sürümü, ANC durumu | — | [1](https://www.jabra.com/en-gb/supportpages/jabra-elite-5) [2](https://www.jabra.com/_/media/Jabra_VXi_Product-Documentation/Jabra-Elite-5/User-Manuals/RevA/Jabra-Elite-5-User-Manual_EN_English_RevB_TCO.pdf) [3](https://www.jabra.com/_/media/Jabra_VXi_Product-Documentation/Jabra-Elite-5/User-Manuals/RevA/Jabra-Elite-5-User-Manual_TR_Turkish_RevA.pdf) [4](https://www.jabra.com/_/media/Jabra_VXi_Product-Documentation/Jabra-Elite-5/Technical-specifications/RevA/EN-Jabra-Elite-5-Tech-sheet-A4-Web-200622.pdf) [5](https://www.jabra.com/_/media/Jabra_VXi_Product-Documentation/Jabra-Elite-5/Datasheets/RevA/EN-Jabra-Elite-5-Data-sheet-A4-WEB-150822.pdf) | Deneysel (yalnız ortak katman) |
| Jabra Elite 4 | ANC, ortam sesi, çoklu bağlantı, Fast Pair | — | Fast Pair açılırsa: pil, yazılım sürümü, ANC durumu | — | [1](https://www.jabra.com/supportpages/jabra-elite-4) [2](https://www.jabra.com/_/media/Jabra_VXi_Product-Documentation/Jabra-Elite-4/User-Manuals/RevC/Jabra-Elite-4-User-Manual_EN_English_RevC.pdf) [3](https://www.jabra.com/_/media/Jabra_VXi_Product-Documentation/Jabra-Elite-4/User-Manuals/RevC/Jabra-Elite-4-User-Manual_TR_Turkish_RevC.pdf) [4](https://www.jabra.com/_/media/Jabra_VXi_Product-Documentation/Jabra-Elite-4/Technical-specifications/RevA/EN-Jabra-Elite-4-tech-sheets-070323-Web.pdf) [5](https://www.jabra.com/_/media/Jabra_VXi_Product-Documentation/Jabra-Elite-4/Datasheets/RevB/EN-Jabra-Elite-4-Data-Sheet-A4-231123-WEB.pdf) | Deneysel (yalnız ortak katman) |
| Jabra Evolve2 85 | ANC, ortam sesi, çoklu bağlantı, takma algılama | — | — | — | [1](https://www.jabra.com/supportpages/jabra-evolve2-85) [2](https://www.jabra.com/_/media/Jabra_VXi_Product-Documentation/Jabra-Evolve2-85/User-Manuals/RevI/Jabra-Evolve2-85-User-manual_EN_English_RevI.pdf) [3](https://www.jabra.com/_/media/Jabra_VXi_Product-Documentation/Jabra-Evolve2-85/User-Manuals/RevI/Jabra-Evolve2-85-User-manual_TR_Turkish_RevI.pdf) [4](https://www.jabra.com/_/media/Jabra_VXi_Product-Documentation/Jabra-Evolve2-85/Technical-specifications/RevE/EN-Jabra-Evolve2-85-Techsheet-A4-WEB-270624.pdf) | Deneysel (yalnız ortak katman) |
| Jabra Elite 85h | ANC, ortam sesi | — | — | — | [1](https://www.jabra.com/_/media/Jabra_VXi_Product-Documentation/Jabra-Elite-85h/Technical-specifications/RevE/Jabra-Elite-85h-Techsheet-A4-WEB.pdf) [2](https://www.jabra.com/_/media/Jabra_VXi_Product-documentation/Jabra-elite-85H/User-Manuals/RevC/Jabra-Elite-85h-User-Manual_EN_English_revC.pdf) | Deneysel (yalnız ortak katman) |
| Jabra Elite 85t | ANC, çoklu bağlantı | — | — | — | [1](https://www.jabra.com/_/media/Jabra_VXi_Product-Documentation/Jabra-Elite-85t/Standard/Technical-specifications/RevD/Jabra-Elite-85t-Tech-sheet-A4-EN-Web-310321.pdf) [2](https://www.jabra.com/_/media/Jabra_VXi_Product-Documentation/Jabra-Elite-85t/User-Manuals/RevC/Jabra-Elite-85t-User-Manual_EN_English_RevC.pdf) | Deneysel (yalnız ortak katman) |
| Jabra Elite 75t | ANC, çoklu bağlantı | — | — | — | [1](https://www.jabra.com/_/media/Jabra_VXi_Product-Documentation/Jabra-Elite-75t/Standard/Technical-specifications/RevB/Jabra-Elite-75t-Techsheet-A4-130520.pdf) [2](https://www.jabra.com/_/media/Jabra_VXi_Product-Documentation/Jabra-Elite-75t/User-Manuals/RevB/Jabra-Elite-75t-WLC-User-Manual_ANC_EN_English_RevB.pdf) | Deneysel (yalnız ortak katman) |
| Jabra Elite Active 75t | dinleme modu bilgisi yok | — | — | — | [1](https://www.jabra.com/_/media/Jabra_VXi_Product-Documentation/Jabra-Elite-Active-75t/Standard/Technical-specifications/RevC/Jabra-Elite-Active-75t-Techspec-A4-MySound-Screen-270220.pdf) | Deneysel (yalnız ortak katman) |
| Jabra Elite 7 Pro | ANC, ortam sesi, çoklu bağlantı | — | — | — | [1](https://www.jabra.com/_/media/Jabra_VXi_Product-Documentation/Jabra-Elite-7-Pro/User-Manuals/RevA/Jabra-Elite7-Pro-User-Manual_EN_English_RevA.pdf) [2](https://www.jabra.com/_/media/Jabra_VXi_Product-Documentation/Jabra-Elite-7-Pro/Standard/Technical-specifications/RevC/EN-Jabra-Elite-7-Pro-Tech-sheet-A4-Web-070222.pdf) | Deneysel (yalnız ortak katman) |
| Jabra Elite 7 Active | ANC, ortam sesi | — | — | — | [1](https://www.jabra.com/_/media/Jabra_VXi_Product-Documentation/Jabra-Elite-7-Active/Standard/Technical-specifications/RevB/Elite-7-Active-Tech-sheet-A4-Print-231121.pdf) | Deneysel (yalnız ortak katman) |
| Jabra Elite 3 | dinleme modu bilgisi yok | — | — | — | [1](https://www.jabra.com/_/media/Jabra_VXi_Product-Documentation/Jabra-Elite-3/Technical-specifications/RevB/EN-Jabra-Elite-3-Tech-Specs-A4-Web-090222.pdf) [2](https://www.jabra.com/_/media/Jabra_VXi_Product-Documentation/Jabra-Elite-3/Datasheets/RevB/EN-Jabra-Elite-3-Data-Sheet-A4-Web-041121.pdf) | Deneysel (yalnız ortak katman) |
| Jabra Elite 4 Active | ANC, ortam sesi | — | — | — | [1](https://www.jabra.com/_/media/Jabra_VXi_Product-Documentation/Jabra-Elite-4-Active/Technical-specifications/RevA/tech_specs,-d-,jabra_elite_4_active,-d-,en-us,-d-,20211112.pdf) | Deneysel (yalnız ortak katman) |
| Jabra Elite 10 | ANC, çoklu bağlantı | — | — | — | [1](https://www.jabra.com/_/media/Jabra_VXi_Product-Documentation/Jabra-Elite-10/Datasheets/RevA/EN-Jabra-Elite-10-Data-sheet-A4-WEB-090823.pdf) | Deneysel (yalnız ortak katman) |
| Jabra Elite 8 Active | ANC | — | — | — | [1](https://www.jabra.com/_/media/Jabra_VXi_Product-Documentation/Jabra-Elite-8-Active/Technical-specifications/RevA/EN-Jabra-Elite-8-Active-Tech-Sheet-A4-Web-160823.pdf) | Deneysel (yalnız ortak katman) |
| Jabra Evolve2 75 | ANC, ortam sesi | — | — | — | [1](https://www.jabra.com/_/media/Jabra_VXi_Product-Documentation/Jabra-Evolve2-75/Technical-specifications/RevD/Jabra-Evolve2-75-Tech-Spechs-230924.pdf) | Deneysel (yalnız ortak katman) |
| Jabra Evolve2 65 | dinleme modu bilgisi yok | — | — | — | [1](https://www.jabra.com/_/media/Jabra_VXi_Product-Documentation/Jabra-Evolve2-65/Technical-specifications/RevD/EN-Jabra-Evolve2-65-Techsheet-A4-291021_WEB.pdf) | Deneysel (yalnız ortak katman) |
| Jabra Evolve2 65 Flex | ANC, ortam sesi | — | — | — | [1](https://www.jabra.com/_/media/Jabra_VXi_Product-Documentation/Jabra-Evolve2-65-Flex/User-Manuals/RevD/Jabra-Evolve2-65-Flex_User-Manual_EN_English_RevD.pdf) | Deneysel (yalnız ortak katman) |
| Jabra Evolve2 55 | ANC | — | — | — | [1](https://www.jabra.com/_/media/Jabra_VXi_Product-Documentation/Jabra-Evolve2-55/Technical-specifications/RevC/Jabra-Evolve2-55-Tech-Spechs-230924.pdf) | Deneysel (yalnız ortak katman) |
| Jabra Evolve2 Buds | ANC, ortam sesi, çoklu bağlantı | — | — | — | [1](https://www.jabra.com/_/media/Jabra_VXi_Product-Documentation/Jabra-Evolve2-Buds/User-Manuals/RevC/Jabra-Evolve2-Buds-User-Manual_EN_English_RevD_TCO.pdf) | Deneysel (yalnız ortak katman) |

## Google Pixel Buds

| Model | Kulaklığın özellikleri | Uygulamadan ayarlanan | Uygulamada gösterilen | Kontrol kaynağı | Ürün bilgisi | Test |
|---|---|---|---|---|---|---|
| Pixel Buds Pro | ANC, ortam sesi, çoklu bağlantı, takma algılama, Fast Pair | — | Fast Pair açılırsa: pil, yazılım sürümü, ANC durumu | — | [1](https://support.google.com/googlepixelbuds/answer/7544332?hl=en) [2](https://support.google.com/googlepixelbuds/answer/12312672?hl=en) [3](https://support.google.com/googlepixelbuds/answer/12319417?hl=en) [4](https://support.google.com/googlepixelbuds/answer/7558528?hl=en) [5](https://support.google.com/googlepixelbuds/answer/9642984?hl=en) [6](https://blog.google/products-and-platforms/devices/pixel/pixel-buds-pro-io-2022/) | Deneysel (yalnız ortak katman) |
| Pixel Buds Pro 2 | ANC, ortam sesi, uyarlanır, çoklu bağlantı, takma algılama, Fast Pair | — | Fast Pair açılırsa: pil, yazılım sürümü, ANC durumu | — | [1](https://support.google.com/googlepixelbuds/answer/7544332?hl=en) [2](https://support.google.com/googlepixelbuds/answer/10595435?hl=en) [3](https://support.google.com/googlepixelbuds/answer/12312672?hl=en) [4](https://support.google.com/googlepixelbuds/answer/12319417?hl=en) [5](https://support.google.com/googlepixelbuds/answer/7558528?hl=en) [6](https://support.google.com/googlepixelbuds/answer/9642984?hl=en) [7](https://blog.google/products-and-platforms/devices/pixel/google-pixel-buds-pro-2/) [8](https://blog.google/products-and-platforms/devices/pixel/google-pixel-buds-mbg-2026/) | Deneysel (yalnız ortak katman) |
| Pixel Buds A-Series | takma algılama, Fast Pair | — | Fast Pair açılırsa: pil, yazılım sürümü, ANC durumu | — | [1](https://support.google.com/googlepixelbuds/answer/7544332?hl=en) [2](https://support.google.com/googlepixelbuds/answer/12319417?hl=en) [3](https://support.google.com/googlepixelbuds/answer/7558528?hl=en) [4](https://support.google.com/googlepixelbuds/answer/9642984?hl=en) [5](https://blog.google/products/pixel-buds/introducing-a-series/) | Deneysel (yalnız ortak katman) |
| Pixel Buds 2a | ANC, ortam sesi, çoklu bağlantı, takma algılama, Fast Pair | — | Fast Pair açılırsa: pil, yazılım sürümü, ANC durumu | — | [1](https://support.google.com/googlepixelbuds/answer/7544332?hl=en) [2](https://support.google.com/googlepixelbuds/answer/10595435?hl=en) [3](https://support.google.com/googlepixelbuds/answer/12312672?hl=en) [4](https://support.google.com/googlepixelbuds/answer/12319417?hl=en) [5](https://support.google.com/googlepixelbuds/answer/7558528?hl=en) [6](https://support.google.com/googlepixelbuds/answer/9642984?hl=en) [7](https://blog.google/products-and-platforms/devices/pixel/google-pixel-buds-2a/) | Deneysel (yalnız ortak katman) |
| Pixel Buds (2nd gen, 2020) | dinleme modu bilgisi yok | — | — | — | [1](https://support.google.com/googlepixelbuds/answer/7544332?hl=en) | Deneysel (yalnız ortak katman) |

## soundcore

| Model | Kulaklığın özellikleri | Uygulamadan ayarlanan | Uygulamada gösterilen | Kontrol kaynağı | Ürün bilgisi | Test |
|---|---|---|---|---|---|---|
| Liberty 4 Pro | ANC, ortam sesi, çoklu bağlantı, takma algılama, Fast Pair | — | Fast Pair açılırsa: pil, yazılım sürümü, ANC durumu | — | [1](https://service.soundcore.com/article-description/soundcore-Liberty-4-Pro-User-Guide-A3954) [2](https://salesforce-knowledge-download.s3.us-west-2.amazonaws.com/000021411/en_US/000021411.pdf) [3](https://service.soundcore.com/product-description/a08J1000000YCVxIAO) | Deneysel (yalnız ortak katman) |
| Liberty 4 NC | ANC, ortam sesi, uyarlanır, çoklu bağlantı, takma algılama | — | — | — | [1](https://service.soundcore.com/eu/product-description/a085g0000050HmJAAU) [2](https://service.soundcore.com/article-description/A3947-Liberty-4-NC-User-Manual) [3](https://salesforce-knowledge-download.s3.us-west-2.amazonaws.com/000012513/en_US/000012513.pdf) [4](https://service.soundcore.com/article-description/Liberty-4-NC) [5](https://salesforce-knowledge-download.s3.us-west-2.amazonaws.com/000012512/en_US/000012512.pdf) | Deneysel (yalnız ortak katman) |
| Space One | ANC, ortam sesi, uyarlanır, çoklu bağlantı, takma algılama, Fast Pair | — | Fast Pair açılırsa: pil, yazılım sürümü, ANC durumu | — | [1](https://service.soundcore.com/product-description/a085g0000050T0bAAE) [2](https://salesforce-knowledge-download.s3.us-west-2.amazonaws.com/000014218/en_US/000014218.pdf) [3](https://service.soundcore.com/article-description/A3035-Space-One-User-Manual) [4](https://service.soundcore.com/article-description/How-to-Enable-Multipoint-Connection-Feature-of-Space-One) [5](https://service.soundcore.com/article-description/How-to-Switch-Ambient-Sound-Modes) | Deneysel (yalnız ortak katman) |
| Space Q45 | ANC, ortam sesi, uyarlanır, çoklu bağlantı | — | — | — | [1](https://service.soundcore.com/product-description/a085g000004xixSAAQ) [2](https://salesforce-knowledge-download.s3.us-west-2.amazonaws.com/000009263/en_US/000009263.pdf) [3](https://service.soundcore.com/article-description/User-Manual-for-Space-Q45) [4](https://service.soundcore.com/eu/article-description/soundcore-Space-Q45-Headphones-FAQ) | Deneysel (yalnız ortak katman) |
| Life Q30 | ANC, ortam sesi, çoklu bağlantı | — | — | — | [1](https://service.soundcore.com/product-description/a085g000000NlxKAAS) [2](https://service.soundcore.com/article-description/A3930-Life-Q30) [3](https://salesforce-knowledge-download.s3.us-west-2.amazonaws.com/000004670/en_US/000004670.pdf) | Deneysel (yalnız ortak katman) |
| Space A40 | ANC, ortam sesi, uyarlanır, çoklu bağlantı | — | — | — | [1](https://service.soundcore.com/product-description/a085g000004xit5AAA) [2](https://service.soundcore.com/article-description/User-manual-for-A3936) [3](https://salesforce-knowledge-download.s3.us-west-2.amazonaws.com/000009262/en_US/000009262.pdf) | Deneysel (yalnız ortak katman) |
| AeroFit Pro | çoklu bağlantı | — | — | — | [1](https://service.soundcore.com/product-description/a085g00000BdDZOAA3) [2](https://service.soundcore.com/article-description/A3871-soundcore-AeroFit-Pro-Multilingual-User-Manual) [3](https://salesforce-knowledge-download.s3.us-west-2.amazonaws.com/000014657/en_US/000014657.pdf) | Deneysel (yalnız ortak katman) |
| Liberty 5 | ANC, ortam sesi, çoklu bağlantı | — | — | — | [1](https://www.soundcore.com/products/a3957-liberty-5-tws-earbuds) [2](https://service.soundcore.com/article-description/soundcore-Liberty-5-User-Guide-A3957) [3](https://service.soundcore.com/article-description/soundcore-Liberty-5-Earbuds-FAQ) | Deneysel (yalnız ortak katman) |
| Liberty 4 | ANC, ortam sesi, çoklu bağlantı, takma algılama | — | — | — | [1](https://www.soundcore.com/products/liberty-4-a3953z11) | Deneysel (yalnız ortak katman) |
| Space One Pro | ANC, çoklu bağlantı | — | — | — | [1](https://www.soundcore.com/products/a3062-noise-cancelling-headphones) [2](https://service.soundcore.com/article-description/soundcore-Space-One-Pro-User-Guide-A3062) | Deneysel (yalnız ortak katman) |
| Life Q20 | ANC | — | — | — | [1](https://www.soundcore.com/eu/products/a3025) | Deneysel (yalnız ortak katman) |
| Q20i | ANC, ortam sesi, çoklu bağlantı | — | — | — | [1](https://www.soundcore.com/products/q20i-a3004z31) | Deneysel (yalnız ortak katman) |
| Life Q35 | ANC, ortam sesi, çoklu bağlantı, takma algılama | — | — | — | [1](https://www.soundcore.com/eu/products/a3027g11) | Deneysel (yalnız ortak katman) |
| Q31i | ANC, ortam sesi, çoklu bağlantı, Fast Pair | — | Fast Pair açılırsa: pil, yazılım sürümü, ANC durumu | — | [1](https://www.soundcore.com/products/d1404-q31i-active-noise-cancelling-headphones) | Deneysel (yalnız ortak katman) |
| P40i | ANC, ortam sesi, çoklu bağlantı | — | — | — | [1](https://www.soundcore.com/products/p40i-a3955011) | Deneysel (yalnız ortak katman) |
| P30i | ANC, ortam sesi, çoklu bağlantı | — | — | — | [1](https://www.soundcore.com/products/soundcore-p30i) | Deneysel (yalnız ortak katman) |
| R50i NC | ANC | — | — | — | [1](https://service.soundcore.com/product-description/a085g00000GjIPnAAN/p30ir50i) [2](https://service.soundcore.com/article-description/How-to-Power-the-soundcore-P30i-R50i-NC-Earbuds-On-and-Off) | Deneysel (yalnız ortak katman) |
| P20i | dinleme modu bilgisi yok | — | — | — | [1](https://www.soundcore.com/products/p20i) | Deneysel (yalnız ortak katman) |
| AeroFit 2 | dinleme modu bilgisi yok, çoklu bağlantı | — | — | — | [1](https://www.soundcore.com/products/a3874-aerofit-2-open-earbuds) | Deneysel (yalnız ortak katman) |

## JBL

| Model | Kulaklığın özellikleri | Uygulamadan ayarlanan | Uygulamada gösterilen | Kontrol kaynağı | Ürün bilgisi | Test |
|---|---|---|---|---|---|---|
| JBL Tour One M2 | ANC, ortam sesi, uyarlanır, çoklu bağlantı, takma algılama, Fast Pair | — | Fast Pair açılırsa: pil, yazılım sürümü, ANC durumu | — | [1](https://ch.jbl.com/on/demandware.static/-/Sites-masterCatalog_Harman/default/dw9ad3c8fe/pdfs/JBL%20Tour%20One%20M2_Specsheet_EN.pdf) [2](https://ch.jbl.com/on/demandware.static/-/Sites-masterCatalog_Harman/default/dw2ce42900/pdfs/JBL_TOUR%20One%20M2_QSG%20Multilingual.pdf) | Deneysel (yalnız ortak katman) |
| JBL Tour Pro 3 | ANC, ortam sesi, uyarlanır, çoklu bağlantı, takma algılama, Fast Pair | — | Fast Pair açılırsa: pil, yazılım sürümü, ANC durumu | — | [1](https://support.jbl.com/on/demandware.static/-/Sites-masterCatalog_Harman/default/dw7afc2a39/pdfs/LS_JBL_Tour%20Pro%203_QSG_Multilingual.pdf) [2](https://support.jbl.com/on/demandware.static/-/Sites-masterCatalog_Harman/default/dwf139e58c/pdfs/JBL_Tour_Pro_3_Specsheet_ES.pdf) [3](https://ch.jbl.com/on/demandware.static/-/Sites-masterCatalog_Harman/default/dw419e59d3/pdfs/JBL_Tour_Pro_3_Specsheet_DE.pdf) | Deneysel (yalnız ortak katman) |
| JBL Live 770NC | ANC, ortam sesi, uyarlanır, çoklu bağlantı, takma algılama, Fast Pair | ANC / Ambient Aware / TalkThru / kapalı, 7 EQ ön ayarı, uzamsal ses, düşük seste dinamik EQ, ses sınırlayıcı, sesli uyarılar | pil, ayarların durumu | jbl-ctl `0927c9f` (MIT); docs/protocols/jbl.md | [1](https://ca.jbl.com/on/demandware.static/-/Sites-masterCatalog_Harman/default/dw793d5eb0/pdfs/JBL%20LIVE%20770NC_Specsheet_EN.pdf) [2](https://ca.jbl.com/on/demandware.static/-/Sites-masterCatalog_Harman/default/dwa4d89688/pdfs/JBL_LIVE%20770NC_QSG_Multilingual.pdf) | Deneysel (kaynağın sahibi veya kullanıcısı denemiş) |
| JBL Live Beam 3 | ANC, ortam sesi, uyarlanır, çoklu bağlantı, takma algılama, Fast Pair | — | Fast Pair açılırsa: pil, yazılım sürümü, ANC durumu | — | [1](https://ch.jbl.com/on/demandware.static/-/Sites-masterCatalog_Harman/default/dw2dee256e/pdfs/JBL_Live_Beam_3_Specsheet_DE.pdf) [2](https://id.jbl.com/on/demandware.static/-/Sites-masterCatalog_Harman/default/dw975ff667/pdfs/JBL_Live%20Beam%203_QSG.pdf) | Deneysel (yalnız ortak katman) |
| JBL Tune 770NC | ANC, ortam sesi, uyarlanır, çoklu bağlantı, Fast Pair | ANC / Ambient Aware / TalkThru / kapalı | gürültü modu (kulaklık bildirince), pil (kulaklık yanıtlarsa) | Hush `2a93958` (Apache-2.0); docs/protocols/jbl.md | [1](https://uy.jbl.com/on/demandware.static/-/Sites-masterCatalog_Harman/default/dwd14d26a3/pdfs/JBL%20Tune%20770NC_Specsheet_EN.pdf) [2](https://be.jbl.com/on/demandware.static/-/Sites-masterCatalog_Harman/default/dwfb159592/pdfs/JBL_TUNE%20770NC_QSG_Multilingual.pdf) | Deneysel (kaynağın sahibi veya kullanıcısı denemiş) |
| JBL Tune Beam | ANC, ortam sesi, çoklu bağlantı, Fast Pair | — | Fast Pair açılırsa: pil, yazılım sürümü, ANC durumu | — | [1](https://id.jbl.com/on/demandware.static/-/Sites-masterCatalog_Harman/default/dw227482cb/pdfs/JBL%20Tune%20BEAM%20(Ghost)_%20Specsheet_EN.pdf) [2](https://id.jbl.com/on/demandware.static/-/Sites-masterCatalog_Harman/default/dw0f20188e/pdfs/JBL_TUNE%20BEAM_QSG_Multlingual.pdf) [3](https://support.jbl.com/on/demandware.static/-/Sites-masterCatalog_Harman/default/dwd2ac5870/pdfs/JBL%20Tune%20BEAM_%20Specsheet_PL.pdf) | Deneysel (yalnız ortak katman) |
| JBL Tour One M3 | ANC, ortam sesi, uyarlanır, çoklu bağlantı | — | — | — | [1](https://uk.jbl.com/on/demandware.static/-/Sites-masterCatalog_Harman/default/dw5278815e/pdfs/JBL_Tour_One_M3_Specsheet_EN.pdf) | Deneysel (yalnız ortak katman) |
| JBL Live Buds 3 | ANC, ortam sesi, uyarlanır, çoklu bağlantı | — | — | — | [1](https://www.jbl.com/on/demandware.static/-/Sites-masterCatalog_Harman/default/dwecea734c/pdfs/JBL_LIVE_BUDS_3_Specsheet_EN.pdf) | Deneysel (yalnız ortak katman) |
| JBL Live Flex 3 | ANC | — | — | — | [1](https://uk.jbl.com/on/demandware.static/-/Sites-masterCatalog_Harman/default/dw79fd5e9c/pdfs/JBL_LIVE_FLEX_3_Specsheet_EN.pdf) | Deneysel (yalnız ortak katman) |
| JBL Live 660NC | ANC, ortam sesi, çoklu bağlantı, Fast Pair | — | Fast Pair açılırsa: pil, yazılım sürümü, ANC durumu | — | [1](https://www.jbl.com/on/demandware.static/-/Sites-masterCatalog_Harman/default/dw910f4343/pdfs/JBL_Live_660NC_SpecSheet_English.pdf) | Deneysel (yalnız ortak katman) |
| JBL Live 670NC | ANC, ortam sesi, uyarlanır, çoklu bağlantı | — | — | — | [1](https://www.jbl.com/on/demandware.static/-/Sites-masterCatalog_Harman/default/dw00624e08/pdfs/JBL%20LIVE%20670NC_Specsheet_EN.pdf) | Deneysel (yalnız ortak katman) |
| JBL Tune 720BT | dinleme modu bilgisi yok, çoklu bağlantı | — | — | — | [1](https://ca.jbl.com/on/demandware.static/-/Sites-masterCatalog_Harman/default/dw881de004/pdfs/JBL%20Tune%20720BT_%20Specsheet_EN.pdf) | Deneysel (yalnız ortak katman) |
| JBL Tune 670NC | ANC, ortam sesi, uyarlanır, çoklu bağlantı | ANC / Ambient Aware / TalkThru / kapalı, ses sınırlayıcı | gürültü modu (kulaklık bildirince), pil (kulaklık yanıtlarsa) | Hush `2a93958` (Apache-2.0); docs/protocols/jbl.md | [1](https://mm.jbl.com/on/demandware.static/-/Sites-masterCatalog_Harman/default/dwc22f2a13/pdfs/JBL%20Tune%20670NC_Specsheet_EN.pdf) | Deneysel (kaynağın sahibi veya kullanıcısı denemiş). Kapalı modu kaynakta ayrıntısıyla yalnız 770NC için anlatılıyor |
| JBL Wave Buds 2 | ANC, ortam sesi | — | — | — | [1](https://www.jbl.com/on/demandware.static/-/Sites-masterCatalog_Harman/default/dw9750d752/pdfs/JBL_Wave_Buds_2_Specsheet_EN.pdf) | Deneysel (yalnız ortak katman) |
| JBL Wave Beam 2 | ANC, ortam sesi, çoklu bağlantı | — | — | — | [1](https://mm.jbl.com/on/demandware.static/-/Sites-masterCatalog_Harman/default/dw1463c3a1/pdfs/JBL_Wave_Beam_2_Specsheet_EN.pdf) | Deneysel (yalnız ortak katman) |

## Nothing

| Model | Kulaklığın özellikleri | Uygulamadan ayarlanan | Uygulamada gösterilen | Kontrol kaynağı | Ürün bilgisi | Test |
|---|---|---|---|---|---|---|
| Ear (3) | ANC, ortam sesi, uyarlanır, çoklu bağlantı, takma algılama, Fast Pair | — | Fast Pair açılırsa: pil, yazılım sürümü, ANC durumu | — | [1](https://nothing.tech/products/ear-3) [2](https://support.nothing.tech/hc/en-us/articles/38937919648273) [3](https://support.nothing.tech/hc/en-us/articles/38937862654225) [4](https://support.nothing.tech/hc/en-us/articles/38937876073105) [5](https://support.nothing.tech/hc/en-us/articles/38937923083537) [6](https://support.nothing.tech/hc/en-us/articles/38937879139729) | Deneysel (yalnız ortak katman) |
| Headphone (1) | ANC, ortam sesi, uyarlanır, çoklu bağlantı, takma algılama, Fast Pair | — | Fast Pair açılırsa: pil, yazılım sürümü, ANC durumu | — | [1](https://nothing.tech/products/headphone-1) [2](https://us.nothing.tech/products/headphone-1) [3](https://support.nothing.tech/hc/en-us/articles/36671773535121) [4](https://support.nothing.tech/hc/en-us/articles/36671773481489) [5](https://support.nothing.tech/hc/en-us/articles/36671773402769) [6](https://support.nothing.tech/hc/en-us/articles/36671758904593) [7](https://support.nothing.tech/hc/en-us/articles/36671744482449) [8](https://support.nothing.tech/hc/en-us/articles/36671759848977) [9](https://support.nothing.tech/hc/tr/articles/50928317031185) | Deneysel (yalnız ortak katman) |
| Ear | ANC, ortam sesi, uyarlanır, çoklu bağlantı, takma algılama, Fast Pair | — | Fast Pair açılırsa: pil, yazılım sürümü, ANC durumu | — | [1](https://us.nothing.tech/products/ear) [2](https://support.nothing.tech/hc/en-us/articles/23726224064145) [3](https://support.nothing.tech/hc/en-us/articles/23726191204113) [4](https://support.nothing.tech/hc/en-us/articles/23726186502673) [5](https://support.nothing.tech/hc/en-us/articles/23726281408785) [6](https://support.nothing.tech/hc/en-us/articles/23726267801361) | Deneysel (yalnız ortak katman) |
| Ear (a) | ANC, ortam sesi, uyarlanır, çoklu bağlantı, takma algılama, Fast Pair | — | Fast Pair açılırsa: pil, yazılım sürümü, ANC durumu | — | [1](https://nothing.tech/products/ear-a) [2](https://us.nothing.tech/products/ear-a) [3](https://support.nothing.tech/hc/en-us/articles/23726153804177) [4](https://support.nothing.tech/hc/en-us/articles/23726142854161) [5](https://support.nothing.tech/hc/en-us/articles/23726182764305) [6](https://support.nothing.tech/hc/en-us/articles/23726233292561) | Deneysel (yalnız ortak katman) |
| Ear (2) | ANC, ortam sesi, uyarlanır, çoklu bağlantı, Fast Pair | — | Fast Pair açılırsa: pil, yazılım sürümü, ANC durumu | — | [1](https://in.nothing.tech/products/ear-2) [2](https://support.nothing.tech/hc/en-us/articles/13597627483409) [3](https://support.nothing.tech/hc/en-us/articles/13597608399377) [4](https://support.nothing.tech/hc/en-us/articles/13597609838737) [5](https://support.nothing.tech/hc/en-us/articles/13597629068817) [6](https://support.nothing.tech/hc/en-us/articles/13597612865553) [7](https://support.nothing.tech/hc/en-us/articles/13597589628049) [8](https://support.nothing.tech/hc/en-us/articles/13599374007441) [9](https://support.nothing.tech/hc/en-us/articles/13599360125841) | Deneysel (yalnız ortak katman) |
| Ear (1) | ANC, ortam sesi, Fast Pair | — | Fast Pair açılırsa: pil, yazılım sürümü, ANC durumu | — | [1](https://support.nothing.tech/hc/en-us/articles/7455085360657) [2](https://support.nothing.tech/hc/en-us/articles/7455045977489) [3](https://support.nothing.tech/hc/en-us/articles/7455061644689) [4](https://support.nothing.tech/hc/en-us/articles/7455069176593) [5](https://support.nothing.tech/hc/en-us/articles/7455060278545) [6](https://support.nothing.tech/hc/en-us/articles/7455052416145) | Deneysel (yalnız ortak katman) |
| CMF Buds Pro 2 (CMF by Nothing) | ANC, ortam sesi, uyarlanır, çoklu bağlantı, takma algılama, Fast Pair | ANC (yüksek, orta, düşük, uyarlanır), ortam sesi, kapalı, 6 EQ ön ayarı | pil (sol, sağ, kutu), ayarların durumu | nada `415eb84` (MIT); docs/protocols/nothing-cmf.md | [1](https://nothing.tech/products/cmf-buds-pro-2) [2](https://support.nothing.tech/hc/en-us/articles/26468721287697) [3](https://support.nothing.tech/hc/en-us/articles/26468738026385) [4](https://support.nothing.tech/hc/en-us/articles/26468706091409) [5](https://support.nothing.tech/hc/en-us/articles/26468726226833) [6](https://support.nothing.tech/hc/tr/articles/49934748473105) | Deneysel (kaynağın sahibi veya kullanıcısı denemiş) |
| CMF Buds | dinleme modu bilgisi yok | — | — | — | [1](https://us.nothing.tech/products/cmf-buds) [2](https://nothing.tech/products/cmf-buds) | Deneysel (yalnız ortak katman) |
| CMF Buds 2 | ANC | — | — | — | [1](https://us.nothing.tech/products/cmf-buds-2) | Deneysel (yalnız ortak katman) |
| CMF Buds 2 Plus | ANC | — | — | — | [1](https://us.nothing.tech/products/cmf-buds-2-plus) | Deneysel (yalnız ortak katman) |
| CMF Buds 2a | ANC | — | — | — | [1](https://us.nothing.tech/products/cmf-buds-2a) | Deneysel (yalnız ortak katman) |
| CMF Buds Pro | dinleme modu bilgisi yok | — | — | — | [1](https://nothing.tech/products/cmf-buds-pro) | Deneysel (yalnız ortak katman) |
| CMF Headphone Pro | ANC | — | — | — | [1](https://us.nothing.tech/products/cmf-headphone-pro) | Deneysel (yalnız ortak katman) |
| CMF Clip Pro | dinleme modu bilgisi yok | — | — | — | [1](https://us.nothing.tech/products/cmf-clip-pro) | Deneysel (yalnız ortak katman) |
| CMF Neckband Pro | dinleme modu bilgisi yok | — | — | — | [1](https://nothing.tech/products/cmf-neckband-pro) | Deneysel (yalnız ortak katman) |
| Ear (3a) | ANC | — | — | — | [1](https://us.nothing.tech/products/ear-3a) | Deneysel (yalnız ortak katman) |
| Ear (open) | dinleme modu bilgisi yok | — | — | — | [1](https://us.nothing.tech/products/ear-open) | Deneysel (yalnız ortak katman) |
| Ear (stick) | dinleme modu bilgisi yok | — | — | — | [1](https://us.nothing.tech/products/ear-stick) | Deneysel (yalnız ortak katman) |
| Headphone (a) | dinleme modu bilgisi yok | — | — | — | [1](https://us.nothing.tech/products/headphone-a) | Deneysel (yalnız ortak katman) |
| Headphone (1) Pro | ANC, ortam sesi, uyarlanır | — | — | — | [1](https://us.nothing.tech/products/headphone-1-pro) | Deneysel (yalnız ortak katman) |

## Marshall

| Model | Kulaklığın özellikleri | Uygulamadan ayarlanan | Uygulamada gösterilen | Kontrol kaynağı | Ürün bilgisi | Test |
|---|---|---|---|---|---|---|
| Monitor III A.N.C. | ANC, ortam sesi, çoklu bağlantı, takma algılama, Fast Pair | — | Fast Pair açılırsa: pil, yazılım sürümü, ANC durumu | — | [1](https://www.marshall.com/us/en/product/monitor-iii-anc?pid=1009163) [2](https://www.marshall.com/us/en/product/monitor-iii-anc?pid=1006861) [3](https://downloads.ctfassets.net/javen7msabdh/Y4lwjaW2ma8v33Kx2ZXCz/d55009139a27c6786e45675a034af6e2/Marshall-Monitor-III-ANC-All-Languages.pdf) [4](https://www.marshall.com/us/en/support/headphones/support-for-monitor-iii-anc/noise-cancelling) [5](https://www.marshall.com/support/headphones/support-for-monitor-iii-anc/firmware-update) [6](https://group.marshall.com/2024/11/13/marshall-group-reports-strong-profitable-growth-in-the-third-quarter/) | Deneysel (yalnız ortak katman) |
| Major V | çoklu bağlantı, Fast Pair | — | Fast Pair açılırsa: pil, yazılım sürümü, ANC durumu | — | [1](https://www.marshall.com/us/en/product/major-v?pid=1006832) [2](https://assets.ctfassets.net/javen7msabdh/6zeyYlfKH9wC7wboNAZP6F/169da7cf801bc192c0d53d0a89762ce2/Marshall_Major_V_OLM_R1_0__en.pdf) [3](https://www.marshall.com/support/headphones/support-for-major-v/firmware-update) [4](https://group.marshall.com/2024/09/09/marshall-reports-another-strong-quarter-of-growth/) | Deneysel (yalnız ortak katman) |
| Motif II A.N.C. | ANC, ortam sesi, çoklu bağlantı, takma algılama | — | — | — | [1](https://www.marshall.com/us/en/product/motif-ii-anc) [2](https://www.marshall.com/us/en/product/motif-ii-anc?pid=1006450) [3](https://assets.ctfassets.net/javen7msabdh/3rOHr1Fv7SopETXNQXmGsP/4daea979f1af7ee5c384badecace8bf3/Marshall-Motif-II-ANC-User-Manual_EN.pdf) [4](https://group.marshall.com/2024/02/15/a-record-breaking-2023-and-a-new-era-for-marshall/) | Deneysel (yalnız ortak katman) |
| Minor IV | çoklu bağlantı, takma algılama | — | — | — | [1](https://www.marshall.com/us/en/product/minor-iv) [2](https://www.marshall.com/us/en/product/minor-iv?pid=1006653) [3](https://assets.ctfassets.net/javen7msabdh/fUCttxti3JXutMGHcqfAW/75ecc0655ac73c5f4dc384002ce35121/Marshall_Minor_IV_OLM_R1_2__en.pdf) [4](https://group.marshall.com/2024/09/09/marshall-reports-another-strong-quarter-of-growth/) | Deneysel (yalnız ortak katman) |
| Major IV | — | — | — | — | [1](https://www.marshall.com/us/en/product/major-iv) [2](https://www.marshall.com/us/en/product/major-iv?pid=1005773) [3](https://assets.ctfassets.net/javen7msabdh/vzQ3XbFS8MEIRU6gF5j7T/b8664637be2ff28ff88ae319dd3651ae/Marshall-Major-IV-User-Manual.pdf) | Deneysel (yalnız ortak katman) |
| Monitor II A.N.C. | ANC | — | — | — | [1](https://www.marshall.com/us/en/support/headphones/support-for-monitor-ii-anc) [2](https://www.marshall.com/tr/en/product/monitor-ii-anc) | Deneysel (yalnız ortak katman) |
| Mid A.N.C. | ANC | — | — | — | [1](https://www.marshall.com/us/en/support/headphones/support-for-mid-anc) | Deneysel (yalnız ortak katman) |
| Milton A.N.C. | ANC, uyarlanır | — | — | — | [1](https://www.marshall.com/us/en/support/headphones/support-for-milton-anc) | Deneysel (yalnız ortak katman) |
| Major III Bluetooth | dinleme modu bilgisi yok | — | — | — | [1](https://www.marshall.com/us/en/support/headphones/support-for-major-iii-bluetooth) | Deneysel (yalnız ortak katman) |
| Motif A.N.C. | ANC, ortam sesi | — | — | — | [1](https://www.marshall.com/us/en/support/headphones/support-for-motif-anc) | Deneysel (yalnız ortak katman) |
| Minor III | dinleme modu bilgisi yok | — | — | — | [1](https://www.marshall.com/us/en/support/headphones/support-for-minor-iii) | Deneysel (yalnız ortak katman) |

## Bang & Olufsen

| Model | Kulaklığın özellikleri | Uygulamadan ayarlanan | Uygulamada gösterilen | Kontrol kaynağı | Ürün bilgisi | Test |
|---|---|---|---|---|---|---|
| Beoplay H95 | ANC, ortam sesi, uyarlanır, çoklu bağlantı, Fast Pair | — | Fast Pair açılırsa: pil, yazılım sürümü, ANC durumu | — | [1](https://www.bang-olufsen.com/en/us/headphones/beoplay-h95) [2](https://www.bang-olufsen.com/en/int/story/years-of-magic) [3](https://support.bang-olufsen.com/hc/en-us/articles/360048146712-Beoplay-H95) [4](https://bangolufsenrmaskillgohel.blob.core.windows.net/zendesk-guide/User%20Guide%20Files/Headphones/Beoplay%20H95/beoplay_h95_user_guide_multilanguage_nov22.pdf) [5](https://bangolufsenrmaskillgohel.blob.core.windows.net/zendesk-guide/User%20Guide%20Files/Headphones/Beoplay%20H95/Product-sheet_H95_EN.pdf) [6](https://support.bang-olufsen.com/hc/en-us/articles/360048062312-Beoplay-H95-Active-Noise-Cancellation) [7](https://support.bang-olufsen.com/hc/en-us/articles/360048062632-Beoplay-H95-transparency-mode) [8](https://support.bang-olufsen.com/hc/en-us/articles/360048553751-Beoplay-H95-Bluetooth-connection) [9](https://support.bang-olufsen.com/hc/en-us/articles/360048556531-Can-I-use-Beoplay-H95-with-multiple-devices-concurrently) | Deneysel (yalnız ortak katman) |
| Beoplay HX | ANC, ortam sesi, uyarlanır, çoklu bağlantı, takma algılama, Fast Pair | — | Fast Pair açılırsa: pil, yazılım sürümü, ANC durumu | — | [1](https://www.bang-olufsen.com/en/us/headphones/beoplay-hx) [2](https://support.bang-olufsen.com/hc/en-us/articles/360018938697-Beoplay-HX) [3](https://bangolufsenassistentgohe.blob.core.windows.net/manuals/HEADPHONES/BEOPLAY_HX/beoplay_hx_user_guide_multilanguage.pdf) [4](https://bangolufsenrmaskillgohel.blob.core.windows.net/zendesk-guide/User%20Guide%20Files/Headphones/Beoplay%20HX/Beoplay%20HX%20Product%20Sheet%20%20EN%20Nov2022.pdf) [5](https://support.bang-olufsen.com/hc/en-us/articles/360018594997-Beoplay-HX-Active-Noise-Cancellation) [6](https://support.bang-olufsen.com/hc/en-us/articles/360018595057-Beoplay-HX-Transparency-mode) [7](https://support.bang-olufsen.com/hc/en-us/articles/360018598937-Beoplay-HX-Bluetooth-connection) [8](https://support.bang-olufsen.com/hc/en-us/articles/360018605657-Can-I-use-Beoplay-HX-with-multiple-devices-concurrently) [9](https://support.bang-olufsen.com/hc/en-us/articles/360018603837-Why-doesn-t-the-automatic-play-pause-function-work-properly-on-my-Beoplay-HX) | Deneysel (yalnız ortak katman) |
| Beoplay EX | ANC, ortam sesi, uyarlanır, çoklu bağlantı, takma algılama, Fast Pair | — | Fast Pair açılırsa: pil, yazılım sürümü, ANC durumu | — | [1](https://www.bang-olufsen.com/en/us/earphones/beoplay-ex) [2](https://www.bang-olufsen.com/en/int/story/years-of-magic) [3](https://support.bang-olufsen.com/hc/en-us/articles/4416120734993-Beoplay-EX) [4](https://bangolufsenassistentgohe.blob.core.windows.net/manuals/HEADPHONES/BEOPLAY_EX/beoplay_ex_user_guide_multilanguage.pdf) [5](https://bangolufsenrmaskillgohel.blob.core.windows.net/zendesk-guide/User%20Guide%20Files/Headphones/Beoplay%20EX/Beoplay%20EX%20Product%20Sheet%20EN%20Dec2022.pdf) [6](https://support.bang-olufsen.com/hc/en-us/articles/4549628295569-Beoplay-EX-Transparency-Mode) [7](https://support.bang-olufsen.com/hc/en-us/articles/4537836837521-Beoplay-EX-music-controls) [8](https://support.bang-olufsen.com/hc/en-us/articles/4538179140881-How-do-I-pair-Beoplay-EX-to-Bluetooth) [9](https://support.bang-olufsen.com/hc/en-us/articles/4538123161105-How-many-Bluetooth-devices-can-I-pair-to-my-Beoplay-EX) [10](https://support.bang-olufsen.com/hc/en-us/articles/4537690781713-What-is-the-battery-life-of-Beoplay-EX) [11](https://support.bang-olufsen.com/hc/en-us/articles/4550268754321-Beoplay-EX-Own-Voice) | Deneysel (yalnız ortak katman) |
| Beoplay H100 | ANC, ortam sesi, uyarlanır, çoklu bağlantı, takma algılama, Fast Pair | — | Fast Pair açılırsa: pil, yazılım sürümü, ANC durumu | — | [1](https://www.bang-olufsen.com/en/us/headphones/beoplay-h100) [2](https://www.bang-olufsen.com/en/int/story/years-of-magic) [3](https://support.bang-olufsen.com/hc/en-us/articles/28032302377361-Beoplay-H100) [4](https://bangolufsenrmaskillgohel.blob.core.windows.net/zendesk-guide/User%20Guide%20Files/Headphones/Beoplay%20H100/beoplay_h100_user_guide_multilanguage_sept_5.pdf) [5](https://bangolufsenrmaskillgohel.blob.core.windows.net/zendesk-guide/User%20Guide%20Files/Headphones/Beoplay%20H100/Beoplay%20H100%20Product%20Sheet%20EN%20Oct2025.pdf) [6](https://support.bang-olufsen.com/hc/en-us/articles/26904547395601-Beoplay-H100-controls) [7](https://support.bang-olufsen.com/hc/en-us/articles/26904569275665-Beoplay-H100-Active-Noise-Cancellation-and-TrueTransparency) [8](https://support.bang-olufsen.com/hc/en-us/articles/26904609042961-Can-I-use-Beoplay-H100-with-multiple-devices-concurrently) [9](https://support.bang-olufsen.com/hc/en-us/articles/27495057758609-Do-Beoplay-H100-switch-on-and-off-automatically) [10](https://support.bang-olufsen.com/hc/en-us/articles/27524342487313-Can-I-disable-Active-Noise-Cancellation-on-my-Beoplay-H100) [11](https://support.bang-olufsen.com/hc/en-us/articles/26904496141841-Beoplay-H100-first-time-setup) | Deneysel (yalnız ortak katman) |
| Beoplay Eleven | ANC, çoklu bağlantı | — | — | — | [1](https://www.bang-olufsen.com/en/us/earphones/beoplay-eleven) | Deneysel (yalnız ortak katman) |
| Beoplay H9 3rd Gen | ANC | — | — | — | [1](https://www.bang-olufsen.com/en/int/comparison/products/headphones/beoplay-h8i/beoplay-h4/beoplay-h9) | Deneysel (yalnız ortak katman) |
| Beoplay H8i | dinleme modu bilgisi yok | — | — | — | [1](https://www.bang-olufsen.com/en/int/comparison/products/headphones/beoplay-h8i/beoplay-h4/beoplay-h9) | Deneysel (yalnız ortak katman) |
| Beoplay H4 2nd Gen | dinleme modu bilgisi yok | — | — | — | [1](https://www.bang-olufsen.com/en/int/comparison/products/headphones/beoplay-h8i/beoplay-h4/beoplay-h9) | Deneysel (yalnız ortak katman) |

## beyerdynamic

| Model | Kulaklığın özellikleri | Uygulamadan ayarlanan | Uygulamada gösterilen | Kontrol kaynağı | Ürün bilgisi | Test |
|---|---|---|---|---|---|---|
| AVENTHO 300 | ANC, ortam sesi, çoklu bağlantı, takma algılama | — | — | — | [1](https://north-america.beyerdynamic.com/p/aventho-300) [2](https://europe.beyerdynamic.com/p/aventho-300) [3](https://api.beyerdynamic.de/amfile/file/download/file/1780/) [4](https://api.beyerdynamic.de/amfile/file/download/file/1791/) [5](https://support.beyerdynamic.com/hc/en-us/articles/16457380739356-How-does-the-Transparency-mode-and-ANC-mode-work-on-the-AVENTHO-300) [6](https://support.beyerdynamic.com/hc/en-us/articles/16458264314780-What-is-special-about-the-adaptive-ANC-of-the-AVENTHO-300) | Deneysel (yalnız ortak katman) |
| AMIRON 300 | ANC, ortam sesi, çoklu bağlantı, takma algılama | — | — | — | [1](https://europe.beyerdynamic.com/p/amiron-300) [2](https://north-america.beyerdynamic.com/p/amiron-300) [3](https://api.beyerdynamic.de/amfile/file/download/file/1774/) [4](https://api.beyerdynamic.de/amfile/file/download/file/1794/) [5](https://support.beyerdynamic.com/hc/en-us/articles/16320029008668-How-does-the-transparency-mode-and-ANC-mode-work-on-the-AMIRON-300) | Deneysel (yalnız ortak katman) |
| Free BYRD | ANC, ortam sesi, takma algılama, Fast Pair | — | Fast Pair açılırsa: pil, yazılım sürümü, ANC durumu | — | [1](https://north-america.beyerdynamic.com/p/free-byrd-black) [2](https://api.beyerdynamic.de/amfile/file/download/file/1599/) [3](https://api.beyerdynamic.de/amfile/file/download/file/1602/) [4](https://support.beyerdynamic.com/hc/de/articles/8145524006556-Welche-MIY-Features-sind-f%C3%BCr-Free-BYRD-verf%C3%BCgbar) [5](https://apps.apple.com/us/app/miy/id1288555674) [6](https://play.google.com/store/apps/details?id=com.beyerdynamic.android) | Deneysel (yalnız ortak katman) |
| AMIRON 100 | ANC, ortam sesi, çoklu bağlantı, takma algılama | — | — | — | [1](https://global.beyerdynamic.com/p/amiron-100) | Deneysel (yalnız ortak katman) |
| AMIRON 200 | dinleme modu bilgisi yok | — | — | — | [1](https://global.beyerdynamic.com/p/amiron-200) | Deneysel (yalnız ortak katman) |
| AVENTHO 100 | ANC, ortam sesi, çoklu bağlantı, Fast Pair | — | Fast Pair açılırsa: pil, yazılım sürümü, ANC durumu | — | [1](https://global.beyerdynamic.com/p/aventho-100) | Deneysel (yalnız ortak katman) |
| AVENTHO 200 | ANC, ortam sesi | — | — | — | [1](https://global.beyerdynamic.com/p/aventho-200) | Deneysel (yalnız ortak katman) |
| MMX 150 wireless | dinleme modu bilgisi yok | — | — | — | [1](https://global.beyerdynamic.com/p/mmx-150-wireless) | Deneysel (yalnız ortak katman) |
| MMX 230 wireless | ANC | — | — | — | [1](https://global.beyerdynamic.com/p/mmx-230-wireless) | Deneysel (yalnız ortak katman) |
| Amiron wireless copper | dinleme modu bilgisi yok | — | — | — | [1](https://global.beyerdynamic.com/p/amiron-wireless-copper) | Deneysel (yalnız ortak katman) |

## Audio-Technica

| Model | Kulaklığın özellikleri | Uygulamadan ayarlanan | Uygulamada gösterilen | Kontrol kaynağı | Ürün bilgisi | Test |
|---|---|---|---|---|---|---|
| ATH-M50xBT2 | çoklu bağlantı, Fast Pair | — | Fast Pair açılırsa: pil, yazılım sürümü, ANC durumu | — | [1](https://docs.audio-technica.com/all/ATH-M50xBT2-UM-EN.pdf) [2](https://www.audio-technica.com/en-us/ath-m50xbt2) [3](https://www.audio-technica.com/en-us/press/audio-technica-updates-flagship-wireless-ath-m50x-model-with-ath-m50xbt2-wireless-over-ear-headphones) | Deneysel (yalnız ortak katman) |
| ATH-M20xBT | çoklu bağlantı, Fast Pair | — | Fast Pair açılırsa: pil, yazılım sürümü, ANC durumu | — | [1](https://docs.audio-technica.com/all/ATH-M20xBT-UM-EN.pdf) [2](https://www.audio-technica.com/en-us/press/audio-technica-releases-new-ath-m20xbt-wireless-headphones-to-critically-acclaimed-m-series-line) | Deneysel (yalnız ortak katman) |
| ATH-TWX9 | ANC, ortam sesi, çoklu bağlantı, takma algılama, Fast Pair | — | Fast Pair açılırsa: pil, yazılım sürümü, ANC durumu | — | [1](https://docs.audio-technica.com/all/ATH-TWX9-UM-EN.pdf) [2](https://www.audio-technica.com/en-us/ath-twx9) [3](https://www.audio-technica.com/en-us/press/audio-technica-launches-ath-twx9-truly-wireless-headphones-with-digital-hybrid-noise-cancelling-technology) | Deneysel (yalnız ortak katman) |
| ATH-S300BT | ANC, ortam sesi, çoklu bağlantı | — | — | — | [1](https://docs.audio-technica.com/all/ATH-S300BT-UM-EN.pdf) [2](https://www.audio-technica.com/en-us/ath-s300bt) [3](https://www.audio-technica.com/en-us/press/audio-technica-launches-ath-s300bt-wireless-headphones) [4](https://www.audio-technica.com/en-gb/support/using-google-fast-pair) | Deneysel (yalnız ortak katman) |
| ATH-SQ1TW2 | ortam sesi, çoklu bağlantı, Fast Pair | — | Fast Pair açılırsa: pil, yazılım sürümü, ANC durumu | — | [1](https://docs.audio-technica.com/all/ATH-SQ1TW2-UM-EN.pdf) [2](https://www.audio-technica.com/en-eu/ath-sq1tw2) [3](https://docs.audio-technica.com/eu/ATH-SQ1TW2_DoC.pdf) | Deneysel (yalnız ortak katman) |

## AKG

| Model | Kulaklığın özellikleri | Uygulamadan ayarlanan | Uygulamada gösterilen | Kontrol kaynağı | Ürün bilgisi | Test |
|---|---|---|---|---|---|---|
| N9 Hybrid | ANC, ortam sesi, çoklu bağlantı, takma algılama, Fast Pair | — | Fast Pair açılırsa: pil, yazılım sürümü, ANC durumu | — | [1](https://support.akg.com/on/demandware.static/-/Sites-masterCatalog_Harman/default/dw73427795/pdfs/AKG_N9_Hybrid_QSG_Multilingual.pdf) [2](https://www.akg.com/on/demandware.static/-/Sites-masterCatalog_Harman/default/dw780c6b41/pdfs/AKG-N9-HYBRID_%20Specsheet_EN.pdf) [3](https://www.akg.com/headphones/over-ear-and-on-ear/AKG-N9-HYBRID.html) | Deneysel (yalnız ortak katman) |
| N5 Hybrid | ANC, ortam sesi, çoklu bağlantı, takma algılama, Fast Pair | — | Fast Pair açılırsa: pil, yazılım sürümü, ANC durumu | — | [1](https://www.akg.com/on/demandware.static/-/Sites-masterCatalog_Harman/default/dw21a5fa6e/pdfs/AKG%20N5%20Hybrid_QSG_Multilingual.pdf) [2](https://www.akg.com/on/demandware.static/-/Sites-masterCatalog_Harman/default/dw1a1a77fc/pdfs/AKG_N5-HYBRID_%20Specsheet_EN.pdf) [3](https://www.akg.com/headphones/earbuds/AKG-N5-HYBRID.html) | Deneysel (yalnız ortak katman) |
| N700NC M2 Wireless | ANC, ortam sesi, çoklu bağlantı | — | — | — | [1](https://jp.akg.com/on/demandware.static/-/Sites-masterCatalog_Harman/default/dw54870e45/pdfs/AKG_N700NC%20M2_WIRELESS_QSG_Multilingual.pdf) [2](https://au.akg.com/wireless-headphones/N700NCM2+Wireless.html) [3](https://www.akg.com/grads-sale/grads-sale-5/N700NCM2+Wireless.html) | Deneysel (yalnız ortak katman) |
| N400NC TWS | ANC, ortam sesi, takma algılama | — | — | — | [1](https://www.akg.com/on/demandware.static/-/Sites-masterCatalog_Harman/default/dw641ee84a/pdfs/AKG_N400%20TWS_Quick%20Start%20Guide_.pdf) [2](https://support.akg.com/on/demandware.static/-/Sites-masterCatalog_Harman/default/dw4c977695/pdfs/AKG_N400NC_TWS_Spec_Sheet_English.pdf) [3](https://www.akg.com/Headphones/Earbuds/AKGN400BLK.html) | Deneysel (yalnız ortak katman) |
| Y600NC Wireless | ANC | — | — | — | [1](https://support.akg.com/on/demandware.static/-/Sites-masterCatalog_Harman/default/dw679b070d/pdfs/AKG_Y600NC_Wireless_Spec_Sheet_English.pdf) | Deneysel (yalnız ortak katman) |

## Shure

| Model | Kulaklığın özellikleri | Uygulamadan ayarlanan | Uygulamada gösterilen | Kontrol kaynağı | Ürün bilgisi | Test |
|---|---|---|---|---|---|---|
| AONIC 50 Gen 2 | ANC, ortam sesi, çoklu bağlantı | — | — | — | [1](https://pubs.shure.com/view/guide/SBH50G2/en-US.pdf) [2](https://www.shure.com/en-US/products/headphones/aonic50) [3](https://www.shure.com/en-US/about-us/press/shure-unveils-second-generation-aonic-50-wireless-noise-cancelling-headphones-now-featuring-spatial-audio-and-advanced-hybrid-active-noise-cancellation) | Deneysel (yalnız ortak katman) |
| AONIC 40 | ANC, ortam sesi, çoklu bağlantı | — | — | — | [1](https://pubs.shure.com/view/guide/SBH2240/en-US.pdf) [2](https://www.shure.com/en-US/products/headphones/aonic40) [3](https://www.shure.com/en-US/newsroom/shure-expands-consumer-audio-line-with-aonic-40-wireless-noise-cancelling-headphones-studio-quality-sound-in-a-rugged-portable-design) | Deneysel (yalnız ortak katman) |
| AONIC 50 | ANC, ortam sesi, çoklu bağlantı | — | — | — | [1](https://pubs.shure.com/view/guide/SBH2350/en-US.pdf) [2](https://www.shure.com/en-US/newsroom/shure-launches-new-aonic-wireless-noise-cancelling-headphones-and-true-wireless-earphones-with-adam-levine) | Deneysel (yalnız ortak katman) |
| AONIC 215 Gen 2 | ortam sesi | — | — | — | [1](https://pubs.shure.com/view/guide/TW2/en-US.pdf) [2](https://www.shure.com/en-US/products/earphones/aonic215) [3](https://www.shure.com/en-US/newsroom/shure-announces-a-second-generation-upgrade-to-its-aonic-215-true-wireless-sound-isolating-tm-earphones) | Deneysel (yalnız ortak katman) |
| AONIC FREE | ortam sesi | — | — | — | [1](https://pubs.shure.com/view/guide/ITW1/en-US.pdf) [2](https://www.shure.com/en-US/newsroom/introducing-aonic-free-shure-s-first-true-wireless-earphones) | Deneysel (yalnız ortak katman) |

## Skullcandy

| Model | Kulaklığın özellikleri | Uygulamadan ayarlanan | Uygulamada gösterilen | Kontrol kaynağı | Ürün bilgisi | Test |
|---|---|---|---|---|---|---|
| Crusher ANC 2 | ANC, ortam sesi, çoklu bağlantı | — | — | — | [1](https://www.skullcandy.com/products/crusher-anc-2-sensory-bass-headphones-with-active-noise-canceling) [2](https://www.skullcandy.com/blogs/product-help/crusher-anc-2) [3](https://www.skullcandy.com/blogs/product-help/all-about-multipoint-pairing) | Deneysel (yalnız ortak katman) |
| Hesh ANC | ANC, ortam sesi | — | — | — | [1](https://www.skullcandy.com/blogs/product-help/hesh-anc) [2](https://www.skullcandy.com/blogs/product-help/skullcandy-app) | Deneysel (yalnız ortak katman) |
| Rail ANC | ANC, ortam sesi, çoklu bağlantı | — | — | — | [1](https://www.skullcandy.com/blogs/product-help/rail-anc) [2](https://www.skullcandy.com/blogs/product-help/all-about-multipoint-pairing) | Deneysel (yalnız ortak katman) |
| Dime 3 | ortam sesi, çoklu bağlantı | — | — | — | [1](https://www.skullcandy.com/products/dime-3-true-wireless-earbuds) [2](https://www.skullcandy.com/blogs/product-help/dime-3) | Deneysel (yalnız ortak katman) |
| Method 360 ANC | ANC, ortam sesi, çoklu bağlantı, takma algılama, Fast Pair | — | Fast Pair açılırsa: pil, yazılım sürümü, ANC durumu | — | [1](https://www.skullcandy.com/products/method-360-anc-noise-canceling-earbuds) [2](https://www.skullcandy.com/blogs/product-help/method-360-anc) [3](https://www.skullcandy.com/blogs/the-feed/skullcandy-just-dropped-the-method-360-anc-featuring-sound-by-bose) | Deneysel (yalnız ortak katman) |
| Crusher 1080 ANC | ANC | — | — | — | [1](https://www.skullcandy.com/products/crusher-1080-anc-headphones) | Deneysel (yalnız ortak katman) |
| Crusher 720 | dinleme modu bilgisi yok | — | — | — | [1](https://www.skullcandy.com/products/crusher-720-headphones) | Deneysel (yalnız ortak katman) |
| Crusher Evo | dinleme modu bilgisi yok | — | — | — | [1](https://www.skullcandy.com/products/crusher-evo-sensory-bass-headphones-with-personal-sound) | Deneysel (yalnız ortak katman) |
| Crusher 540 Active | dinleme modu bilgisi yok | — | — | — | [1](https://www.skullcandy.com/products/crusher-540-active) | Deneysel (yalnız ortak katman) |
| Hesh 540 ANC | ANC | — | — | — | [1](https://www.skullcandy.com/products/hesh-540-anc-noise-canceling-headphones) | Deneysel (yalnız ortak katman) |
| Hesh 360 | ortam sesi | — | — | — | [1](https://www.skullcandy.com/products/hesh-360-wireless-headphones) | Deneysel (yalnız ortak katman) |
| Aviator 900 ANC | ANC, uyarlanır | — | — | — | [1](https://www.skullcandy.com/products/aviator-900-anc-headphones) | Deneysel (yalnız ortak katman) |
| Icon ANC | ANC | — | — | — | [1](https://www.skullcandy.com/products/icon-anc) | Deneysel (yalnız ortak katman) |
| Riff Wireless 2 | dinleme modu bilgisi yok | — | — | — | [1](https://www.skullcandy.com/products/riff-wireless-2-on-ear-headphones) | Deneysel (yalnız ortak katman) |
| Method 540 ANC | ANC, uyarlanır | — | — | — | [1](https://www.skullcandy.com/products/method-540-anc-noise-canceling-earbuds) | Deneysel (yalnız ortak katman) |
| Smokin' Buds 360 | dinleme modu bilgisi yok | — | — | — | [1](https://www.skullcandy.com/products/smokin-buds-360) | Deneysel (yalnız ortak katman) |
| Dime 360 | dinleme modu bilgisi yok | — | — | — | [1](https://www.skullcandy.com/products/dime-360) | Deneysel (yalnız ortak katman) |
| Dime Evo | dinleme modu bilgisi yok | — | — | — | [1](https://www.skullcandy.com/products/dime-evo) | Deneysel (yalnız ortak katman) |
| Sesh ANC Active | ANC | — | — | — | [1](https://www.skullcandy.com/products/sesh-anc-active) | Deneysel (yalnız ortak katman) |
| Push ANC Active | ANC, ortam sesi | — | — | — | [1](https://www.skullcandy.com/products/push-anc-active) | Deneysel (yalnız ortak katman) |
| Push Play Active | dinleme modu bilgisi yok | — | — | — | [1](https://www.skullcandy.com/products/push-play-active) | Deneysel (yalnız ortak katman) |
| Push 540 Open | dinleme modu bilgisi yok | — | — | — | [1](https://www.skullcandy.com/products/push-540-open-earbuds) | Deneysel (yalnız ortak katman) |
| Push 720 Open | dinleme modu bilgisi yok | — | — | — | [1](https://www.skullcandy.com/products/push-720-open-earbuds) | Deneysel (yalnız ortak katman) |

## HUAWEI

| Model | Kulaklığın özellikleri | Uygulamadan ayarlanan | Uygulamada gösterilen | Kontrol kaynağı | Ürün bilgisi | Test |
|---|---|---|---|---|---|---|
| HUAWEI FreeBuds Pro 5 | ANC, ortam sesi, çoklu bağlantı | — | yalnız günlüğe: pil, ANC durumu | freebuds-client `c687739` (MIT); docs/protocols/huawei.md | [1](https://consumer.huawei.com/en/headphones/freebuds-pro-5/specs/) [2](https://consumer.huawei.com/en/support/content/en-us00759656/) [3](https://consumer.huawei.com/en/support/content/en-us15761730/) [4](https://consumer.huawei.com/en/support/content/en-us15907440/) | Deneysel (kaynağın sahibi veya kullanıcısı denemiş) |
| HUAWEI FreeBuds Pro 4 | ANC, ortam sesi, çoklu bağlantı, takma algılama | — | — | — | [1](https://consumer.huawei.com/uk/headphones/freebuds-pro-4/specs/) [2](https://consumer.huawei.com/tr/headphones/freebuds-pro-4/specs/) [3](https://consumer.huawei.com/en/support/content/en-us00759656/) [4](https://consumer.huawei.com/tr/support/content/tr-tr00759656/) [5](https://consumer.huawei.com/en/support/content/en-us15868501/) [6](https://consumer.huawei.com/tr/support/content/tr-tr15868501/) [7](https://consumer.huawei.com/en/support/content/en-us15907440/) [8](https://consumer.huawei.com/en/support/content/en-us15675525/) [9](https://consumer.huawei.com/en/support/content/en-us00759671/) | Deneysel (yalnız ortak katman) |
| HUAWEI FreeBuds Pro 3 | ANC, ortam sesi, çoklu bağlantı, takma algılama | — | — | — | [1](https://consumer.huawei.com/tr/headphones/freebuds-pro-3/specs/) [2](https://consumer.huawei.com/en/support/content/en-us00759656/) [3](https://consumer.huawei.com/tr/support/content/tr-tr00759656/) [4](https://consumer.huawei.com/en/support/content/en-us15868501/) [5](https://consumer.huawei.com/tr/support/content/tr-tr15868501/) [6](https://consumer.huawei.com/en/support/content/en-us15907440/) [7](https://consumer.huawei.com/en/support/content/en-us15675525/) [8](https://consumer.huawei.com/en/support/content/en-us00759671/) | Deneysel (yalnız ortak katman) |
| HUAWEI FreeBuds 6i | ANC, ortam sesi, çoklu bağlantı, takma algılama | — | — | — | [1](https://consumer.huawei.com/en/headphones/freebuds6i/specs/) [2](https://consumer.huawei.com/tr/headphones/freebuds6i/specs/) [3](https://consumer.huawei.com/en/headphones/freebuds6i/) [4](https://consumer.huawei.com/en/support/content/en-us00759656/) [5](https://consumer.huawei.com/tr/support/content/tr-tr00759656/) [6](https://consumer.huawei.com/en/support/content/en-us15868501/) [7](https://consumer.huawei.com/tr/support/content/tr-tr15868501/) [8](https://consumer.huawei.com/en/support/content/en-us15907440/) [9](https://consumer.huawei.com/en/support/content/en-us15675525/) [10](https://consumer.huawei.com/en/support/content/en-us00759671/) | Deneysel (yalnız ortak katman) |
| HUAWEI FreeBuds 5 | ANC, çoklu bağlantı, takma algılama | — | — | — | [1](https://consumer.huawei.com/levant/headphones/freebuds5/specs/) [2](https://consumer.huawei.com/en/support/content/en-us00759656/) [3](https://consumer.huawei.com/tr/support/content/tr-tr00759656/) [4](https://consumer.huawei.com/en/support/content/en-us15868501/) [5](https://consumer.huawei.com/tr/support/content/tr-tr15868501/) [6](https://consumer.huawei.com/en/support/content/en-us15907440/) [7](https://consumer.huawei.com/en/support/content/en-us15675525/) [8](https://consumer.huawei.com/tr/support/content/tr-tr15675525/) [9](https://consumer.huawei.com/en/support/content/en-us00759671/) | Deneysel (yalnız ortak katman) |
| HUAWEI FreeClip | çoklu bağlantı, takma algılama | — | — | — | [1](https://consumer.huawei.com/en/headphones/freeclip/specs/) [2](https://consumer.huawei.com/tr/headphones/freeclip/specs/) [3](https://consumer.huawei.com/en/headphones/freeclip/) [4](https://consumer.huawei.com/en/support/content/en-us15868501/) [5](https://consumer.huawei.com/tr/support/content/tr-tr15868501/) [6](https://consumer.huawei.com/en/support/content/en-us15907440/) [7](https://consumer.huawei.com/en/support/content/en-us00759671/) | Deneysel (yalnız ortak katman) |
| HUAWEI FreeBuds Studio | ANC, ortam sesi, uyarlanır, çoklu bağlantı, takma algılama | — | — | — | [1](https://consumer.huawei.com/nz/support/content/en-us15768840/) [2](https://consumer.huawei.com/en/support/content/en-us15868501/) [3](https://consumer.huawei.com/tr/support/content/tr-tr15868501/) [4](https://consumer.huawei.com/en/support/content/en-us15761730/) [5](https://consumer.huawei.com/en/support/content/en-us15675525/) [6](https://consumer.huawei.com/en/support/content/en-us00759671/) | Deneysel (yalnız ortak katman) |
| HUAWEI FreeBuds SE 2 | dinleme modu bilgisi yok | — | — | — | [1](https://consumer.huawei.com/en/headphones/freebuds-se-2/) | Deneysel (yalnız ortak katman) |
| HUAWEI FreeBuds SE 3 | dinleme modu bilgisi yok | — | — | — | [1](https://consumer.huawei.com/en/headphones/freebuds-se-3/) | Deneysel (yalnız ortak katman) |
| HUAWEI FreeBuds SE 4 ANC | ANC, ortam sesi | — | — | — | [1](https://consumer.huawei.com/en/headphones/freebuds-se-4-anc/) | Deneysel (yalnız ortak katman) |
| HUAWEI FreeBuds SE 5 MAX | ANC, ortam sesi, çoklu bağlantı | — | — | — | [1](https://consumer.huawei.com/en/headphones/freebuds-se-5-max/) | Deneysel (yalnız ortak katman) |
| HUAWEI FreeBuds 6 | ANC, çoklu bağlantı | — | — | — | [1](https://consumer.huawei.com/en/headphones/freebuds6/) | Deneysel (yalnız ortak katman) |
| HUAWEI FreeBuds 7 | ANC, uyarlanır | — | — | — | [1](https://consumer.huawei.com/en/headphones/freebuds7/) | Deneysel (yalnız ortak katman) |
| HUAWEI FreeBuds 7i | ANC, çoklu bağlantı | — | — | — | [1](https://consumer.huawei.com/en/headphones/freebuds7i/) | Deneysel (yalnız ortak katman) |
| HUAWEI FreeClip 2 | dinleme modu bilgisi yok, çoklu bağlantı | — | — | — | [1](https://consumer.huawei.com/en/headphones/freeclip2/) | Deneysel (yalnız ortak katman) |
| HUAWEI FreeArc | dinleme modu bilgisi yok, çoklu bağlantı | — | — | — | [1](https://consumer.huawei.com/en/headphones/freearc/) | Deneysel (yalnız ortak katman) |
| HUAWEI FreeLace Pro 2 | ANC, ortam sesi | — | — | — | [1](https://consumer.huawei.com/en/headphones/freelace-pro-2/) | Deneysel (yalnız ortak katman) |
| HUAWEI FreeBuds Pro 2 | ANC, ortam sesi, çoklu bağlantı | — | — | — | [1](https://consumer.huawei.com/ae-en/headphones/freebuds-pro-2/specs/) | Deneysel (yalnız ortak katman) |

## Technics

| Model | Kulaklığın özellikleri | Uygulamadan ayarlanan | Uygulamada gösterilen | Kontrol kaynağı | Ürün bilgisi | Test |
|---|---|---|---|---|---|---|
| Technics EAH-AZ100 | ANC, ortam sesi, çoklu bağlantı, takma algılama | — | ANC/ortam sesi, çoklu bağlantı, sol/sağ/kutu pili | technics-az100-windows-app `fe4ce85` (MIT); docs/protocols/technics.md | [1](https://help.na.panasonic.com/answers/features-specifications-technics-headphones-earbuds-model-eah-az100-k-eah-az100-s/) [2](https://help.na.panasonic.com/wp-content/uploads/2025/02/EAH-AZ100_AZ80_AZ60M2_AZ40M2_Owners_Manual.pdf) | Deneysel (kaynağın sahibi veya kullanıcısı denemiş) |
| Technics EAH-AZ80 | ANC, çoklu bağlantı | — | — | — | [1](https://us.technics.com/products/hi-fi-true-wireless-earbuds-with-noise-cancelling-eah-az80) | Deneysel (yalnız ortak katman) |
| Technics EAH-AZ60M2 | ANC, çoklu bağlantı | — | — | — | [1](https://us.technics.com/products/true-wireless-earbuds-with-noise-cancelling-eah-az60m2) | Deneysel (yalnız ortak katman) |
| Technics EAH-AZ40M2 | ANC, çoklu bağlantı | — | — | — | [1](https://us.technics.com/products/true-wireless-earbuds-ii-eah-az40m2) | Deneysel (yalnız ortak katman) |
| Technics EAH-AZ40 | ANC, ortam sesi | — | — | — | [1](https://us.technics.com/products/true-wireless-earbuds-with-noise-canceling-eah-az40) | Deneysel (yalnız ortak katman) |
| Technics EAH-A800 | ANC | — | — | — | [1](https://us.technics.com/products/technics-noise-cancelling-over-ear-headphones-eah-a800) | Deneysel (yalnız ortak katman) |

## Xiaomi

| Model | Kulaklığın özellikleri | Uygulamadan ayarlanan | Uygulamada gösterilen | Kontrol kaynağı | Ürün bilgisi | Test |
|---|---|---|---|---|---|---|
| Redmi Buds 6 Pro | ANC, ortam sesi, uyarlanır, çoklu bağlantı, takma algılama, Fast Pair | — | Fast Pair açılırsa: pil, yazılım sürümü, ANC durumu | — | [1](https://www.mi.com/global/product/redmi-buds-6-pro/) [2](https://www.mi.com/global/product/redmi-buds-6-pro/specs/) [3](https://www.mi.com/tr/product/redmi-buds-6-pro/) [4](https://www.mi.com/global/support/faq/details/KA-516443/) [5](https://www.mi.com/global/support/faq/details/KA-517230/) [6](https://www.mi.com/global/support/faq/details/KA-517234/) | Deneysel (yalnız ortak katman) |
| Xiaomi Buds 5 Pro | ANC, ortam sesi, uyarlanır, çoklu bağlantı, takma algılama | — | — | — | [1](https://www.mi.com/global/product/xiaomi-buds-5-pro/) [2](https://www.mi.com/global/product/xiaomi-buds-5-pro/specs/) [3](https://www.mi.com/tr/product/xiaomi-buds-5-pro/) [4](https://www.mi.com/global/support/faq/details/KA-537423/) | Deneysel (yalnız ortak katman) |
| Xiaomi Buds 5 | ANC, uyarlanır, çoklu bağlantı, takma algılama, Fast Pair | — | Fast Pair açılırsa: pil, yazılım sürümü, ANC durumu | — | [1](https://www.mi.com/global/product/xiaomi-buds-5/) [2](https://www.mi.com/global/product/xiaomi-buds-5/specs/) [3](https://www.mi.com/tr/product/xiaomi-buds-5/) [4](https://www.mi.com/global/support/faq/details/KA-231243/) | Deneysel (yalnız ortak katman) |
| Redmi Buds 6 Active | Fast Pair | — | Fast Pair açılırsa: pil, yazılım sürümü, ANC durumu | — | [1](https://www.mi.com/global/product/redmi-buds-6-active/) [2](https://www.mi.com/global/product/redmi-buds-6-active/specs/) [3](https://www.mi.com/tr/product/redmi-buds-6-active/) [4](https://www.mi.com/global/support/faq/details/KA-484824/) [5](https://www.mi.com/global/support/faq/details/KA-484842/) | Deneysel (yalnız ortak katman) |
| Redmi Buds 4 | ANC, ortam sesi, uyarlanır | — | — | — | [1](https://www.mi.com/global/product/redmi-buds-4/) | Deneysel (yalnız ortak katman) |
| Redmi Buds 4 Pro | ANC, ortam sesi, uyarlanır, çoklu bağlantı | — | — | — | [1](https://www.mi.com/global/product/redmi-buds-4-pro/) | Deneysel (yalnız ortak katman) |
| Redmi Buds 5 | ANC, ortam sesi, çoklu bağlantı | — | — | — | [1](https://www.mi.com/global/product/redmi-buds-5/) | Deneysel (yalnız ortak katman) |
| Redmi Buds 5 Pro | ANC, ortam sesi | — | — | — | [1](https://www.mi.com/global/product/redmi-buds-5-pro/) | Deneysel (yalnız ortak katman) |
| Redmi Buds 6 | ANC, ortam sesi | — | — | — | [1](https://www.mi.com/global/product/redmi-buds-6/) | Deneysel (yalnız ortak katman) |
| Redmi Buds 6 Lite | ANC, Fast Pair | — | Fast Pair açılırsa: pil, yazılım sürümü, ANC durumu | — | [1](https://www.mi.com/global/product/redmi-buds-6-lite/) | Deneysel (yalnız ortak katman) |
| Redmi Buds 6 Play | dinleme modu bilgisi yok, Fast Pair | — | Fast Pair açılırsa: pil, yazılım sürümü, ANC durumu | — | [1](https://www.mi.com/global/product/redmi-buds-6-play/) | Deneysel (yalnız ortak katman) |
| REDMI Buds 8 | ANC, ortam sesi, uyarlanır | — | — | — | [1](https://www.mi.com/global/product/redmi-buds-8/) | Deneysel (yalnız ortak katman) |
| REDMI Buds 8 Pro | ANC | ANC, ortam sesi, kapalı | gürültü modu (kulaklık bildirince) | redmi_buds_control `87300d9` (MIT); docs/protocols/redmi.md | [1](https://www.mi.com/global/product/redmi-buds-8-pro/) | Deneysel (kaynağın sahibi veya kullanıcısı denemiş) |
| Xiaomi Buds 3 | ANC, ortam sesi | — | — | — | [1](https://www.mi.com/global/product/xiaomi-buds-3/) | Deneysel (yalnız ortak katman) |
| Xiaomi Buds 3T Pro | ANC, ortam sesi, uyarlanır | — | — | — | [1](https://www.mi.com/global/product/xiaomi-buds-3t-pro/) | Deneysel (yalnız ortak katman) |
| Xiaomi Buds 4 Pro | ANC, ortam sesi, çoklu bağlantı | — | — | — | [1](https://www.mi.com/global/product/xiaomi-buds-4-pro/) | Deneysel (yalnız ortak katman) |
| Xiaomi OpenWear Stereo | dinleme modu bilgisi yok | — | — | — | [1](https://www.mi.com/global/product/xiaomi-openwear-stereo/) | Deneysel (yalnız ortak katman) |
| Xiaomi OpenWear Stereo Pro | dinleme modu bilgisi yok, çoklu bağlantı, Fast Pair | — | Fast Pair açılırsa: pil, yazılım sürümü, ANC durumu | — | [1](https://www.mi.com/global/product/xiaomi-openwear-stereo-pro/) | Deneysel (yalnız ortak katman) |

## OnePlus

| Model | Kulaklığın özellikleri | Uygulamadan ayarlanan | Uygulamada gösterilen | Kontrol kaynağı | Ürün bilgisi | Test |
|---|---|---|---|---|---|---|
| OnePlus Buds Pro 3 | ANC, ortam sesi, uyarlanır, çoklu bağlantı, Fast Pair | — | Fast Pair açılırsa: pil, yazılım sürümü, ANC durumu | — | [1](https://www.oneplus.com/global/oneplus-buds-pro-3) [2](https://www.oneplus.com/global/oneplus-buds-pro-3/specs) [3](https://s3.ap-southeast-1.amazonaws.com/sgp-sow-cms-oppo-com/cms/userManual/manual/b1d341c5-1dc2-462e-a848-1fa0088be3b0/OnePlus%20Buds%20Pro%203_User%20Guide.pdf) | Deneysel (yalnız ortak katman) |
| OnePlus Buds 3 | ANC, ortam sesi, uyarlanır, çoklu bağlantı, Fast Pair | — | Fast Pair açılırsa: pil, yazılım sürümü, ANC durumu | — | [1](https://www.oneplus.com/global/oneplus-buds-3) [2](https://www.oneplus.com/global/oneplus-buds-3/specs) [3](https://www.oneplus.com/us/buds-3) [4](https://s3.ap-southeast-1.amazonaws.com/sgp-sow-cms-oppo-com/cms/userManual/manual/019236a6-7c91-40f8-8f89-3a11851de17c/OnePlus%20Buds%203_Quick%20Guide_US.pdf) | Deneysel (yalnız ortak katman) |
| OnePlus Nord Buds 3 Pro | ANC, ortam sesi, uyarlanır, çoklu bağlantı, Fast Pair | — | Fast Pair açılırsa: pil, yazılım sürümü, ANC durumu | — | [1](https://www.oneplus.com/uk/oneplus-nord-buds-3-pro) [2](https://www.oneplus.com/uk/oneplus-nord-buds-3-pro/specs) [3](https://service.oneplus.com/content/dam/support/user-manuals/common/User_Guide_OnePlus_Nord_Buds_3_Pro_UK_Europe.pdf) | Deneysel (yalnız ortak katman) |
| OnePlus Buds Pro 2 | ANC, ortam sesi, uyarlanır, çoklu bağlantı, Fast Pair | — | Fast Pair açılırsa: pil, yazılım sürümü, ANC durumu | — | [1](https://www.oneplus.com/global/oneplus-buds-pro-2) [2](https://www.oneplus.com/ie/oneplus-buds-pro-2) [3](https://service.oneplus.com/content/dam/support/user-manuals/en/OnePlus_Buds_Pro_2_Product_Manual_Warranty_Card_EU.pdf) | Deneysel (yalnız ortak katman) |
| OnePlus Buds 4 | ANC, ortam sesi, uyarlanır | — | — | — | [1](https://www.oneplus.com/global/oneplus-buds-4) | Deneysel (yalnız ortak katman) |
| OnePlus Nord Buds 4 | ANC, çoklu bağlantı, Fast Pair | — | Fast Pair açılırsa: pil, yazılım sürümü, ANC durumu | — | [1](https://www.oneplus.com/global/oneplus-nord-buds-4) | Deneysel (yalnız ortak katman) |
| OnePlus Nord Buds 3 | ANC, ortam sesi, çoklu bağlantı, Fast Pair | — | Fast Pair açılırsa: pil, yazılım sürümü, ANC durumu | — | [1](https://www.oneplus.com/global/oneplus-nord-buds-3/specs) | Deneysel (yalnız ortak katman) |
| OnePlus Buds Pro | ANC, ortam sesi | — | — | — | [1](https://www.oneplus.com/global/oneplus-buds-pro) | Deneysel (yalnız ortak katman) |
| OnePlus Buds Z2 | ANC, ortam sesi, Fast Pair | — | Fast Pair açılırsa: pil, yazılım sürümü, ANC durumu | — | [1](https://www.oneplus.com/tn_en/oneplus-buds-z2) | Deneysel (yalnız ortak katman) |

## 1MORE

| Model | Kulaklığın özellikleri | Uygulamadan ayarlanan | Uygulamada gösterilen | Kontrol kaynağı | Ürün bilgisi | Test |
|---|---|---|---|---|---|---|
| 1MORE SonoFlow HQ60 | ANC | — | — | — | [1](https://usa.1more.com/products/1more-sonoflow-max-hq60) | Deneysel (yalnız ortak katman) |
| 1MORE SonoFlow HQ31 | ANC, ortam sesi | — | — | — | [1](https://usa.1more.com/products/1more-hq31-wireless-headphones) | Deneysel (yalnız ortak katman) |
| 1MORE Open-Fit S10s | dinleme modu bilgisi yok | — | — | — | [1](https://usa.1more.com/products/1more-open-fit-s10s) | Deneysel (yalnız ortak katman) |
| 1MORE Clip S20 Ultra | dinleme modu bilgisi yok | — | — | — | [1](https://usa.1more.com/products/1more-clip-s20-ultra) | Deneysel (yalnız ortak katman) |
| 1MORE Wireless Buds Q10 | dinleme modu bilgisi yok | — | — | — | [1](https://usa.1more.com/products/1more-true-wireless-headphones-q10) | Deneysel (yalnız ortak katman) |

## Amazfit (Zepp)

| Model | Kulaklığın özellikleri | Uygulamadan ayarlanan | Uygulamada gösterilen | Kontrol kaynağı | Ürün bilgisi | Test |
|---|---|---|---|---|---|---|
| Amazfit Up | dinleme modu bilgisi yok, çoklu bağlantı | — | — | — | [1](https://us.amazfit.com/products/amazfit-up) | Deneysel (yalnız ortak katman) |

## Amazon (Echo Buds)

| Model | Kulaklığın özellikleri | Uygulamadan ayarlanan | Uygulamada gösterilen | Kontrol kaynağı | Ürün bilgisi | Test |
|---|---|---|---|---|---|---|
| Echo Buds (2023) | dinleme modu bilgisi yok, çoklu bağlantı | — | — | — | [1](https://press.aboutamazon.com/2023/5/amazon-introduces-four-all-new-echo-devices-sales-of-alexa-enabled-devices-surpass-half-a-billion) | Deneysel (yalnız ortak katman) |

## Baseus

| Model | Kulaklığın özellikleri | Uygulamadan ayarlanan | Uygulamada gösterilen | Kontrol kaynağı | Ürün bilgisi | Test |
|---|---|---|---|---|---|---|
| Baseus Inspire XH1 | ANC, uyarlanır | — | — | — | [1](https://www.baseus.com/products/inspire-xh1-wireless-noise-cancelling-headphones) | Deneysel (yalnız ortak katman) |
| Baseus Inspire XP1 | ANC | — | — | — | [1](https://www.baseus.com/products/inspire-xp1-true-wireless-earbuds) | Deneysel (yalnız ortak katman) |
| Baseus Bass BH1 NC | ANC, uyarlanır, çoklu bağlantı | — | — | — | [1](https://www.baseus.com/products/bass-bh1-nc-wireless-noise-cancelling-headphones) | Deneysel (yalnız ortak katman) |
| Baseus Bass BP1 Pro | ANC, uyarlanır, çoklu bağlantı | — | — | — | [1](https://www.baseus.com/products/bass-bp1-pro-in-ear-tws-earbuds) | Deneysel (yalnız ortak katman) |
| Baseus Bowie MC2 | dinleme modu bilgisi yok | — | — | — | [1](https://www.baseus.com/products/bowie-mc2-open-ear-true-wireless-earbuds) | Deneysel (yalnız ortak katman) |
| Baseus Bowie 30 Max | ANC | — | — | — | [1](https://www.baseus.com/products/bowie-30-max-noise-cancelling-headphone) | Deneysel (yalnız ortak katman) |

## boAt

| Model | Kulaklığın özellikleri | Uygulamadan ayarlanan | Uygulamada gösterilen | Kontrol kaynağı | Ürün bilgisi | Test |
|---|---|---|---|---|---|---|
| boAt Airdopes Prime 702 ANC | ANC | — | — | — | [1](https://www.boat-lifestyle.com/products/boat-airdopes-prime-702-anc) | Deneysel (yalnız ortak katman) |
| boAt Airdopes 423 ANC | ANC | — | — | — | [1](https://www.boat-lifestyle.com/products/boat-airdopes-423-anc) | Deneysel (yalnız ortak katman) |
| boAt Airdopes Plus 421 ANC | ANC | — | — | — | [1](https://www.boat-lifestyle.com/products/boat-airdopes-plus-421-anc) | Deneysel (yalnız ortak katman) |
| boAt Airdopes Clip | dinleme modu bilgisi yok | — | — | — | [1](https://www.boat-lifestyle.com/products/boat-airdopes-clip) | Deneysel (yalnız ortak katman) |
| boAt Rockerz Plus 450 ANC | ANC | — | — | — | [1](https://www.boat-lifestyle.com/products/boat-rockerz-plus-450-anc) | Deneysel (yalnız ortak katman) |
| boAt Nirvana Eutopia 2 ANC | ANC, uyarlanır | — | — | — | [1](https://www.boat-lifestyle.com/products/nirvana-eutopia-2-anc) | Deneysel (yalnız ortak katman) |

## Bowers & Wilkins

| Model | Kulaklığın özellikleri | Uygulamadan ayarlanan | Uygulamada gösterilen | Kontrol kaynağı | Ürün bilgisi | Test |
|---|---|---|---|---|---|---|
| Px7 S3 | ANC | — | — | — | [1](https://www.bowerswilkins.com/en-us/product/over-ear-headphones/px7-s3/301020.html) | Deneysel (yalnız ortak katman) |
| Px8 S2 | ANC | — | — | — | [1](https://www.bowerswilkins.com/en-us/product/over-ear-headphones/px8-s2/301021.html) | Deneysel (yalnız ortak katman) |
| Px7 S2e | ANC | — | — | — | [1](https://www.bowerswilkins.com/en-us/product/over-ear-headphones/px7-s2e/300866.html) | Deneysel (yalnız ortak katman) |
| Pi8 | ANC, çoklu bağlantı | — | — | — | [1](https://www.bowerswilkins.com/en-us/product/wireless-earbuds/pi8-mclaren/301045.html) | Deneysel (yalnız ortak katman) |
| Pi7 S2 | ANC, uyarlanır | — | — | — | [1](https://www.bowerswilkins.com/en-us/product/wireless-earbuds/pi7-s2/300650.html) | Deneysel (yalnız ortak katman) |

## Denon

| Model | Kulaklığın özellikleri | Uygulamadan ayarlanan | Uygulamada gösterilen | Kontrol kaynağı | Ürün bilgisi | Test |
|---|---|---|---|---|---|---|
| Denon PerL Pro | ANC, ortam sesi, uyarlanır, çoklu bağlantı | — | — | — | [1](https://www.denon.com/product/wireless-earbuds/perl-pro/AHC15PL.html) | Deneysel (yalnız ortak katman) |
| Denon PerL | ANC, ortam sesi | — | — | — | [1](https://www.denon.com/product/wireless-earbuds/perl/AHC10PL.html) | Deneysel (yalnız ortak katman) |
| Denon AH-GC30 | ANC | — | — | — | [1](https://www.denon.com/en-us/product/archive-noise-canceling/ah-gc30/137258.html) | Deneysel (yalnız ortak katman) |
| Denon AH-GC25W | dinleme modu bilgisi yok | — | — | — | [1](https://www.denon.com/en-us/product/archive-noise-canceling/ah-gc25w/137260.html) | Deneysel (yalnız ortak katman) |

## EarFun

| Model | Kulaklığın özellikleri | Uygulamadan ayarlanan | Uygulamada gösterilen | Kontrol kaynağı | Ürün bilgisi | Test |
|---|---|---|---|---|---|---|
| EarFun Air Pro 4 | ANC, uyarlanır, çoklu bağlantı | — | — | — | [1](https://www.myearfun.com/headphones/earfun-air-pro-4-adaptive-anc-true-wireless-earbuds-glossy-white) | Deneysel (yalnız ortak katman) |
| EarFun Air Pro 4+ | ANC, uyarlanır | — | — | — | [1](https://www.myearfun.com/headphones/earfun-air-pro-4-plus-hi-res-adaptive-anc-true-wireless-earbuds-black) | Deneysel (yalnız ortak katman) |
| EarFun Air Pro 3 | ANC, çoklu bağlantı | — | — | — | [1](https://www.myearfun.com/headphones/earfun-air-pro-3-le-audio-anc-true-wireless-earbuds-black) | Deneysel (yalnız ortak katman) |
| EarFun Free Pro 3 | ANC, çoklu bağlantı | — | — | — | [1](https://www.myearfun.com/headphones/earfun-free-pro-3-hi-res-anc-true-wireless-earbuds-white) | Deneysel (yalnız ortak katman) |
| EarFun Tune Pro | ANC, ortam sesi, çoklu bağlantı | — | — | — | [1](https://www.myearfun.com/headphones/earfun-tune-pro-hi-res-wireless-headphone-black) | Deneysel (yalnız ortak katman) |
| EarFun Wave Life | ANC, çoklu bağlantı | — | — | — | [1](https://www.myearfun.com/headphones/earfun-wave-life-hybrid-anc-wireless-headphones-black) | Deneysel (yalnız ortak katman) |

## Edifier

| Model | Kulaklığın özellikleri | Uygulamadan ayarlanan | Uygulamada gösterilen | Kontrol kaynağı | Ürün bilgisi | Test |
|---|---|---|---|---|---|---|
| Edifier W830NB | ANC, çoklu bağlantı | — | — | — | [1](https://edifier-online.com/products/w830nb-wireless-over-ear-headphones-with-active-noise-cancellation) | Deneysel (yalnız ortak katman) |
| Edifier W820NB Plus Gen 2 | ANC, çoklu bağlantı | — | — | — | [1](https://edifier-online.com/products/w820nb-plus-gen-2-wireless-over-ear-noise-cancelling-headphones) | Deneysel (yalnız ortak katman) |
| Edifier WH950NB Gen2 | ANC | — | — | — | [1](https://edifier-online.com/products/wh950nb-gen2-noise-cancellation-headphones) | Deneysel (yalnız ortak katman) |
| Edifier WH700NB Pro | ANC, çoklu bağlantı | — | — | — | [1](https://edifier-online.com/products/wh700nb-pro-wireless-active-noise-cancellation-over-ear-headphones) | Deneysel (yalnız ortak katman) |
| Edifier ES850NB | ANC | — | — | — | [1](https://edifier-online.com/products/es850nb-active-noise-cancelling-headphones) | Deneysel (yalnız ortak katman) |
| Edifier Stax Spirit S5 | dinleme modu bilgisi yok | — | — | — | [1](https://edifier-online.com/products/stax-spirit-s5-wireless-planar-magnetic-headphones) | Deneysel (yalnız ortak katman) |

## final

| Model | Kulaklığın özellikleri | Uygulamadan ayarlanan | Uygulamada gösterilen | Kontrol kaynağı | Ürün bilgisi | Test |
|---|---|---|---|---|---|---|
| final ZE8000 MK2 | ortam sesi | — | — | — | [1](https://final-inc.com/products/ze8000mk2-jp) | Deneysel (yalnız ortak katman) |
| final ZE8000 | dinleme modu bilgisi yok | — | — | — | [1](https://final-inc.com/products/ze8000-jp) | Deneysel (yalnız ortak katman) |
| final ZE3000 | dinleme modu bilgisi yok | — | — | — | [1](https://snext-final.com/en/products/detail/ZE3000) | Deneysel (yalnız ortak katman) |
| final ZE3000 SV | ANC | — | — | — | [1](https://final-inc.com/products/ze3000-sv-jp) | Deneysel (yalnız ortak katman) |
| final UX3000 | ANC | — | — | — | [1](https://final-inc.com/products/ux3000-jp) | Deneysel (yalnız ortak katman) |
| final UX5000 | dinleme modu bilgisi yok | — | — | — | [1](https://final-inc.com/products/ux5000-jp) | Deneysel (yalnız ortak katman) |

## Focal

| Model | Kulaklığın özellikleri | Uygulamadan ayarlanan | Uygulamada gösterilen | Kontrol kaynağı | Ürün bilgisi | Test |
|---|---|---|---|---|---|---|
| Focal Bathys | ANC, ortam sesi, çoklu bağlantı | — | — | — | [1](https://www.focal.com/products/bathys) | Deneysel (yalnız ortak katman) |
| Focal Bathys MG | ANC, ortam sesi | — | — | — | [1](https://www.focal.com/products/bathys-mg) | Deneysel (yalnız ortak katman) |

## Grado

| Model | Kulaklığın özellikleri | Uygulamadan ayarlanan | Uygulamada gösterilen | Kontrol kaynağı | Ürün bilgisi | Test |
|---|---|---|---|---|---|---|
| Grado GW200 | dinleme modu bilgisi yok, çoklu bağlantı | — | — | — | [1](https://gradolabs.com/products/gw200) | Deneysel (yalnız ortak katman) |

## Haylou

| Model | Kulaklığın özellikleri | Uygulamadan ayarlanan | Uygulamada gösterilen | Kontrol kaynağı | Ürün bilgisi | Test |
|---|---|---|---|---|---|---|
| HAYLOU S40 | ANC | — | — | — | [1](https://www.haylou.com/products/haylou-s40) | Deneysel (yalnız ortak katman) |
| HAYLOU S35 ANC | ANC | — | — | — | [1](https://www.haylou.com/products/haylou-s35-anc) | Deneysel (yalnız ortak katman) |
| HAYLOU S30 | ANC | — | — | — | [1](https://www.haylou.com/products/haylou-s30-anc-headphones) | Deneysel (yalnız ortak katman) |
| HAYLOU Flowbuds N55 | dinleme modu bilgisi yok | — | — | — | [1](https://www.haylou.com/products/haylou-flowbuds-n55) | Deneysel (yalnız ortak katman) |
| HAYLOU Flowbuds N50 | ANC | — | — | — | [1](https://www.haylou.com/products/haylou-flowbuds-n50) | Deneysel (yalnız ortak katman) |
| HAYLOU W1 ANC | ANC | — | — | — | [1](https://www.haylou.com/products/haylou-w1-anc-tws-earbuds) | Deneysel (yalnız ortak katman) |

## HONOR

| Model | Kulaklığın özellikleri | Uygulamadan ayarlanan | Uygulamada gösterilen | Kontrol kaynağı | Ürün bilgisi | Test |
|---|---|---|---|---|---|---|
| HONOR Earbuds 4 | dinleme modu bilgisi yok | — | — | — | [1](https://www.honor.com/global/audio/honor-earbuds-4/spec/) | Deneysel (yalnız ortak katman) |
| HONOR Earbuds 3 Pro | dinleme modu bilgisi yok, çoklu bağlantı | — | — | — | [1](https://www.honor.com/global/audio/honor-earbuds-3-pro/spec/) | Deneysel (yalnız ortak katman) |
| HONOR Earbuds X10 Pro | dinleme modu bilgisi yok, çoklu bağlantı | — | — | — | [1](https://www.honor.com/global/audio/honor-earbuds-x10-pro/spec/) | Deneysel (yalnız ortak katman) |
| HONOR Earbuds Clip | dinleme modu bilgisi yok, çoklu bağlantı | — | — | — | [1](https://www.honor.com/global/audio/honor-earbuds-clip/spec/) | Deneysel (yalnız ortak katman) |
| HONOR Earbuds Open | dinleme modu bilgisi yok, çoklu bağlantı | — | — | — | [1](https://www.honor.com/global/audio/honor-earbuds-open/spec/) | Deneysel (yalnız ortak katman) |

## HyperX

| Model | Kulaklığın özellikleri | Uygulamadan ayarlanan | Uygulamada gösterilen | Kontrol kaynağı | Ürün bilgisi | Test |
|---|---|---|---|---|---|---|
| HyperX Cloud III S Wireless | dinleme modu bilgisi yok | — | — | — | [1](https://hyperx.com/products/hyperx-cloud-iii-s-wireless-gaming-headset) | Deneysel (yalnız ortak katman) |
| HyperX Cloud Alpha 2 Wireless | dinleme modu bilgisi yok | — | — | — | [1](https://hyperx.com/products/hyperx-cloud-alpha-2-wireless-gaming-headset) | Deneysel (yalnız ortak katman) |
| HyperX Cloud Flight 2 Wireless | dinleme modu bilgisi yok | — | — | — | [1](https://hyperx.com/products/hyperx-cloud-flight-2-wireless-gaming-headset) | Deneysel (yalnız ortak katman) |
| HyperX Cirro Buds Pro | ANC, ortam sesi | — | — | — | [1](https://row.hyperx.com/products/hyperx-cirro-buds-pro-true-wireless-earbuds) | Deneysel (yalnız ortak katman) |

## JLab

| Model | Kulaklığın özellikleri | Uygulamadan ayarlanan | Uygulamada gösterilen | Kontrol kaynağı | Ürün bilgisi | Test |
|---|---|---|---|---|---|---|
| JLab JBuds Lux ANC | ANC, ortam sesi | — | — | — | [1](https://www.jlab.com/products/jbuds-lux-anc-headphones-navy) | Deneysel (yalnız ortak katman) |
| JLab JBuds Mini ANC | ANC, ortam sesi | — | — | — | [1](https://www.jlab.com/products/jbuds-mini-anc-true-wireless-earbuds-blue) | Deneysel (yalnız ortak katman) |
| JLab JBuds Pods ANC | ANC, ortam sesi | — | — | — | [1](https://www.jlab.com/products/jbuds-pods-anc-true-wireless-earbuds-black) | Deneysel (yalnız ortak katman) |
| JLab Epic Pods ANC | ANC, uyarlanır | — | — | — | [1](https://www.jlab.com/products/epic-pods-anc-true-wireless-earbuds-black) | Deneysel (yalnız ortak katman) |
| JLab Epic Sport ANC 3 | ANC, ortam sesi | — | — | — | [1](https://www.jlab.com/products/epic-sport-anc-3-true-wireless-earbuds-black) | Deneysel (yalnız ortak katman) |
| JLab Epic Lux Lab Edition ANC | ANC, uyarlanır | — | — | — | [1](https://www.jlab.com/products/epic-lux-lab-edition-anc-over-ear-headphones-black) | Deneysel (yalnız ortak katman) |

## LG

| Model | Kulaklığın özellikleri | Uygulamadan ayarlanan | Uygulamada gösterilen | Kontrol kaynağı | Ürün bilgisi | Test |
|---|---|---|---|---|---|---|
| LG TONE Free T90S | ANC, uyarlanır | — | — | — | [1](https://www.lg.com/au/wireless-earbuds/tone-free/tone-t90s-black/) | Deneysel (yalnız ortak katman) |

## Logitech

| Model | Kulaklığın özellikleri | Uygulamadan ayarlanan | Uygulamada gösterilen | Kontrol kaynağı | Ürün bilgisi | Test |
|---|---|---|---|---|---|---|
| Logitech Zone Vibe Wireless | dinleme modu bilgisi yok, çoklu bağlantı | — | — | — | [1](https://www.logitech.com/en-us/business/shop/p/zone-vibe-wireless) | Deneysel (yalnız ortak katman) |
| Logitech Zone Vibe 100 | dinleme modu bilgisi yok | — | — | — | [1](https://www.logitech.com/en-us/shop/p/zone-vibe-100-refurbished) [2](https://www.logitech.com/assets/66237/logitech-zone-vibe-100-setup-guide.pdf) | Deneysel (yalnız ortak katman) |
| Logitech Zone 300 | dinleme modu bilgisi yok, çoklu bağlantı | — | — | — | [1](https://www.logitech.com/en-us/shop/p/zone-300-wireless-headset) | Deneysel (yalnız ortak katman) |
| Logitech G735 | dinleme modu bilgisi yok | — | — | — | [1](https://www.logitechg.com/en-us/shop/p/g735-wireless-bluetooth-headset) | Deneysel (yalnız ortak katman) |

## Master & Dynamic

| Model | Kulaklığın özellikleri | Uygulamadan ayarlanan | Uygulamada gösterilen | Kontrol kaynağı | Ürün bilgisi | Test |
|---|---|---|---|---|---|---|
| MW75 | ANC, uyarlanır | — | — | — | [1](https://www.masterdynamic.com/products/mw75-active-noise-cancelling-wireless-headphones) | Deneysel (yalnız ortak katman) |
| MW09 | ANC, uyarlanır | — | — | — | [1](https://www.masterdynamic.com/products/mw09) | Deneysel (yalnız ortak katman) |
| MW08 Sport | ANC, ortam sesi, çoklu bağlantı | — | — | — | [1](https://www.masterdynamic.com/products/mw08-sport-active-noise-cancelling-true-wireless-earphones) | Deneysel (yalnız ortak katman) |
| MH40 Wireless | dinleme modu bilgisi yok, çoklu bağlantı, Fast Pair | — | Fast Pair açılırsa: pil, yazılım sürümü, ANC durumu | — | [1](https://www.masterdynamic.com/products/mh40-wireless-over-ear-headphones-v2) | Deneysel (yalnız ortak katman) |
| MG20 | dinleme modu bilgisi yok | — | — | — | [1](https://www.masterdynamic.com/products/mg20-wireless-gaming-headphones) | Deneysel (yalnız ortak katman) |
| MW50+ | dinleme modu bilgisi yok | — | — | — | [1](https://www.masterdynamic.com/products/mw50-wireless-on-and-over-ear-headphones) | Deneysel (yalnız ortak katman) |

## Microsoft Surface

| Model | Kulaklığın özellikleri | Uygulamadan ayarlanan | Uygulamada gösterilen | Kontrol kaynağı | Ürün bilgisi | Test |
|---|---|---|---|---|---|---|
| Surface Headphones 2 | ANC | — | — | — | [1](https://www.microsoft.com/en-us/p/surface-headphones-2/8wq0bsx7g523) | Deneysel (yalnız ortak katman) |
| Surface Headphones 2+ | ANC, takma algılama | — | — | — | [1](https://learn.microsoft.com/en-us/surface/surface-headphones) | Deneysel (yalnız ortak katman) |
| Surface Earbuds | dinleme modu bilgisi yok | — | — | — | [1](https://www.microsoft.com/en-us/d/product/8sv14cf5hpmj) | Deneysel (yalnız ortak katman) |

## Moondrop

| Model | Kulaklığın özellikleri | Uygulamadan ayarlanan | Uygulamada gösterilen | Kontrol kaynağı | Ürün bilgisi | Test |
|---|---|---|---|---|---|---|
| Moondrop Golden Ages | dinleme modu bilgisi yok | — | — | — | [1](https://moondroplab.com/en/products/golden-ages) | Deneysel (yalnız ortak katman) |
| Moondrop Golden Ages 2 | dinleme modu bilgisi yok | — | — | — | [1](https://moondroplab.com/en/products/golden-ages-2) | Deneysel (yalnız ortak katman) |
| Moondrop Space Travel | dinleme modu bilgisi yok | — | — | — | [1](https://moondroplab.com/cn/products/space-travel) | Deneysel (yalnız ortak katman) |
| Moondrop EDGE | ANC | — | — | — | [1](https://moondroplab.com/cn/products/edge) | Deneysel (yalnız ortak katman) |

## Motorola

| Model | Kulaklığın özellikleri | Uygulamadan ayarlanan | Uygulamada gösterilen | Kontrol kaynağı | Ürün bilgisi | Test |
|---|---|---|---|---|---|---|
| moto buds loop | dinleme modu bilgisi yok | — | — | — | [1](https://www.motorola.com/us/en/p/motoaccessories/moto-buds-loop/pg38c07168) | Deneysel (yalnız ortak katman) |

## Noise

| Model | Kulaklığın özellikleri | Uygulamadan ayarlanan | Uygulamada gösterilen | Kontrol kaynağı | Ürün bilgisi | Test |
|---|---|---|---|---|---|---|
| Noise Master Buds | ANC, uyarlanır | — | — | — | [1](https://www.gonoise.com/products/noise-master-buds-truly-wireless-earbuds) | Deneysel (yalnız ortak katman) |
| Noise Master Buds 2 | ANC, ortam sesi | — | — | — | [1](https://www.gonoise.com/products/noise-master-buds-2-truly-wireless-bluetooth-earbuds) | Deneysel (yalnız ortak katman) |
| Noise Master Buds Max | ANC, uyarlanır, takma algılama | — | — | — | [1](https://www.gonoise.com/products/noise-master-buds-max-wireless-headphone) | Deneysel (yalnız ortak katman) |
| Noise Airwave Max 5 | ANC, uyarlanır | — | — | — | [1](https://www.gonoise.com/products/noise-airwave-max-5-headphone) | Deneysel (yalnız ortak katman) |
| Noise Airwave Max 6 | ANC, uyarlanır | — | — | — | [1](https://www.gonoise.com/products/noise-airwave-max-6-headphone) | Deneysel (yalnız ortak katman) |
| Noise Air Buds Pro 6 | ANC | — | — | — | [1](https://www.gonoise.com/products/noise-air-buds-pro-6-earbuds) | Deneysel (yalnız ortak katman) |

## OPPO

| Model | Kulaklığın özellikleri | Uygulamadan ayarlanan | Uygulamada gösterilen | Kontrol kaynağı | Ürün bilgisi | Test |
|---|---|---|---|---|---|---|
| OPPO Enco X4 | ANC, ortam sesi, uyarlanır | — | — | — | [1](https://www.oppo.com/en/newsroom/press/oppo-launches-enco-x4-with-dynaudio-co-tuned-acoustic-system/) | Deneysel (yalnız ortak katman) |
| OPPO Enco X3s | ANC, ortam sesi | — | — | — | [1](https://www.oppo.com/en/newsroom/press/oppo-enco-x3s-earbuds/) | Deneysel (yalnız ortak katman) |
| OPPO Enco X3i | ANC, ortam sesi | — | — | — | [1](https://www.oppo.com/en/accessories/enco-x3i/specs/) | Deneysel (yalnız ortak katman) |
| OPPO Enco Air5 | ANC, çoklu bağlantı | — | — | — | [1](https://www.oppo.com/en/newsroom/press/oppo-launches-enco-air5/) | Deneysel (yalnız ortak katman) |
| OPPO Enco Air4 Pro | ANC | — | — | — | [1](https://www.oppo.com/en/accessories/enco-air4-pro/specs/) | Deneysel (yalnız ortak katman) |
| OPPO Enco Clip2 | dinleme modu bilgisi yok, çoklu bağlantı | — | — | — | [1](https://www.oppo.com/en/newsroom/press/oppo-launches-enco-clip2/) | Deneysel (yalnız ortak katman) |

## Philips

| Model | Kulaklığın özellikleri | Uygulamadan ayarlanan | Uygulamada gösterilen | Kontrol kaynağı | Ürün bilgisi | Test |
|---|---|---|---|---|---|---|
| Philips TAH9505 | ANC, çoklu bağlantı | — | — | — | [1](https://www.usa.philips.com/c-p/TAH9505BK_00/over-ear-wireless-headphones) | Deneysel (yalnız ortak katman) |
| Philips TAH8506 | ANC, çoklu bağlantı | — | — | — | [1](https://www.philips.co.uk/c-p/TAH8506BK_00/wireless-headphones) | Deneysel (yalnız ortak katman) |
| Philips TAT8506 | ANC | — | — | — | [1](https://www.usa.philips.com/c-p/TAT8506BK_00/true-wireless-headphones) | Deneysel (yalnız ortak katman) |

## Poly (Plantronics)

| Model | Kulaklığın özellikleri | Uygulamadan ayarlanan | Uygulamada gösterilen | Kontrol kaynağı | Ürün bilgisi | Test |
|---|---|---|---|---|---|---|
| Poly Voyager Free 60 | ANC, ortam sesi, uyarlanır | — | — | — | [1](https://www.hp.com/us-en/poly/headsets/bluetooth-headsets-and-earbuds/voyager-free-60.html) | Deneysel (yalnız ortak katman) |
| Poly Voyager Surround 80 | ANC, uyarlanır | — | — | — | [1](https://www.hp.com/emea_middle_east-en/poly/headsets/bluetooth-headsets-and-earbuds/voyager-surround-series.html) | Deneysel (yalnız ortak katman) |
| Poly Voyager Focus 2 | ANC | — | — | — | [1](https://www.hp.com/us-en/poly/headsets/bluetooth-headsets-and-earbuds/voyager-focus-2.html) | Deneysel (yalnız ortak katman) |

## QCY

| Model | Kulaklığın özellikleri | Uygulamadan ayarlanan | Uygulamada gösterilen | Kontrol kaynağı | Ürün bilgisi | Test |
|---|---|---|---|---|---|---|
| QCY MeloBuds N70 | ANC, uyarlanır | — | — | — | [1](https://www.qcy.com/products/qcy-melobuds-n70) | Deneysel (yalnız ortak katman) |
| QCY MeloBuds N65 | ANC, uyarlanır | — | — | — | [1](https://www.qcy.com/products/melobuds-n65) | Deneysel (yalnız ortak katman) |
| QCY MeloBuds N60 | ANC, çoklu bağlantı | — | — | — | [1](https://www.qcy.com/products/qcy-melobuds-n60) | Deneysel (yalnız ortak katman) |
| QCY MeloBuds N50 | ANC, ortam sesi, uyarlanır | — | — | — | [1](https://www.qcy.com/products/qcy-melobuds-n50) | Deneysel (yalnız ortak katman) |
| QCY MeloBuds A30 | ANC, uyarlanır | — | — | — | [1](https://www.qcy.com/products/melobuds-a30) | Deneysel (yalnız ortak katman) |
| QCY MeloBuds Pro | ANC, ortam sesi, uyarlanır, takma algılama | ANC (uyarlanır, iç mekân, günlük yol, gürültülü ortam, rüzgâr), ortam sesi (6 düzey, konuşma), normal, takma algılama, oyun modu | pil (sol, sağ), ayarların durumu | qcyx `e3094f3` (MIT); docs/protocols/qcy.md | [1](https://www.qcy.com/products/qcy-melobuds-pro) | Deneysel (kaynağın sahibi veya kullanıcısı denemiş) |

## Razer

| Model | Kulaklığın özellikleri | Uygulamadan ayarlanan | Uygulamada gösterilen | Kontrol kaynağı | Ürün bilgisi | Test |
|---|---|---|---|---|---|---|
| Razer BlackShark V3 Pro | ANC, ortam sesi | — | — | — | [1](https://www.razer.com/gaming-headsets/razer-blackshark-v3-pro) | Deneysel (yalnız ortak katman) |
| Razer Kraken V4 Pro | dinleme modu bilgisi yok | — | — | — | [1](https://www.razer.com/gaming-headsets/razer-kraken-v4-pro) | Deneysel (yalnız ortak katman) |
| Razer Barracuda | dinleme modu bilgisi yok | — | — | — | [1](https://www.razer.com/gaming-headsets/razer-barracuda) | Deneysel (yalnız ortak katman) |
| Razer Barracuda X Chroma | dinleme modu bilgisi yok | — | — | — | [1](https://www.razer.com/gaming-headsets/razer-barracuda-x-chroma) | Deneysel (yalnız ortak katman) |
| Razer Barracuda Pro | ANC, ortam sesi | — | — | — | [1](https://www.razer.com/gaming-headsets/razer-barracuda-pro) | Deneysel (yalnız ortak katman) |

## realme

| Model | Kulaklığın özellikleri | Uygulamadan ayarlanan | Uygulamada gösterilen | Kontrol kaynağı | Ürün bilgisi | Test |
|---|---|---|---|---|---|---|
| realme Buds Air7 Pro | dinleme modu bilgisi yok | ANC (akıllı, yüksek, orta, düşük), ortam sesi, kapalı, uzamsal ses, oyun modu, çoklu bağlantı, kulak içi algılama | pil (sol, sağ, kutu), ayarların durumu | realme-buds-control `4f67c98` (MIT); docs/protocols/realme.md | [1](https://www.realme.com/global/more-products/realme-buds-air-7-pro) | Deneysel (kaynağın sahibi veya kullanıcısı denemiş) |
| realme Buds Air 6 Pro | dinleme modu bilgisi yok | — | — | — | [1](https://www.realme.com/global/more-products/realme-buds-air-6-pro) | Deneysel (yalnız ortak katman) |
| realme Buds Air 6 | dinleme modu bilgisi yok | — | — | — | [1](https://www.realme.com/in/realme-buds-air-6) | Deneysel (yalnız ortak katman) |
| realme Buds Air 5 Pro | ANC | — | — | — | [1](https://www.realme.com/in/realme-buds-air-5-pro) | Deneysel (yalnız ortak katman) |
| realme Buds Air 5 | dinleme modu bilgisi yok | — | — | — | [1](https://www.realme.com/in/realme-buds-air-5) | Deneysel (yalnız ortak katman) |
| realme Buds T300 | dinleme modu bilgisi yok | — | — | — | [1](https://www.realme.com/in/realme-buds-t300) | Deneysel (yalnız ortak katman) |
| realme Buds Air Pro | ANC, ortam sesi | — | — | — | [1](https://www.realme.com/global/realme-buds-air-pro) | Deneysel (yalnız ortak katman) |

## Shokz

| Model | Kulaklığın özellikleri | Uygulamadan ayarlanan | Uygulamada gösterilen | Kontrol kaynağı | Ürün bilgisi | Test |
|---|---|---|---|---|---|---|
| OpenFit Pro | dinleme modu bilgisi yok | — | — | — | [1](https://shokz.com/products/openfit-pro) | Deneysel (yalnız ortak katman) |
| OpenFit 2+ | dinleme modu bilgisi yok | — | — | — | [1](https://shokz.com/products/openfit2plus) | Deneysel (yalnız ortak katman) |
| OpenFit 2 | dinleme modu bilgisi yok | — | — | — | [1](https://shokz.com/products/openfit2) | Deneysel (yalnız ortak katman) |
| OpenDots 2 | dinleme modu bilgisi yok | — | — | — | [1](https://shokz.com/products/opendots-2) | Deneysel (yalnız ortak katman) |
| OpenRun Pro 2 | dinleme modu bilgisi yok | — | — | — | [1](https://shokz.com/products/openrunpro2) | Deneysel (yalnız ortak katman) |
| OpenComm2 (2025) | dinleme modu bilgisi yok | — | — | — | [1](https://shokz.com/products/opencomm2-2025-upgrade) | Deneysel (yalnız ortak katman) |

## SoundPEATS

| Model | Kulaklığın özellikleri | Uygulamadan ayarlanan | Uygulamada gösterilen | Kontrol kaynağı | Ürün bilgisi | Test |
|---|---|---|---|---|---|---|
| SoundPEATS Air5 Pro+ | ANC, uyarlanır, çoklu bağlantı | — | — | — | [1](https://soundpeats.com/products/air5-pro-plus-tws-earbuds-xmems-10mm-drivers-hi-res-audio-ldac-aptx-lossless) | Deneysel (yalnız ortak katman) |
| SoundPEATS CC3 Pro | dinleme modu bilgisi yok, çoklu bağlantı | — | — | — | [1](https://soundpeats.com/products/cc3-pro) | Deneysel (yalnız ortak katman) |
| SoundPEATS UU2 | dinleme modu bilgisi yok, çoklu bağlantı | — | — | — | [1](https://soundpeats.com/products/uu2-clip-on-earbuds) | Deneysel (yalnız ortak katman) |
| SoundPEATS Clip1 | dinleme modu bilgisi yok, çoklu bağlantı | — | — | — | [1](https://soundpeats.com/products/clip1) | Deneysel (yalnız ortak katman) |
| SoundPEATS Cove Pro | ANC, uyarlanır | — | — | — | [1](https://soundpeats.com/products/cove-pro-over-ear-headphones-56db-adaptive-anc-headphones-with-95h-playtime-7-mic-ai-enc) | Deneysel (yalnız ortak katman) |
| SoundPEATS Air6 HS | dinleme modu bilgisi yok | — | — | — | [1](https://soundpeats.com/products/air6-hs-semi-in-ear-earbuds) | Deneysel (yalnız ortak katman) |

## TOZO

| Model | Kulaklığın özellikleri | Uygulamadan ayarlanan | Uygulamada gösterilen | Kontrol kaynağı | Ürün bilgisi | Test |
|---|---|---|---|---|---|---|
| TOZO Golden X1 | dinleme modu bilgisi yok | — | — | — | [1](https://www.tozostore.com/products/golden-x1) | Deneysel (yalnız ortak katman) |
| TOZO OpenWear | dinleme modu bilgisi yok | — | — | — | [1](https://www.tozostore.com/products/openwear) | Deneysel (yalnız ortak katman) |
| TOZO OpenOrb | dinleme modu bilgisi yok | — | — | — | [1](https://www.tozostore.com/products/openorb) | Deneysel (yalnız ortak katman) |
| TOZO OpenReal | dinleme modu bilgisi yok | — | — | — | [1](https://www.tozostore.com/products/openreal) | Deneysel (yalnız ortak katman) |

## UGREEN

| Model | Kulaklığın özellikleri | Uygulamadan ayarlanan | Uygulamada gösterilen | Kontrol kaynağı | Ürün bilgisi | Test |
|---|---|---|---|---|---|---|
| UGREEN HiTune Max5c | ANC | — | — | — | [1](https://us.ugreen.com/products/hitune-max-5c-bluetooth-headphones-over-ear-noise-canceling-hi-res) | Deneysel (yalnız ortak katman) |
| UGREEN ClipBuds Pro 2 | dinleme modu bilgisi yok | — | — | — | [1](https://us.ugreen.com/products/ugreen-clipbuds-pro2-open-ear-earbuds) | Deneysel (yalnız ortak katman) |

## Bekleyen modeller

Resmî ürün sayfası betikle açılamadığı ya da sayfada modelin adı bulunamadığı için kataloğa alınmadı.

- Amazon (Echo Buds): Echo Buds (2nd Gen)
- Cambridge Audio: Melomania M100, Melomania P100 SE, Melomania A100
- LG: LG TONE Free T90Q, LG TONE Free FP9
- Panasonic: Panasonic RZ-S500W, Panasonic RB-M700B, Panasonic RZ-B210W
- UGREEN: UGREEN HiTune S3
- akg: N60NC Wireless, K371-BT, Y500 Wireless
- audio-technica: ATH-M50xBT, ATH-TWX7, ATH-CKS50TW, ATH-ANC300TW, ATH-SR30BT
- bang-olufsen: Beoplay H9i, Beoplay Portal
- bose: Sport Open Earbuds
- huawei: HUAWEI FreeBuds 5i
- jabra: Jabra Elite 45h
- jbl: JBL Tour Pro 2, JBL Live Pro 2 TWS, JBL Tune 510BT, JBL Tune 520BT, JBL Tune 760NC, JBL Tune Buds 2, JBL Tune Flex, JBL Endurance Peak 3
- samsung: Gear IconX (2018)
