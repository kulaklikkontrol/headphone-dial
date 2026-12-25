# Bose (BMAP) — protokol notu

Durum etiketi: **Deneysel** (kaynak sahibinin donanım testi var, bizim donanımda yok).
**Kaynak [BOSECTL]**: bosectl, rev `d712d95`, `NOTES.md` + `README.md`, lisans **MIT**, okundu 25.11.2026. Bose'un resmî/halka açık protokol belgesi yok; tersine mühendislik sonucu (güvenilirlik: orta-yüksek, "physical device verified" notları var).

| Konu | Değer | Kaynak |
|---|---|---|
| Taşıma | Bluetooth Classic SPP, RFCOMM; kanal modele göre 2 (QC Ultra Earbuds 2) veya 8 (700 serisi, SPP kaydındaki kanal); kanal SDP'den okunmalı; ek init paketi yok | [BOSECTL] NOTES.md "Transport" |
| Paket | blok · fonksiyon · operatör · uzunluk · veri (BMAP); operatör START=5; cevap RESULT/STATUS/ERROR | [BOSECTL] NOTES.md |
| Model kimliği | Product ID: QC Ultra Headphones 2 `0x4082`, QC Ultra Earbuds 2 `0x4062`, QC 45 `0x4039`, QC Headphones `0x4075`, QC Ultra Headphones `0x4066`, QC Ultra Earbuds `0x4072` | [BOSECTL] README tablo |
| Pil | `[2.2]` GET kimlik doğrulamasız (EDITH'te çoklu 4 baytlık kayıt: bileşen başına) | [BOSECTL] NOTES.md |
| ANC / mod | Mod değiştirme: blok 31 (AudioModes) fonksiyon 3 (CurrentMode) **START doğrulamasız çalışır** (`[31,3,0x05,2,MODE_INDEX,VOICE_PROMPT]`); mod yapılandırması `[31.6]` SETGET doğrulamasız; CNC `[1.5]` 700'de SETGET doğrulamasız, bazı modellerde SET kimlik doğrulama ister | [BOSECTL] NOTES.md |
| EQ | `[1.7]` 3 bant, değer -10…+10, SETGET doğrulamasız | [BOSECTL] NOTES.md |
| Kaynak değiştirme | `[4.12]` DevMgmt.Routing START doğrulamasız (aktif multipoint cihazını değiştirir); `[5.1]` AudioMgmt.Source GET (aktif kaynak); `[4.8]` PairingMode | [BOSECTL] NOTES.md |
| Multipoint | `[1.10]` GET serbest; SET doğrulama ister | [BOSECTL] NOTES.md |
| Kimlik doğrulama | Blok 18: bulut destekli ECDH P-384 challenge-response; SET/START operatörlerinin çoğu için gerekli, SETGET çoğunlukla değil | [BOSECTL] NOTES.md "Authentication System" |

Sonuç: okuma (pil, mod, EQ, kaynak) kimlik doğrulamasız mümkün görünüyor; yazmaların bir kısmı doğrulamasız (31.3 START, 31.6/1.7 SETGET), diğerleri bulut doğrulaması istiyor → ürün için "Deneysel, yalnız doğrulamasız yollar"; hiçbir yazma Mac donanımında test edilmedi. Beklenen risk: Bose, doğrulamasız yolları firmware ile kapatabilir.
