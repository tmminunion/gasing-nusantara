#!/usr/bin/env python3
"""Validator Arsitektur Modular Gasing Nusantara:
1. Cek sintaks penuh seluruh skrip GDScript di `scripts/` dan `modules/`.
2. Deteksi duplikasi `class_name` lintas seluruh modul.
3. Audit ukuran modul (anggaran <= 450 baris per modul agar tetap bersih & mudah dikerjakan tim).
4. Validasi seluruh file `data/*.json` serta keberadaan file `.glb` yang direferensikan.
"""
import glob
import json
import os
import re
import sys

try:
    from gdtoolkit.parser import parser
except Exception as e:
    print("gdtoolkit belum terpasang:", e)
    sys.exit(2)

MAX_MODULE_LINES = 450


def validate_json_data() -> int:
    errors = 0
    json_files = sorted(glob.glob("data/*.json"))
    for jf in json_files:
        try:
            with open(jf, encoding="utf-8") as fh:
                parsed = json.load(fh)
        except Exception as e:
            print("GAGAL JSON", jf, "|", e)
            errors += 1
            continue

        if jf == "data/gasings.json" and isinstance(parsed, list):
            for item in parsed:
                glb = str(item.get("glb", ""))
                rel = glb.replace("res://", "")
                if not rel or not os.path.exists(rel):
                    print("GAGAL ASET GLB", jf, "| tidak ditemukan:", glb)
                    errors += 1
    print(f"{len(json_files) - errors}/{len(json_files)} file data JSON lolos validasi")
    return errors


def main() -> int:
    if len(sys.argv) > 1:
        files = sys.argv[1:]
    else:
        files = sorted(
            glob.glob("scripts/**/*.gd", recursive=True)
            + glob.glob("modules/**/*.gd", recursive=True)
        )

    bad = 0
    class_map = {}
    oversized = []

    for f in files:
        with open(f, encoding="utf-8") as fh:
            src = fh.read()
        line_count = src.count("\n") + (0 if src.endswith("\n") or not src else 1)
        if line_count > MAX_MODULE_LINES:
            oversized.append((f, line_count))

        m = re.search(r"(?m)^class_name\s+([A-Za-z_][A-Za-z0-9_]*)", src)
        if m:
            cname = m.group(1)
            if cname in class_map:
                print(f"GAGAL DUPLIKAT class_name {cname}: {class_map[cname]} & {f}")
                bad += 1
            else:
                class_map[cname] = f

        try:
            parser.parse(src, gather_metadata=False)
        except Exception as e:
            bad += 1
            msg = str(e).strip().splitlines()
            print("GAGAL", f, "|", " ".join(msg[:3])[:220])

    print(
        f"{len(files) - bad}/{len(files)} file GDScript lolos parse"
        + f" ({len(class_map)} class_name unik)"
        + ("" if not bad else f", {bad} GAGAL")
    )
    if oversized:
        for path, cnt in oversized:
            print(f"PERINGATAN MODUL BESAR (> {MAX_MODULE_LINES} baris): {path} ({cnt} baris)")
    else:
        print(f"Semua modul ringkas (<= {MAX_MODULE_LINES} baris per file) ✓")

    json_bad = 0 if len(sys.argv) > 1 else validate_json_data()
    return 1 if (bad or json_bad) else 0


if __name__ == "__main__":
    sys.exit(main())
