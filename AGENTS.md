# AGENTS.md — Panduan Kontributor AI (Gasing Nusantara)

- **Engine:** Godot 4.5 (`GL Compatibility`), resolusi desain `1280×720` (Landscape 16:9, `orientation=4`).
- **Aset 3D:** Seluruh model `.glb` di `assets/models/` dibuat menggunakan **Sculta MCP** (Z-up pada skrip Sculta otomatis diekspor ke glTF Y-up). Pastikan ujung paku gasing baru selalu berada di `z = 0.0` (menjadi `y = 0.0` di Godot) dan lantai arena di `z = 0.0`.
- **Aturan GDScript Godot 4.5:**
  - Gunakan `const NAMA: Array = [...]` (jangan `const NAMA: Array[Dictionary] = [...]`).
  - Selalu reset `Engine.time_scale = 1.0` saat keluar dari `MatchController`.
  - Validasi semua file `.gd` dengan `gdtoolkit.parser` setelah perubahan.
- **Dokumentasi:** Perbarui `PLAN.md` dan `TODO.md` setiap kali menambah fitur, model Sculta baru, atau mengubah arsitektur.
