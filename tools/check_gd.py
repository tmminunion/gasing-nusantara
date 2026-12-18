#!/usr/bin/env python3
"""Cek sintaks GDScript (parse penuh) untuk semua skrip di proyek Gasing Nusantara."""
import glob
import sys

try:
    from gdtoolkit.parser import parser
except Exception as e:
    print("gdtoolkit belum terpasang:", e)
    sys.exit(2)


def main() -> int:
    files = sys.argv[1:] or sorted(glob.glob("scripts/**/*.gd", recursive=True))
    bad = 0
    for f in files:
        try:
            with open(f, encoding="utf-8") as fh:
                parser.parse(fh.read(), gather_metadata=False)
        except Exception as e:
            bad += 1
            msg = str(e).strip().splitlines()
            print("GAGAL", f, "|", " ".join(msg[:3])[:220])
    print(f"{len(files) - bad}/{len(files)} file lolos parse" + ("" if not bad else f", {bad} GAGAL"))
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
