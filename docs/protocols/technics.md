# Technics (EAH-AZ100) — protokol notu

Durum: **Deneysel** (yazarın cihazında AZ100E fw JNZ1ZE 1.040).
**Kaynak [TAZ]**: technics-az100-windows-app, rev `fe4ce85`, `docs/PROTOCOL.md`, **MIT**, okundu 25.11.2026. Belge, üretici uygulamasının JADX analizine (birlikte çalışabilirlik) dayanır; kod depoda yok. Önceki turda `xiaomi-jbl-jabra-technics.md` içindeydi.

| Konu | Değer | Kaynak |
|---|---|---|
| Taşıma | Airoha RACE, klasik RFCOMM SPP UUID `00000000-0000-0000-0099-AABBCCDDEEFF`; kanal SDP'den (gözlenen 21); LE Audio için ayrı GATT hizmeti | [TAZ] |
| Çerçeve | `05` · tip(`0x5A` istek / `0x5B` yanıt / `0x5D` bildirim) · len(2, LE) · id(2, LE) · veri | [TAZ] |
| ANC / ambient | GET id 10, SET id 11, veri `[mod (1 ANC, 2 ambient), ncSeviye, ambSeviye]`, seviye 1..100 | [TAZ] |
| Multipoint | id 50 (get) / 51 (set) | [TAZ] |
| Pil | kulaklık id 3286 `[rol]`; kutu id 64 | [TAZ] |
| Model kapısı | GetModelId (id 0), bayt 0..1 LE `0xA0..0xA3` | [TAZ] |
| **Yasak id'ler** | id 65 = fabrika ayarı; id 90 = LE Audio, tüm eşleşmeleri siler → asla gönderilmez | [TAZ] |
| Kimlik doğrulama | yok | [TAZ] |
| Diğer Technics | aynı Airoha id'leri çakışabilir; yalnız model kapısından geçen cihaza yaz; kaynak yok | [TAZ] |
