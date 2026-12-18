# Panduan Kerja Tim Modular — Gasing Nusantara 3D

Proyek **Gasing Nusantara 3D (`v1.3.2`)** dirancang dengan **Arsitektur Modular Penuh Berbasis Fitur (`data/` + `modules/` + `GameEvents` Event Bus)** — **setiap skrip dijaga ringkas ≤ 450 baris** agar banyak developer maupun AI agent dapat bekerja **paralel tanpa *merge conflict***!

---

## 1. Peta Pembagian Modul & Kepemilikan

| Tim / Peran | Folder / File Utama | Tanggung Jawab | Boleh Edit Tanpa Konflik? |
|---|---|---|---|
| **Tim Data & Balancing** | `data/*.json` (`gasings.json`, `parts.json`, `stages.json`, `combat_balance.json`, `physics_config.json`) | Tambah gasing/stage baru, tuning fisika mangkok, damage Serang/Bertahan/Parry/Jurus, & cooldown | **Ya (100% terpisah dari GDScript!)** |
| **Tim 3D Sculta** | `assets/models/*.glb`, `assets/previews/*.png`, `data/gasings.json`, `modules/physics/GasingVisuals.gd` | Memahat model `.glb` via **Sculta MCP** (`WT=ok NM=0`, ujung paku `z=0`) & visual aura/perisai 3D | **Ya** |
| **Tim Physics** | `modules/physics/` (`ConeSurface.gd`, `PhysicsConfig.gd`, `GasingBody.gd`, `TargetBambu.gd`) | Rumus kerucut, giroskop, micro-hop, pantulan dinding kayu, & fase oleng | **Ya** |
| **Tim Combat & AI** | `modules/combat/` (`CombatConfig.gd`, `SkillSystem.gd`, `ClashResolver.gd`, `AiBrain.gd`) | **⚡ SERANG**, **🛡️ BERTAHAN / TANGKIS SEMPURNA**, **6 Gaya 🔥 JURUS**, resolusi benturan, & pola AI | **Ya** |
| **Tim UI Layar** | `modules/ui/` (`LobbyOverlay.gd`, `BengkelOverlay.gd`, `ResultModal.gd`, `MatchHudOverlay.gd`, `UiTheme.gd`) | Lobi Carousel 3D, Bengkel, Modal Hasil, & HUD Pertandingan | **Ya** |
| **Tim Kontrol Sentuh** | `modules/ui/GasingHudControls.gd` *(Input)* & `modules/ui/GlassHudRenderer.gd` *(Renderer 2D)* | Multi-touch hit-test terpisah dari renderer vektor kubah kaca 3D & bar kanan | **Ya** |
| **Tim Mode & Fase** | `modules/match/` (`LaunchPhaseHandler.gd`, `DuelPhaseHandler.gd`, `PracticeModeHandler.gd`, `MatchHudSync.gd`, `MatchSummaryBuilder.gd`, `MatchController.gd`) | Lempar Bareng, Duel Multi-Clash, Mode Latihan Bambu, skor akhir, & ekstensi mode baru | **Ya** |
| **Tim Dunia & VFX** | `modules/world/` (`ArenaWorld.gd`, `ArenaVfx.gd`) | Pencahayaan daerah, kamera auto-zoom, partikel percikan/parry/jurus/serpihan kayu | **Ya** |
| **Tim Audio** | `modules/audio/` (`SfxManager.gd`, `BgmManager.gd`) | Synthesizer WAV 16-bit prosedural (Spin Hum, Parry Clang, Jurus, BGM Slendro) | **Ya** |
| **Tim Plugin / Ekstensi** | `modules/core/GameEvents.gd` *(Autoload Event Bus)* | Langganan sinyal global (`clash_occurred`, `skill_activated`, `match_finished`, dll.) untuk Achievement/Tutorial/Mabar | **Ya (nol ubahan di MatchController!)** |

---

## 2. Kontrak Penting Antar-Modul (Jangan Dilanggar!)
1. **Permukaan Kerucut (`ConeSurface.gd` ↔ `arena_gelanggang.glb`):**
   - Semua perhitungan tinggi lantai `y(r)` wajib memanggil `ConeSurface.bowl_y(r)` (`0.085*r + 0.025*r^2`).
2. **Aset Sculta 3D (`assets/models/*.glb` ↔ `data/gasings.json`):**
   - Ujung paku gasing wajib di `z = 0.0` (Sculta Z-up → otomatis Y-up saat ekspor `.glb`).
   - Daftarkan gasing baru cukup dengan menambah objek di `data/gasings.json` (tidak perlu ubah GDScript!).
3. **Parameter Fisika & Combat (`data/physics_config.json`, `data/combat_balance.json`):**
   - Jangan hardcode angka fisika/cooldown di handler — selalu baca lewat `PhysicsConfig.get_f(...)` dan `CombatConfig.get_f(...)`.
4. **Komunikasi Longgar via Event Bus (`GameEvents`):**
   - Modul baru (mis. papan peringkat, tutorial dinamis, *achievement*) cukup `GameEvents.<signal>.connect(...)`.
5. **Batas Ukuran Modul (`<= 450 baris`):**
   - Jika satu modul melebihi 450 baris, pecah berdasarkan tanggung jawab sebelum merge.

---

## 3. Alur Kerja Paralel (Git Workflow)
1. Buat branch per modul agar kerja tim tidak saling timpa:
   - `feat/combat-jurus-vfx` (hanya menyentuh `modules/combat/` & `modules/world/ArenaVfx.gd`)
   - `feat/ui-lobby-polish` (hanya menyentuh `modules/ui/LobbyOverlay.gd`)
   - `feat/mode-survival` (tambah `modules/match/SurvivalModeHandler.gd` tanpa menyentuh `DuelPhaseHandler.gd`)
   - `feat/sculta-gasing-dayak` (hanya menyentuh `assets/models/`, `assets/previews/`, & `data/gasings.json`)
2. Sebelum commit/push, jalankan validator otomatis:
   ```bash
   python3 tools/check_gd.py
   ```
   Validator mengecek **sintaks seluruh GDScript**, **duplikasi `class_name`**, **anggaran ukuran ≤ 450 baris/modul**, sekaligus **semua `data/*.json` dan keberadaan file `.glb`**.
3. **Aturan Versi Patch (`project.godot`):** Gunakan penomoran patch **`1`–`99`** (`1.3.1`–`1.3.99` / pola `X.Y.1`–`X.Y.99`) untuk setiap update patch tanpa melompatkan angka minor (`versionCode` otomatis naik `100 + github.run_number`).
4. Merge ke `main` → `.github/workflows/build-apk.yml` otomatis membangun APK Android `arm64-v8a`, menerbitkan GitHub Release, dan mengirim link APK ke Telegram!
5. Commit khusus dokumentasi (`.md`) wajib menambahkan `[skip ci]` di pesan commit.
