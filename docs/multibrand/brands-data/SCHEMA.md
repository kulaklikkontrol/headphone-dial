# Brand research output schema (one JSON file per brand)

{
  "id": "bose",                       // lowercase ascii id
  "displayName": "Bose",
  "accentHex": "#1A1A1A",             // a brand-ish accent color for UI tint (just a color, not a logo); prefer the brand's web UI primary color
  "bluetoothCompanyIDs": ["0x009E"],  // Bluetooth SIG company identifier(s) (assigned numbers 'company_identifiers.yaml')
  "usbVendorIDs": ["0x05A7"],         // USB-IF vendor id(s) if known/used in Device ID (PnP) records; [] if unknown
  "nameMarkers": ["bose", "qc ", "quietcomfort"], // lowercase substrings that identify the brand in Bluetooth names (be careful about collisions)
  "companionApp": {"name": "Bose app", "ios": "https://apps.apple.com/...", "android": "https://play.google.com/...", "mac": null},
  "terms": {                          // the brand's OWN names for listening modes, as printed in official material
     "anc":       {"en": "Quiet", "tr": "Sessiz", "trSource": "official|translation"},
     "ambient":   {"en": "Aware", "tr": "Farkında", "trSource": "official|translation"},
     "adaptive":  {"en": "...", "tr": "...", "trSource": "..."}   // null if the brand has no adaptive/auto mode
     "extra":     [{"en": "Immersion", "tr": "...", "note": "Bose Immersive Audio mode on QC Ultra"}],
     "off":       {"en": "Off", "tr": "Kapalı"}  // or null if there is no off mode
  },
  "openControlSpec": {"exists": false, "url": null, "note": "Is there an OFFICIAL, PUBLIC, freely licensed spec of the brand's headphone control protocol? (A paywalled/NDA SDK = false.)"},
  "pairingMode": {"en": "Press and hold the Bluetooth button for 3 s until the light blinks blue", "tr": "...", "source": "url"},   // generic brand-level steps; models may override
  "multipointHowTo": {"en": "...", "tr": "...", "source": "url"}, // how to turn multipoint on (button or app), or null
  "models": [
    {
      "id": "bose-qc-ultra-headphones",
      "name": "QuietComfort Ultra Headphones",
      "btNamePatterns": ["bose qc ultra headphones", "qc ultra headphones"],   // lowercase; what the device advertises as its Bluetooth name (default name per manual if stated)
      "form": "overEar|onEar|inEar|openEar",
      "year": 2023,
      "modes": ["anc","ambient","adaptive","off"],   // listening modes this model actually has (use only these keys + "extra:<name>")
      "multipoint": true,                            // true / false / null if unknown
      "codecs": ["SBC","AAC","aptX Adaptive"],
      "wearDetection": true,                         // in-ear / on-head detection
      "batteryHours": 24,                            // with ANC on, per official spec (number)
      "caseHours": null,                             // TWS: total with case; null for over-ear
      "googleFastPair": true,                        // official page says Google Fast Pair supported? true/false/null
      "buttonSteps": {                               // from the official manual; omit keys you can't source
         "switchMode": {"en": "Press the Shortcut/Mode button to cycle Quiet → Aware → Immersion", "tr": "..."},
         "pairing":    {"en": "...", "tr": "..."},
         "multipoint": {"en": "...", "tr": "..."}
      },
      "sources": ["https://www.bose.com/...spec page", "https://assets.bose.com/...manual.pdf"]
    }
  ],
  "sources": ["every URL used for brand-level facts"],
  "notes": "anything uncertain"
}
