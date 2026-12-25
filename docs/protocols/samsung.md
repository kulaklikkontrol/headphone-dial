# Samsung Galaxy Buds — protokol notu

Durum: **Test bekliyor** (yalnız eski kuşak için bağımsız MIT kaynak var).
**Kaynak [GBB]**: GalaxyBuds-BatteryLevel, rev `e01596e`, `buds_battery.py`, **MIT**, okundu 25.11.2026 (yalnız pil + takma durumu, Buds/Buds+/Live/Pro).
**Kaynak [MIR]**: Mirinae, rev `7780428`, `docs/protocol.md` (CC-BY-4.0) ve kod **Apache-2.0** — fakat belge "GalaxyBudsClient (GPL-3.0) bulguları üzerine kuruludur" diyor → **dolaylı GPL zinciri**; Buds2+ UUID/çerçeve bilgisi spec'e alınmaz, yalnız yönlendirici ("dil var, ayrı doğrulama gerekir"). Belgenin kendi lisansı izin verdiği için okundu; ancak kaynak zincirinde GPL olduğundan içeriği hiçbir satıra girmez.

| Konu | Değer | Kaynak |
|---|---|---|
| Taşıma | RFCOMM; Buds (2019): UUID `00001102-0000-1000-8000-00805F9B34FD`, Buds+/Live/Pro: SPP `00001101-…` | [GBB] satır 115 |
| Çerçeve (eski/yeni) | başlangıç baytı Buds (2019) `0xFE`, diğerleri `0xFD`; mesaj kodu `data[3]`: `96`/`97` pil-durum; pil baytları `data[5..6]` (Buds, Buds+ `[6..7]` + kutu `[10/11]`), takma durumu baytı (üst/alt nibble = sol/sağ) | [GBB] `parse_message*` |
| Pil | Sol/sağ/kutu yüzde olarak doğrudan bayt | [GBB] |
| ANC, EQ, kaynak değiştirme | kaynak yok (yalnız dolaylı GPL zincirli [MIR]) | — |
| Kimlik doğrulama | okuma için gerekmedi (script yalnız dinliyor) | [GBB] |
| Buds2/Pro 2+ | kaynak: [MIR] yalnız bilgi; bağımsız A kaynak yok | — |
