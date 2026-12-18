# PLAN — Gasing Nusantara 3D

Panduan arsitektur, desain mekanik, aset 3D Sculta, dan roadmap pengembangan **Gasing Nusantara** (`id.nufat.gasingnusantara`) di **Godot 4.5 (`GL Compatibility`, 1280×720 Landscape 16:9)**.

---

## 1. Visi & Identitas Permainan
- **Genre:** Simulasi & Aksi Tradisional **Gasing Pangkah & Adu Uri 3D** khas Nusantara.
- **Orientasi & Kontrol:** **Landscape 16:9 (`1280×720`, `orientation=4`)** dengan kontrol 2 tangan yang lega:
  - **Kiri / Sentuh Langsung Gelanggang 3D:** Geser reticle bidikan langsung ke atas tanah liat (`screen_to_arena_xz`), atur **Kurva Lemparan (`↶ / ↷`)**, dan tombol bantu **Kunci Target**.
  - **Kanan:** Tombol tahan-lepas **Tarik Tali & Lecut** (atau tombol `Space` di PC) dengan **Tension Gauge + Zona Emas (*Sweet-Spot*)** untuk **Lecutan Sempurna (+8% RPM puncak & akurasi presisi)**.
- **Nuansa Visual:** Kayu jati, nangka, merbau, ulin, eboni, kuningan/perunggu, tanah liat bergaris kapur putih & kuning, tiang **Soko Guru Pendopo**, dan **Gapura Candi Bentar**.

---

## 2. Aset 3D Orisinal (Dipahat via Sculta MCP)
Seluruh 9 model `.glb` di `assets/models/` dipahat secara parametrik dengan **Sculta MCP** (watertight `WT=ok NM=0`, sumbu putar `+Y`, ujung paku persis di `y = 0.0`, PBR material bawaan, total keseluruhan < 860 KB):

| File `.glb` | Model & Asal Daerah | Peran Gameplay |
|---|---|---|
| `gasing_panggal.glb` | **Gasing Panggal** (Jawa & Sunda) | Seimbang (*All-Rounder*), kayu nangka + sabuk jati + 6 pin kuningan |
| `gasing_jantung.glb` | **Gasing Jantung** (Melayu Riau) | **Pemangkah Berat**, kayu merbau + simpai timah berpaku keling 12 |
| `gasing_piring.glb` | **Gasing Piring Leper** (Kepri & Natuna) | **Raja Adu Uri**, cakram lebar + cincin kuningan luar + paku krom runcing |
| `gasing_berembang.glb` | **Begasing Sasak** (Lombok NTB) | **Anti-Oleng / Defense**, kayu ulin gelap + cincin perunggu ganda + pita merah |
| `gasing_pusaka.glb` | **Pusaka Surya Majapahit** (Legendaris) | Kayu eboni + ring surya emas 16-gigi (`gear`) + mahkota emas bertingkat |
| `arena_gelanggang.glb` | **Gelanggang Tanah Liat Nusantara** | Lantai datar `y=0`, lingkaran Pasang (`r=2.05`), batas Ring-Out (`r=4.80`), bingkai kayu-rotan & 8 lentera batu |
| `prop_candi_gate.glb` | **Gapura Candi Bentar** | Landmark latar belakang gelanggang |
| `prop_pendopo_pillar.glb` | **Tiang Soko Guru Pendopo** | 4 pilar jati berumpak batu pengapit halaman |
| `prop_target_bambu.glb` | **Target Bambu Pangkah** | Target jatuh untuk mode Latihan Pangkah |

Preview 4-view hasil render studio Sculta disimpan di `assets/previews/*.png`.

---

## 3. Arsitektur & Peta File Utama
- `project.godot`: Konfigurasi Godot 4.5 (`GL Compatibility`, `1280×720`, `orientation=4`), 4 Autoload (`GasingCatalog`, `SaveData`, `SfxManager`, `BgmManager`).
- `scenes/Main.tscn` + `scripts/Main.gd`: Koordinator layar (Lobi 3D interaktif dengan showcase gasing berputar, pemilih 5 Gelanggang Turnamen Nusantara, Bengkel 3D, Pertandingan, & Modal Hasil).
- `scripts/GasingCatalog.gd` *(Autoload)*: Data 5 Gasing, 3 Paku/Paksi, 3 Tali Lilitan, 5 Gelanggang Daerah, kalkulator stat gabungan (`compute_stats`), dan loader `.glb` dual-mode (`ResourceLoader` + fallback `GLTFDocument`).
- `scripts/SaveData.gd` *(Autoload)*: Persistensi `user://gasing_nusantara_save.cfg` (koin, koleksi, loadout, progres turnamen, rekor Adu Uri, skor latihan, audio).
- `scripts/SfxManager.gd` & `scripts/BgmManager.gd` *(Autoload)*: Synthesizer WAV 16-bit prosedural (whip-snap tali, benturan pangkah kayu-besi, gesekan tanah, tumbukan bambu, & loop pentatonis Slendro Nusantara).
- `scripts/arena/GasingBody.gd`: Rig pivot giroskopik (`GasingBody -> TiltPivot -> SpinPivot -> ModelRoot` dengan ujung paku di `y=0`), simulasi RPM decay, stabilisasi *tidur lelap*, presesi oleng, gesekan bibir kayu ke tanah liat, deteksi *Ring-Out* (`r > 4.80`), *Airborne Pangkah Dive Strike*, & benturan antar-gasing.
- `scripts/arena/ArenaWorld.gd`: Lingkungan 3D gelanggang, tema langit/matahari/tanah per daerah, kamera dinamis (`LOBBY`, `BENGKEL`, `AIM`, `ACTION`, `URI_ORBIT`) + trauma shake + raycast `screen_to_arena_xz`.
- `scripts/arena/ArenaVfx.gd`: Partikel 3D ringan GL Compatibility (percikan api besi pangkah, debu tanah liat, gelombang kejut, tali lecut 3D, proyeksi parabola bidikan).
- `scripts/arena/TargetBambu.gd`: Fisika jatuh target bambu untuk mode **Latihan Pangkah**.
- `scripts/arena/MatchController.gd`: Controller 3 mode permainan (**Pangkah Tradisional Bo3**, **Adu Uri**, **Latihan Pangkah**), HUD RPM duel, kontrol 2 tangan Landscape, micro slow-mo `0.24x` saat **PANGKAH TELAK**, & tombol `⏩ 2×` saat Adu Uri tenang.
- `scripts/ui/UiTheme.gd` & `scripts/ui/BengkelOverlay.gd`: Tema kayu jati-kuningan & Bengkel Gasing 3D real-time.
- `export_presets.cfg`, `tools/check_gd.py`, & `.github/workflows/build-apk.yml`: Pipeline CI/CD otomatis di `https://github.com/tmminunion/gasing-nusantara` (cek `gdtoolkit`, export Android APK `arm64-v8a` dengan persistent keystore `~/.gasingnusantara-keys/debug.keystore`, publish GitHub Release, & kirim notifikasi Direct APK ke Telegram).

---

## 4. Kontrak Antar-Komponen
- **Koordinat Arena:** Permukaan tanah liat selalu di `Y = 0.0`. Lingkaran kuning *Pasang* `r = 2.05`, garis kapur putih *Ring-Out* `r = 4.80`, dinding bingkai kayu `r = 5.38`.
- **Koordinat Model Gasing:** Semua model `.glb` dari Sculta berporos putar `+Y` dengan ujung paku menyentuh tepat `(0, 0, 0)` agar `TiltPivot` oleng & rebah langsung berporos pada ujung paku.
- **Keamanan `Engine.time_scale`:** `MatchController` wajib mengembalikan `Engine.time_scale = 1.0` di `_exit_tree()`, saat ronde selesai, dan saat keluar ke Lobi.

---

## 5. Rencana Pengembangan Berikutnya
- **Fase 2 (Polish & Mekanik Lanjutan):**
  - Tambahkan visual **Tali Melilit 3D** animasi di leher gasing saat tombol *Tarik Tali* ditahan + suara dengung putaran (*spin hum*) dinamis mengikuti RPM.
  - Tambahkan 2 jenis gasing daerah lagi via Sculta (**Gasing Begasing Kalimantan** & **Gasing Borobudur/Bali**).
  - Tambahkan *Export Presets Android* + GitHub Actions CI/CD `.github/workflows/build-apk.yml` untuk build APK otomatis ke GitHub Releases.
- **Fase 3 (Mabar & Kompetitif):**
  - Mode *Pass & Play* 2 Pemain di 1 HP (giliran Pasang vs Pemangkah).
  - Papan Peringkat Rekor *Adu Uri* & Turnamen Harian.
