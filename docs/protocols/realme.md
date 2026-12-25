> Sürücü: `Sources/RealmeAdapter.swift` (23.12.2026, 1.7 (21)). Yalnız Buds Air7 Pro; **Deneysel**, varsayılan kapalı, gerçek cihazda denenmedi. Alınan: pil, gürültü modu, uzamsal ses, oyun modu, çoklu bağlantı, kulak içi algılama. Bilerek alınmayan: LHDC (kulaklığı yeniden bağlatıyor). Kaynak ham yakalama satırı yayımlamıyor; testler çerçeve düzeninden elle üretildi.

# realme Buds Air7 Pro — uygulama notu

Kaynak **R** (okundu 23.12.2026): https://github.com/rahul19305/realme-buds-control, `4f67c98bcdc7eca7219534b1106c8969e91059f1`, MIT. Köken: "I captured the app's traffic with Android's Bluetooth HCI snoop log and decoded the protocol." Cihaz: Buds Air7 Pro; firmware belirtilmemiş. OnePlus/OPPO/diğer realme modellerinde denendiği yazmıyor. Bizde denenmedi.

| Konu | Değer | Kaynak |
|---|---|---|
| Taşıma | RFCOMM, servis `0000079a-d102-11e1-9b23-00025b00a5a5`; kanal belirtilmemiş, SDP'den okunur | R |
| Çerçeve | `AA <len> 00 00 <op> <tür> <seq> <yük uzunluğu u16 LE> <yük>`; len = 7 + yük. Sağlama toplamı yok. Kod gelen uzunlukta bit 7 varsa ikinci uzunluk baytı okur: `(b1&7F) \| (b2<<7)` | R |
| Türler | `01` oku, `04` yaz, `81`/`84` yanıt, `02`/`05` olay; yanıt aynı seq | R |
| Pil | op `06` tür `01`; yanıt yükü `00 <sayı> (<id> <yüzde>)*`; 1 sol, 2 sağ, 3 kutu. Şarj biti belirtilmemiş | R |
| Gürültü okuma | op `0C` tür `01` yük `01 01`; yanıt `00 01 01 <değer>` | R |
| Gürültü yazma | op `04` tür `04` yük `01 01 <değer>`: `01` kapalı, `02` şeffaf, `08` ANC en yüksek, `20` akıllı, `10` orta, `04` hafif | R |
| Özellik okuma | op `0D` tür `01` yük `<sayı> <id*>`; yanıt `00 <sayı> (<id> <değer>)*` | R |
| Özellik yazma | op `03` tür `04` yük `<id> <0/1>`: `1B` uzamsal ses, `06` oyun, `18` LHDC (yeniden bağlanır), `11` çift bağlantı, `04` kulak içi algılama | R |
| Olaylar | op `04` tür `02`: `03 01 01 <değer>` kip; `01 <sayı> (<id> <yüzde>)*` pil; `05 <0/1>` oyun | R |

Kaynak ham yakalama satırı yayımlamıyor; test vektörü yok. Çerçeve kuralından türetilen örnek (kaynakta aynen yok): seq 01 ile pil `AA 07 00 00 06 01 01 00 00`.
EQ, firmware, bulma: belirtilmemiş. Tehlikeli komut listesi: belirtilmemiş; tabloda olmayan hiçbir op gönderilmemeli. LHDC macOS sesini bozabileceği için ilk sürümde açılmamalı (bizim çıkarımımız).

Durum: Deneysel.
