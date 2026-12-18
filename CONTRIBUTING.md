# Panduan Kerja Tim Modular — Gasing Nusantara 3D

Proyek **Gasing Nusantara 3D** dirancang dengan **Arsitektur Modular Berbasis Fitur (`data/` + `modules/`)** agar beberapa developer maupun AI agent dapat bekerja **bersamaan secara paralel** dengan risiko *merge conflict* minimal.

---

## 1. Peta Pembagian Modul & Kepemilikan

| Tim / Peran | Folder / File Utama | Tanggung Jawab | Boleh Edit Tanpa Konflik? |
|---|---|---|---|
| **Tim Data & Balancing** | `data/*.json` (`gasings.json`, `parts.json`, `stages.json`, `combat_balance.json`) | Tambah gasing/stage baru, atur damage Serang/Bertahan/Parry/Jurus, cooldown, & tema warna | **Ya (100% terpisah dari GDScript!)** |
| **Tim 3D Sculta** | `assets/models/*.glb`, `assets/previews/*.png`, `data/gasings.json` | Memahat model gasing, paku, & prop 3D baru via **Sculta MCP** (`WT=ok NM=0`, ujung paku di `z=0`) | **Ya** |
| **Tim Combat & AI** | `modules/combat/` (`CombatConfig.gd`, `SkillSystem.gd`, `ClashResolver.gd`, `AiBrain.gd`) | Mekanik **⚡ SERANG**, **🛡️ BERTAHAN / TANGKIS SEMPURNA**, **🔥 JURUS**, interaksi tumbukan, & pola AI | **Ya** |
| **Tim Physics** | `modules/physics/` (`ConeSurface.gd`, `GasingBody.gd`, `TargetBambu.gd`) | Rumus permukaan kerucut, giroskop, micro-hop 3D, pantulan dinding kayu, visual aura & perisai 3D | **Ya** |
| **Tim UI & Kontrol** | `modules/ui/` (`GasingHudControls.gd`, `MatchHudOverlay.gd`, `BengkelOverlay.gd`, `UiTheme.gd`) | Tombol Bulat Kaca 3D Transparan, Full-Height Bar Kanan, Joystick, HUD Atas, & Bengkel | **Ya** |
| **Tim Dunia & VFX** | `modules/world/` (`ArenaWorld.gd`, `ArenaVfx.gd`) | Pencahayaan, langit, kamera auto-zoom, partikel percikan api/parry/jurus/kayu | **Ya** |
| **Tim Audio** | `modules/audio/` (`SfxManager.gd`, `BgmManager.gd`) | Synthesizer WAV 16-bit prosedural (Spin Hum, Parry Clang, Jurus, BGM Slendro) | **Ya** |
| **Tim Integrasi** | `modules/match/MatchController.gd`, `scripts/Main.gd` | Menghubungkan sinyal antar-modul, Lobi 3D, & alur pertandingan | Koordinasi saat menambah sinyal baru |

---

## 2. Kontrak Penting Antar-Modul (Jangan Dilanggar!)
1. **Permukaan Kerucut (`ConeSurface.gd` ↔ `arena_gelanggang.glb`):**
   - Semua perhitungan tinggi lantai `y(r)` wajib memanggil `ConeSurface.bowl_y(r)` (`0.085*r + 0.025*r^2`).
2. **Aset Sculta 3D (`assets/models/*.glb` ↔ `data/gasings.json`):**
   - Ujung paku gasing wajib di `z = 0.0` (Sculta Z-up → otomatis Y-up saat ekspor `.glb`).
   - Daftarkan gasing baru cukup dengan menambah objek di `data/gasings.json` (tidak perlu ubah GDScript!).
3. **Parameter Combat (`data/combat_balance.json` ↔ `CombatConfig.gd`):**
   - Jangan hardcode angka cooldown, jendela parry, atau multiplier damage di `MatchController.gd` — selalu baca melalui `CombatConfig.get_f(...)`.
4. **Kompatibilitas Godot 4.5:**
   - Hindari `const X: Array[Dictionary] = [...]` (gunakan `const X: Array = [...]` atau data JSON).
   - Pastikan `Engine.time_scale = 1.0` dan `SfxManager.stop_spin_hum()` dipanggil saat keluar pertandingan.

---

## 3. Alur Kerja Paralel (Git Workflow)
1. Buat branch per modul agar kerja tim tidak saling timpa:
   - `feat/combat-parry-combo` (hanya menyentuh `modules/combat/` & `data/combat_balance.json`)
   - `feat/ui-hud-polish` (hanya menyentuh `modules/ui/`)
   - `feat/sculta-gasing-dayak` (hanya menyentuh `assets/models/`, `assets/previews/`, & `data/gasings.json`)
2. Sebelum commit/push, jalankan validator otomatis:
   ```bash
   python3 tools/check_gd.py
   ```
   Validator akan mengecek **seluruh skrip GDScript (`scripts/` + `modules/`)** sekaligus **semua `data/*.json` dan keberadaan file `.glb`**.
3. **Aturan Versi Patch (`project.godot`):** Gunakan penomoran patch **`1`–`99`** (pola `1.0.1`–`1.0.99` / `X.Y.1`–`X.Y.99`) untuk setiap update patch tanpa melompatkan angka minor secara sembarangan (`versionCode` otomatis naik `100 + github.run_number`).
4. Merge ke `main` → `.github/workflows/build-apk.yml` otomatis membangun APK Android `arm64-v8a`, menerbitkan GitHub Release, dan mengirim link APK ke Telegram!
5. Commit khusus dokumentasi (`.md`) wajib menambahkan `[skip ci]` di pesan commit.
