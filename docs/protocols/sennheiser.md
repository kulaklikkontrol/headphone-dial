# Sennheiser MOMENTUM 4 — uygulama notu

Kaynaklar (ikisi de MIT, okundu 19.11.2026). Protokol olguları ve cihaz yakalamaları kullanıldı. Telif ve lisans metni uygulama paketinde yer alır. [Üçüncü taraf bildirimi](../../Resources/ThirdPartyNotices.txt).

- **S** = https://github.com/skurtz97/momentum-anc `docs/protocol.md`, commit `cc9d4a1` — yazarın kendi M4'ünden (model "M4AEBT PRIDE", yazılım 3.38.3) birebir yakalamalar.
- **D** = https://github.com/DanSmith888/omarchy-momentum4 `PROTOCOL.md`, commit `3710f15` — kendi cihaz gözlemi.

Resmî Sennheiser dokümanı yoktur.

| Konu | Değer | Kaynak |
|---|---|---|
| Taşıma | RFCOMM, servis UUID `a2129ff3-081b-4c45-8afe-469d9c4842ec` (M4'te kanal 15). UUID EIR'de yok → ad eşleşmesi ("MOMENTUM 4") | S, D |
| Uyarı | Kanal 14 Apple iAP2'dir; oraya GAIA göndermek kulaklığı kapatır. Adaptör kanalı numarayla açmaz, servis UUID'sini arar | S, D |
| Çerçeve | `FF 03` · veri uzunluğu (u16 BE) · üretici `04 95` · komut (u16 BE) · veri | S, D |
| Yanıt biçimleri | başarı = komut \| 0x0100, hata = komut \| 0x0180 (kod `05` hatalı yük, `83` aralık dışı), bildirim = komut \| 0x0080 | D (S ile uyumlu) |
| Pil | GET `0603` → `0703` `[yüzde]`; yakalama `…06 03` → `…07 03 5A` (90 %) | S |
| ANC | SET `1A04` `[0/1]` → `1B04`; GET `1A05` → `1B05` `[0/1]` | S |
| Gürültü modları | GET `1A01` → 3 × `(mod, durum)`: 1 rüzgâr 0 kapalı / 1 en yüksek / 2 otomatik, 2 ortam sesi 0/1, 3 uyarlanır 0/1; SET `1A00` `[mod, durum]` | S |
| Bas güçlendirme | SET `1008` `[0/1]`, GET `1009` → `1109` `[0/1]` | S |
| Yazılım | GET `1201` → `1301` 3 × u16; yakalama `00 03 00 26 00 03` = 3.38.3 | S |
| Model | GET `1206` → `1306` NUL ile biten metin | S |
| EQ aralığı | GET `1000` → `1100` `[bant, en az, en çok]`; yakalama `05 C4 3C 00 00` = 5 bant, −60…+60 | S |
| EQ bandı yaz | SET `1001` `[bant, kazanç]` → `1101`; yakalama `FF 03 00 02 04 95 10 01 00 E2` (bant 0, −3 dB). Bantlar 0-4; 5 ve üstü `83` (aralık dışı) | S, D |
| EQ bandı oku | GET `1002` `[bant]` → `1102` `[kazanç]`; yakalama `FF 03 00 01 04 95 11 02 E2`. Kazanç işaretli bayt, dB × 10 (`E2` = −30 = −3 dB). Yanıt bant numarası taşımaz → istekle sırayla eşlenir | S, D |
| Modları yazma | `1A00` tüm `1A01` tablosunu (3 çift, 6 bayt) yazar; D kısmi yazmanın reddedildiğini, S tek çiftin kabul edildiğini söylüyor → uygulama her zaman tam tabloyu yazar | S, D |
| ⚠️ `0x06xx` | Güç/sistem grubu: `0607` ve tarama sırasında başka `06xx` numaraları bağlantıyı düşürdü, kulaklık yeniden başlatma istedi | D |
| Akış | İstekler sırayla, aynı anda bir tane (yanıtlar hangi isteğe ait olduğunu taşımaz) | S |

Alınmayanlar: ortam sesi seviyesi `1A02`/`1A03` (S: M4'te hep `00`; kaynaklar çelişiyor), bildirim kaydı `0007` + özellik numarası ve S'nin "documented but not implemented" tablosu (S bunları APK analizine dayandırıyor).

Alınmayanlar (1.6): EQ merkez frekansı/Q/filtre tipi (`100b`/`100d`/`100f`), ses modu `0803`, otomatik kapanma `0600`/`0601` (06xx grubu), bant sıfırlama biçimi `1001 [bant]`.

## Uygulama (1.6)

- Bağlanınca model → yazılım → pil → ANC → modlar → bas → EQ aralığı okunur; aralık yanıtı her bant için bir `1002` okuması sıraya ekler. "Durumu yenile" yalnız pili yeniden ister.
- Ayarlar → Deneysel marka adaptörleri → Sennheiser açıkken bölümde ANC, ortam sesi, uyarlanır ANC, rüzgâr azaltma, bas güçlendirme ve 5 EQ bandı değiştirilebilir. Her yazmadan sonra aynı değer geri okunur; arayüz okunan değeri gösterir (1.7'ye kadar bölüm yeniden çizilmediği için ilk okunan değerde kalıyordu; 30.11.2026 TestFlight bildirimi). Okunan değer istenenden farklıysa, kulaklık hata dönerse ya da yanıt vermezse bölümde "Kulaklık son değişikliği uygulamadı" yazar.
- **İzin listesi** (`SennheiserAdapter.isAllowed`): yalnız yukarıdaki GET'ler (veri yok; `1002` için geçerli bant), `1A04`/`1008` `[0/1]`, `1001` `[bant, kazanç]` (bant ve kazanç cihazın bildirdiği aralıkta), `1A00` geçerli tam tablo. Liste dışı her çerçeve hem sıraya alınırken hem tele çıkmadan önce düşürülür ve günlüğe yazılır; `06xx` grubundan yalnız pil okuması `0603` gönderilir.
- Kazanç cihazın bildirdiği aralığa kırpılır; aralık gelmezse 5 bant, −60…+60 varsayılır.
- Zaman aşımı: yanıtsız istek 3 sn sonra atlanır, yarım kalan tampon temizlenir (geç gelen yarım çerçeve sonraki yanıtları kaydırmasın), sıradaki istek gönderilir. Süreyi bir zamanlayıcı tutar: bağlantı tamamen sessiz kalsa ve "Durumu yenile" çalışmasa da 3 sn dolunca tetiklenir; kanal kapanınca iptal edilir, kapanmadan önce kurulmuş bir zamanlayıcı sonradan hiçbir şey yapmaz.
- Geç yanıt: yanıtlarda istek kimliği yok, `1102` bant numarasını da taşımıyor (S yakalaması `FF 03 00 01 04 95 11 02 E2`). Bu yüzden zaman aşımına uğrayan komut **bir 3 sn daha** gönderilmez; sıranın başında bekler (yazma → geri okuma sırası bozulmasın diye arkasındakiler de bekler). Bu pencerede gelen o komutun yanıtı günlüğe "geç yanıtı yok sayıldı" diye yazılıp atılır; bant 0'ın geç yanıtı bant 1'e yazılmaz. Sınır: istekten 6 sn'den sonra gelen bir yanıt hâlâ yanlış eşleşebilir (kimliksiz protokolde ayırt edilemez).
- 255 bayttan uzun uzunluk alanı çerçeve başı sayılmaz, ayrıştırıcı bir sonraki `FF 03`'e atlar.

Durum: **Deneysel**, varsayılan kapalı, donanımda test edilmedi (yakalamalar kaynak yazarının cihazından). Test vektörleri: `Tests/SennheiserAdapterTests.swift`.
