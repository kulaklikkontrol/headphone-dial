# REDMI Buds 8 Pro — uygulama notu

Kaynak **X** (okundu 23.12.2026): https://github.com/NeiDev-png/redmi_buds_control, `87300d90e58937f1de833592cb03bc336ea3fd41`, MIT. Köken: "El protocolo se obtuvo observando el tráfico de unos REDMI Buds 8 Pro". Tek cihaz; firmware belirtilmemiş. Bizde denenmedi.

| Konu | Değer | Kaynak |
|---|---|---|
| Taşıma | RFCOMM, Xiaomi servisi `0000FD2D-0000-1000-8000-00805F9B34FB` (kanal 28 görülmüş), Fast Pair `DF21FE2C-2515-4FDB-8886-F12C4D67927C` (17 görülmüş); kanal SDP'den okunur. FD2D tek istemci kabul eder | X |
| Çerçeve | `FE DC BA <bayrak> <komut> <len u16 BE> <yük> EF`. Sağlama toplamı yok | X |
| Gürültü yazma | `FE DC BA C0 F2 00 06 <seq> 04 00 0B <kip> <x> EF`: kapalı `00 13`, ANC `01 13`, şeffaf `02 01`. x'in anlamı bilinmiyor | X |
| Onay | `FE DC BA 00 F2 00 02 <durum> <seq> EF`, `00` kabul | X |
| Kip bildirimi | komut `F4` yük `<n> 04 00 0B <kip> <x>`; komut `0E` yük `<n> 02 04 <kip>` | X |
| Pil | Fast Pair kanalı açılınca `03 03 00 03 <sol> <sağ> <kutu>`; bit 7 şarj, `FF` bilinmiyor. Yeni değer yalnız kanal yeniden açılınca görülmüş | X |

Ayrı kipi okuma komutu, EQ, firmware: belirtilmemiş; ilk durum bağlantıdaki bildirimden gelir. Kaynak ham yakalama vektörü vermiyor. Tehlikeli komut listesi belirtilmemiş; yalnız `F2` ile bu üç değer gönderilmeli.

Durum: Deneysel. Not: muirbil/Komimi (Redmi Buds 6 Lite, MIT) daha geniş ama .gitignore'unda `decompiled/` ve metninde uygulama içi davranış var; köken belirsiz, bayt alınmadı.

Uygulama: `Sources/CapturedAdapters.swift` (`RedmiAdapter`). Yalnız gürültü modu; pil Fast Pair kanalında olduğu için macOS'tan gelir.
