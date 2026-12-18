# AGENTS.md — Panduan Kontributor AI (Gasing Nusantara)

- **Engine:** Godot 4.5 (`GL Compatibility`), resolusi desain `1280×720` (Landscape 16:9, `orientation=4`).
- **Wajib Pemodelan 3D dengan Sculta MCP (`sculta` server):**
  - Semua model `.glb` di `assets/models/` dibuat secara parametrik memakai **Sculta MCP** (`tx`, `eval`, `inspect`, `export`). Jangan membuat mesh prosedural rumit di GDScript atau memakai aset pihak ketiga jika bisa dipahat bersih di Sculta.
  - **Alur Standar Membuat Aset 3D Baru dengan Sculta:**
    1. Panggil `tx(action="reset")` agar scene bersih sebelum memahat model baru.
    2. Tulis skrip `Sculta-Pipe` dengan koordinat **Z-up** (Sculta otomatis mengekspor `.glb` ke standar glTF **Y-up** untuk Godot):
       - **Gasing:** ujung bawah `paku` wajib di `z = 0.0`, pusat rotasi `(0, 0)`, tinggi `0.85m – 1.28m`, radius `0.45m – 0.64m`, wajib punya **ornamen radial** (pin/rusuk/jari/gigi `gear`) agar putaran RPM terlihat jelas.
       - **Arena / Prop:** permukaan alas datar tepat di `z = 0.0`.
    3. Jalankan `eval` dengan `strict: true` (`WT=ok NM=0`), `scene: true`, dan `out: [".../assets/models/<nama>.glb", ".../assets/previews/<nama>.png"]` (`view: "quad"`, `size: 768`).
    4. Inspeksi hasil preview `.png` sebelum mendaftarkan aset ke `scripts/GasingCatalog.gd`.
  - **Template Dasar Gasing di Sculta:**
    ```sculta
    paku = revolve([(0.016, 0.0), (0.04, 0.05), (0.07, 0.18)], segs=32) | smooth(angle=45) | mat("baja", color=(0.55, 0.58, 0.64), metallic=0.92, roughness=0.22)
    badan = revolve([(0.065, 0.14), (0.45, 0.60), (0.12, 0.86), (0.06, 1.06)], segs=40) | smooth(angle=40) | mat("kayu", color=(0.68, 0.42, 0.18), roughness=0.42)
    aksen = [sphere(0.025, segs=12, rings=8, at=(0.30 * cos(2*pi*i/6), 0.30 * sin(2*pi*i/6), 0.78)) for i in range(6)] | mat("kuningan", color=(0.90, 0.72, 0.26), metallic=0.9, roughness=0.22)
    ```
- **Aturan GDScript Godot 4.5:**
  - Gunakan `const NAMA: Array = [...]` (jangan `const NAMA: Array[Dictionary] = [...]`).
  - Selalu reset `Engine.time_scale = 1.0` saat keluar dari `MatchController`.
  - Validasi semua file `.gd` dengan `python3 tools/check_gd.py` sebelum commit/push.
- **CI/CD & Build:**
  - Push ke branch `main` di `tmminunion/gasing-nusantara` otomatis memicu `.github/workflows/build-apk.yml` (export APK + GitHub Release + kirim Telegram).
  - Untuk commit khusus dokumentasi (`.md`), sertakan `[skip ci]` pada pesan commit.
- **Dokumentasi:** Perbarui `PLAN.md` dan `TODO.md` setiap kali menambah fitur, model Sculta baru, atau mengubah arsitektur.
