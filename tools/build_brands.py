#!/usr/bin/env python3
"""Builds the brand/model catalog the app ships with.

Input:  docs/multibrand/brands-data/<brand>.json (one per brand, schema in brands-data/SCHEMA.md)
        docs/multibrand/brands-data/_overrides.json (own observations, e.g. the XM5 product ID)
Output: Sources/BrandData.generated.swift  (the catalog as a JSON string, decoded at run time)
        docs/multibrand/brand-sources.md   (the "Marka kataloğu" section between the markers)

Facts come only from official product pages, manuals, app store listings and the Bluetooth SIG
company list (see brand-sources.md). Run: python3 tools/build_brands.py
"""
import json, pathlib, re, sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
DATA = ROOT / "docs/multibrand/brands-data"
SWIFT = ROOT / "Sources/BrandData.generated.swift"
DOC = ROOT / "docs/multibrand/brand-sources.md"
BEGIN, END = "<!-- BEGIN brand-catalog (tools/build_brands.py) -->", "<!-- END brand-catalog -->"

# Order on the Settings > Brands screen (the rest follow alphabetically).
ORDER = ["sony", "apple", "beats", "bose", "samsung", "sennheiser", "jabra", "google", "soundcore",
         "jbl", "nothing", "marshall", "bang-olufsen", "beyerdynamic", "audio-technica", "akg", "shure",
         "skullcandy", "huawei", "technics", "xiaomi", "oneplus"]  # the rest follow by id
MODES = {"anc", "ambient", "adaptive", "off"}
FORMS = {"overEar", "onEar", "inEar", "openEar"}
# Single common words are not a brand signal on their own ("Galaxy Buds Live" is not JBL Live).
GENERIC = {"live", "tune", "free", "studio", "solo", "go", "flip", "charge", "ear", "buds", "pro",
           "sport", "max", "one", "air", "beam", "wave", "style", "dime", "rail", "push", "sense",
           "life", "motion", "space", "liberty", "dot", "open", "fit", "plus", "clip", "elite", "evo",
           "tour", "link", "major", "minor", "mode", "arc", "ultra", "studio buds"}


def norm(s):
    """Same as BrandCatalog.normalize in Swift: lowercase, letters/digits only, single spaces."""
    return " ".join(re.sub(r"[^0-9a-z]+", " ", s.lower()).split())


def hexid(s):
    try:
        v = int(str(s), 16)
    except ValueError:
        return None
    return f"0x{v:04X}" if 0 <= v <= 0xFFFF else None


def text(t):
    if not isinstance(t, dict) or not t.get("en"):
        return None
    out = {"en": t["en"].strip()}
    for k in ("tr", "trSource", "note", "source"):
        if t.get(k):
            out[k] = str(t[k]).strip()
    return out


def number(v):
    return v if isinstance(v, (int, float)) and not isinstance(v, bool) and v > 0 else None


def flag(v):
    return v if isinstance(v, bool) else None


def clean_model(m, brand_id, warn):
    pats = []
    for p in m.get("btNamePatterns") or []:
        n = norm(p)
        if len(n) >= 4 and n not in pats:
            pats.append(n)
        elif len(n) < 4:
            warn(f"{m['id']}: pattern '{p}' too short, dropped")
    form = m.get("form")
    if form not in FORMS:
        warn(f"{m['id']}: form '{form}' unknown, using overEar")
        form = "overEar"
    modes = []
    for k in m.get("modes") or []:
        if k in MODES or (isinstance(k, str) and k.startswith("extra:") and len(k) > 6):
            modes.append(k)
        else:
            warn(f"{m['id']}: mode '{k}' dropped")
    steps = {}
    for k in ("switchMode", "pairing", "multipoint"):
        t = text((m.get("buttonSteps") or {}).get(k))
        if t:
            steps[k] = t
    out = {
        "id": m["id"], "name": m["name"].strip(), "btNamePatterns": pats, "form": form,
        "year": m.get("year") if isinstance(m.get("year"), int) else None,
        "modes": modes, "multipoint": flag(m.get("multipoint")),
        "codecs": [c.strip() for c in m["codecs"]] if isinstance(m.get("codecs"), list) and m["codecs"] else None,
        "wearDetection": flag(m.get("wearDetection")),
        "batteryHours": number(m.get("batteryHours")), "caseHours": number(m.get("caseHours")),
        "googleFastPair": flag(m.get("googleFastPair")),
        "buttonSteps": steps, "sources": [s for s in m.get("sources") or [] if s],
    }
    for k in ("productIDs", "fastPairModelIDs"):
        if m.get(k):
            out[k] = [x for x in (hexid(v) if k == "productIDs" else str(v).upper() for v in m[k]) if x]
    if m.get("modesUnknown") is True and not modes:
        out["modesUnknown"] = True
    if m.get("verifiedOnHardware") is True:
        out["verifiedOnHardware"] = True
    return {k: v for k, v in out.items() if v is not None and v != {} and v != []} | \
        {"btNamePatterns": pats, "modes": modes, "sources": out["sources"]}


def clean_brand(b, warn):
    markers = []
    for mk in b.get("nameMarkers") or []:
        n = norm(mk)
        if len(n) < 3 or n in GENERIC:
            warn(f"{b['id']}: marker '{mk}' generic/too short, dropped")
        elif n not in markers:
            markers.append(n)
    terms = b.get("terms") or {}
    app = b.get("companionApp") or {}
    out = {
        "id": b["id"], "displayName": b["displayName"].strip(),
        "accentHex": b.get("accentHex") if re.fullmatch(r"#[0-9A-Fa-f]{6}", b.get("accentHex") or "") else "#6E6E73",
        "bluetoothCompanyIDs": [x for x in map(hexid, b.get("bluetoothCompanyIDs") or []) if x],
        "usbVendorIDs": [x for x in map(hexid, b.get("usbVendorIDs") or []) if x],
        "nameMarkers": markers,
        "companionApp": {k: app[k] for k in ("name", "ios", "android", "mac") if app.get(k)}
                        if app.get("name") and not app["name"].lower().startswith("none") else None,
        "terms": {k: v for k, v in {
            "anc": text(terms.get("anc")), "ambient": text(terms.get("ambient")),
            "adaptive": text(terms.get("adaptive")), "off": text(terms.get("off")),
            "extra": [t for t in map(text, terms.get("extra") or []) if t],
        }.items() if v},
        "openControlSpec": {k: v for k, v in (b.get("openControlSpec") or {"exists": False}).items() if v is not None},
        "pairingMode": text(b.get("pairingMode")), "multipointHowTo": text(b.get("multipointHowTo")),
        "models": [clean_model(m, b["id"], warn) for m in b.get("models") or []],
        "sources": [s for s in b.get("sources") or [] if s],
    }
    return {k: v for k, v in out.items() if v is not None}


def merge(base, extra):
    for k, v in extra.items():
        if isinstance(v, dict) and isinstance(base.get(k), dict):
            merge(base[k], v)
        else:
            base[k] = v


def main():
    warnings = []
    overrides = json.loads((DATA / "_overrides.json").read_text()) if (DATA / "_overrides.json").exists() else {}
    brands = []
    for f in sorted(DATA.glob("*.json")):
        if f.name.startswith("_"):
            continue
        raw = json.loads(f.read_text())
        ov = overrides.get(raw["id"], {})
        for mid, extra in (ov.pop("models", None) or {}).items():
            model = next((m for m in raw["models"] if m["id"] == mid), None)
            if model is None:
                warnings.append(f"override for unknown model {mid}")
                continue
            merge(model, extra)
        merge(raw, ov)
        brands.append(clean_brand(raw, lambda w, b=raw["id"]: warnings.append(w)))
    rank = {b: i for i, b in enumerate(ORDER)}
    brands.sort(key=lambda b: (rank.get(b["id"], 99), b["id"]))

    # A model pattern must point at one model only. A name several models share (AirPods 4 with and
    # without ANC) becomes a brand "family" pattern: the app then lists the candidates instead of
    # guessing one model's features.
    for b in brands:
        owners = {}
        for m in b["models"]:
            for p in m["btNamePatterns"]:
                owners.setdefault(p, []).append(m["id"])
        family = {p: ids for p, ids in owners.items() if len(ids) > 1}
        for m in b["models"]:
            m["btNamePatterns"] = [p for p in m["btNamePatterns"] if p not in family]
        if family:
            b["familyPatterns"] = family
            warnings.append(f"{b['id']}: shared patterns {sorted(family)} -> family")
    seen = {}
    for b in brands:
        for p in [p for m in b["models"] for p in m["btNamePatterns"]] + list(b.get("familyPatterns", {})):
            if p in seen and seen[p] != b["id"]:
                warnings.append(f"pattern '{p}' in brands {seen[p]} and {b['id']}")
            seen[p] = b["id"]

    blob = json.dumps(brands, ensure_ascii=False, separators=(",", ":"), sort_keys=True)
    assert '"""#' not in blob
    SWIFT.write_text(
        "// Generated by tools/build_brands.py from docs/multibrand/brands-data/*.json. Do not edit.\n"
        "// Sources for every fact: docs/multibrand/brand-sources.md.\n"
        f"let brandCatalogJSON = #\"\"\"\n{blob}\n\"\"\"#\n")

    lines = [BEGIN, "", "## Marka kataloğu — kaynaklar", "",
             "Üretici: `tools/build_brands.py` → `Sources/BrandData.generated.swift`. Ham araştırma: "
             "`docs/multibrand/brands-data/*.json`. Yalnız resmî ürün sayfası, kılavuz, uygulama mağazası "
             "ve Bluetooth SIG şirket listesi (sınıf A). Türkçe terim resmî Türkçe kaynakta yoksa "
             "\"çeviri\" olarak işaretli. Kendi gözlemimiz: `_overrides.json`.", ""]
    for b in brands:
        tr_off = sum(1 for t in [b["terms"].get(k) for k in ("anc", "ambient", "adaptive", "off")] if t and t.get("trSource") == "official")
        lines += [f"### {b['displayName']}", "",
                  f"Kimlik: BT şirket {', '.join(b['bluetoothCompanyIDs']) or '—'} · USB {', '.join(b['usbVendorIDs']) or '—'} · "
                  f"ad işaretleri `{'`, `'.join(b['nameMarkers']) or '—'}` · resmî TR terim: {tr_off} · "
                  f"açık kontrol spesifikasyonu: {'var' if b['openControlSpec'].get('exists') else 'yok'}", ""]
        lines += [f"- {s}" for s in b["sources"]]
        for m in b["models"]:
            lines.append(f"- **{m['name']}**: " + " · ".join(m["sources"]))
        lines.append("")
    lines.append(END)
    doc = DOC.read_text()
    section = "\n".join(lines)
    if BEGIN in doc:
        doc = doc[:doc.index(BEGIN)] + section + doc[doc.index(END) + len(END):]
    else:
        doc = doc.rstrip() + "\n\n" + section + "\n"
    DOC.write_text(doc)
    print(f"{len(brands)} brands, {sum(len(b['models']) for b in brands)} models")
    for w in warnings:
        print("warn:", w, file=sys.stderr)


if __name__ == "__main__":
    main()
