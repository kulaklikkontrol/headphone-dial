#!/usr/bin/env python3
"""Writes docs/multibrand/support-list.md: every catalog model, what the headphone has, what the app
does with it, the source and whether it was tested on a real device.

Inputs: docs/multibrand/brands-data/*.json (catalog) and docs/multibrand/adapter-support.json (our code).
Fails when adapter-support.json names a model that is not in the catalog."""
import json
import pathlib
import sys

sys.path.insert(0, str(pathlib.Path(__file__).parent))
from build_brands import ORDER  # noqa: E402

ROOT = pathlib.Path(__file__).resolve().parent.parent
DOCS = ROOT / "docs" / "multibrand"
MODES = {"anc": "ANC", "ambient": "ortam sesi", "adaptive": "uyarlanır"}
EVIDENCE = {
    "own": "**Doğrulandı** (kendi cihazımız)",
    "source": "Deneysel (kaynağın sahibi veya kullanıcısı denemiş)",
    "listed": "Deneysel (kaynak listeliyor, ayrıntılı test yok)",
    "none": "Deneysel (model için kaynak yok)",
}
BASE = "bağlan/bırak, sesi Mac'e al, Mac ses düzeyi; macOS bildiriyorsa pil"


def cell(items):
    return ", ".join(items) if items else "—"


def device_features(m):
    out = [MODES[k] for k in m.get("modes") or [] if k in MODES]
    if m.get("multipoint") is True:
        out.append("çoklu bağlantı")
    if m.get("wearDetection") is True:
        out.append("takma algılama")
    if m.get("googleFastPair") is True:
        out.append("Fast Pair")
    if m.get("modesUnknown") is True:
        out.insert(0, "dinleme modu bilgisi yok")
    return cell(out)


def main():
    support = json.loads((DOCS / "adapter-support.json").read_text())
    brands = [json.loads(f.read_text()) for f in (DOCS / "brands-data").glob("*.json") if not f.name.startswith("_")]
    rank = {b: i for i, b in enumerate(ORDER)}
    brands.sort(key=lambda b: (rank.get(b["id"], 99), b["id"]))
    known = {m["id"] for b in brands for m in b["models"]}
    for brand_id, a in support["adapters"].items():
        missing = set(a.get("models", {})) - known
        if missing:
            sys.exit(f"adapter-support.json: {brand_id} models not in the catalog: {sorted(missing)}")

    total = sum(len(b["models"]) for b in brands)
    counts = {"own": 0, "write": 0, "read": 0, "log": 0, "base": 0}
    summary, detail = [], []
    for b in brands:
        a = support["adapters"].get(b["id"])
        rows, own = [], {"write": 0, "read": 0, "log": 0, "base": 0}
        for m in b["models"]:
            s = (a or {}).get("models", {}).get(m["id"]) or (a or {}).get("default")
            sources = " ".join(f"[{i}]({u})" for i, u in enumerate(m.get("sources") or [], 1)) or "—"
            if s:
                level = "write" if s.get("write") else "read" if s.get("read") else "log"
                read = cell(s.get("read")) if not s.get("log") else "yalnız günlüğe: " + cell(s["log"])
                test = EVIDENCE[s["evidence"]] + (f". {s['note']}" if s.get("note") else "")
                counts["own"] += s["evidence"] == "own"
                control = s.get("source") or a["source"]
                rows.append(f"| {m['name']} | {device_features(m)} | {cell(s.get('write'))} | {read} | {control} | {sources} | {test} |")
            else:
                level = "base"
                read = "Fast Pair açılırsa: " + cell(support["fastPair"]["read"]) if m.get("googleFastPair") is True else "—"
                rows.append(f"| {m['name']} | {device_features(m)} | — | {read} | — | {sources} | Deneysel (yalnız ortak katman) |")
            own[level] += 1
            counts[level] += 1
        driver = (a["driver"] + ("" if a.get("defaultOn") else " (varsayılan kapalı)")) if a else "yok"
        summary.append(f"| {b['displayName']} | {len(b['models'])} | {driver} | {own['write']} | {own['read']} | {own['log']} | {own['base']} |")
        detail += [f"## {b['displayName']}", "",
                   "| Model | Kulaklığın özellikleri | Uygulamadan ayarlanan | Uygulamada gösterilen | Kontrol kaynağı | Ürün bilgisi | Test |",
                   "|---|---|---|---|---|---|---|", *rows, ""]

    lines = ["# Kulaklık destek listesi", "",
             "`tools/build_support_list.py` üretir; elle düzenlemeyin. Kaynak veriler: `brands-data/*.json` ve `adapter-support.json`.", "",
             f"**{len(brands)} marka, {total} model.** Gerçek cihazda denenen: {counts['own']} model (Sony WH-1000XM5). "
             f"Ayar değiştirilebilen: {counts['write']}, yalnız bilgi gösterilen: {counts['read']}, yalnız günlüğe yazılan: {counts['log']}, "
             f"yalnız ortak katman: {counts['base']}.", "",
             f"- **Ortak katman** her Bluetooth kulaklıkta vardır: {BASE}. Kulaklığın kendi ayarlarını değiştirmez.",
             "- **Doğrulandı** yalnız kendi cihazımızda denenen modeldir. **Deneysel** satırlardaki işlevler o modelde bizim tarafımızdan denenmedi.",
             "- **Kontrol kaynağı** protokol bilgisinin geldiği yer, **Ürün bilgisi** üreticinin sayfasıdır.",
             "- \"—\" bilginin ya da işlevin olmadığını gösterir. Kulaklık özelliği sütununda eksik bir özellik, üretici kaynağında bulunamadığı anlamına da gelebilir.",
             "- Fast Pair ve Sony dışındaki marka sürücüleri Ayarlar → Deneysel marka adaptörleri altından açılır.",
             "- **DSEE** anahtarı yalnız TestFlight sürümünde gösterilir; App Store sürümünde gizlidir.", "",
             "## Özet", "",
             "| Marka | Model | Sürücü | Ayar değiştirilebilen | Yalnız bilgi | Yalnız günlük | Yalnız ortak katman |",
             "|---|---|---|---|---|---|---|", *summary, "", *detail]
    pending = json.loads((DOCS / "pending-models.json").read_text())
    if pending:
        lines += ["## Bekleyen modeller", "",
                  "Resmî ürün sayfası betikle açılamadığı ya da sayfada modelin adı bulunamadığı için kataloğa alınmadı.", ""]
        lines += [f"- {b}: {', '.join(ms)}" for b, ms in sorted(pending.items())]
    (DOCS / "support-list.md").write_text("\n".join(lines).rstrip() + "\n")
    print(f"{len(brands)} brands, {total} models, {counts}")


if __name__ == "__main__":
    main()
