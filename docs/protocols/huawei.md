# Huawei FreeBuds / FreeClip — protokol notu

Durum: **Deneysel**.
**Kaynak [FBC]**: freebuds-client, rev `c687739`, `docs/PROTOCOL.md`, lisans **MIT**, okundu 25.11.2026. Donanım doğrulaması: FreeBuds Pro 5 (`BTFT0023`), 21–23.10.2026. **Zincir uyarısı:** belge kanal listesi ve 0x0107 istek kalıbını OpenFreebuds'tan (GPL, açılmadı) aldığını söylüyor → **kanal listesi (1 / 16) ve 0x0107 TLV isteği spec'e alınmaz**; yalnız kendi Pro 5 gözlemi ve çerçeve/CRC bilgisi kaynak sayılır.

| Konu | Değer | Kaynak |
|---|---|---|
| Taşıma | Klasik BT SPP/RFCOMM, UUID `00001101-0000-1000-8000-00805F9B34FB`; kanal SDP'den çözülmeli (Pro 5'te gözlenen kanal 1, genelleme yok) | [FBC] §1 |
| Çerçeve | `0x5A` · uzunluk(2, BE) · `0x00` · komut(2, BE) · TLV (tip(1) len(1) değer) · CRC16/XMODEM (poly 0x1021, init 0, BE) | [FBC] §2–3 |
| Komutlar (Pro 5 gözlemi) | `0x0107` kimlik, `0x0108` pil, `0x2B2A` ANC oku/bildirim, `0x2B04` ANC ayarla (doğrulandı), `0x0127` pil bildirimi (tanımsız), 3 ANC modu | [FBC] §4 |
| Kimlik doğrulama | Pro 5'te ek doğrulama gerekmedi; uygulama aynı anda yalnız tek SPP oturumu (telefon + PC aynı anda olmaz) | [FBC] §1 |
| Diğer markalar | FreeBuds 4i/5i/Pro 2/3/6i: kaynak yok (kanal bilgisi GPL zincirinden) | — |
