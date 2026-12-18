#!/usr/bin/env python3
"""Validator proyek modular Gasing Nusantara:
1. Cek sintaks penuh seluruh skrip GDScript di `scripts/` dan `modules/`.
2. Cek validitas JSON di `data/*.json` serta keberadaan file `.glb` yang direferensikan.
"""
import glob
import json
import os
import sys

try:
    from gdtoolkit.parser import parser
except Exception as e:
    print("gdtoolkit belum terpasang:", e)
    sys.exit(2)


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
    for f in files:
        try:
            with open(f, encoding="utf-8") as fh:
                parser.parse(fh.read(), gather_metadata=False)
        except Exception as e:
            bad += 1
            msg = str(e).strip().splitlines()
            print("GAGAL", f, "|", " ".join(msg[:3])[:220])
    print(f"{len(files) - bad}/{len(files)} file GDScript lolos parse" + ("" if not bad else f", {bad} GAGAL"))

    json_bad = 0 if len(sys.argv) > 1 else validate_json_data()
    return 1 if (bad or json_bad) else 0


if __name__ == "__main__":
    sys.exit(main())
