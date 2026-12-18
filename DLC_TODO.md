# DLC_TODO — Sistem Hybrid DLC Gasing Nusantara 3D

Dokumen roadmap, arsitektur teknis, kontrak data, dan checklist implementasi **Sistem Hybrid DLC** untuk **Gasing Nusantara 3D** (`id.nufat.gasingnusantara`, Godot 4.5 Android) — sehingga tim bisa merilis **Gasing 3D baru (Sculta `.glb`), Gelanggang/Map Nusantara, Paku/Tali, BGM Daerah, Live Balance Tuning, maupun Paket Ekspansi `.pck`** secara *Over-The-Air (OTA)* **tanpa perlu rebuild APK atau update Play Store!**

> **Status:** `v1.3.3` (Fondasi Katalog & Loader GLB Runtime sudah siap → Siap masuk implementasi Fase DLC-1 di `v1.3.4+`).
> **Ekosistem Terpadu:** Kompatibel dengan server manifest multi-game **`https://thecuptip.nufat.id/api/dlc`** (`target_games="gasing"`), CDN Google Drive publik **`https://dev.bungtemin.net/api/drive/<FILE_ID>`**, & otomasi **`mcp-termux`** (`gdrive_upload` + `adminpanel_*_dlc`).

---

## 1. Keunggulan Fondasi `v1.3.3` yang Sudah Siap DLC

Sebelum menulis satu baris kode DLC pun, arsitektur modular `gasing-nusantara` sudah memiliki 4 pilar penting:
1. **Data Konten 100% Eksternal (`data/*.json`):** Gasing, Paku, Tali, Stage, Combat Balance, & Physics Config tidak lagi hard-coded.
2. **Runtime `.glb` Loader Sudah Tersedia:** `GasingCatalog.load_glb_scene()` sudah punya jalur `GLTFDocument.append_from_buffer()` untuk memuat file `.glb` dari `user://dlc/...` (bukan hanya `res://`) lengkap dengan cache `PackedScene`!
3. **Global Event Bus (`GameEvents.gd`):** UI Lobi, Bengkel, Carousel Map, dan Audio bisa auto-refresh saat DLC baru terpasang tanpa saling mengikat (*decoupled*).
4. **Guardrail Modular Ketat (`tools/check_gd.py`):** Semua file GDScript wajib **`<= 450 baris`** — maka sistem DLC wajib dipecah ke folder terpisah `modules/dlc/` (bukan 1 monolit besar).

---

## 2. Arsitektur Hybrid DLC (`modules/dlc/`)

```
Cloud (Tanpa Rebuild APK)                         Client Android (Godot 4.5 — Gasing Nusantara)
─────────────────────────                         ─────────────────────────────────────────────
[Sculta MCP] -> .glb (WT=ok NM=0)                 ┌─ Autoload: DlcManager (modules/dlc/)
[JSON Data]  -> gasing / stage / part / config    │   ├─ DlcConfig.gd       (API, GAME_ID="gasing", path)
[Thumbnail]  -> 512x320 JPG                       │   ├─ DlcStorage.gd      (SHA-256, atomic write, cache)
       │                                          │   ├─ DlcDownloader.gd   (HTTP queue, retry, progress)
       ▼ gdrive_upload (mcp-termux)               │   └─ DlcCatalogMerger.gd(hot-merge ke GasingCatalog)
[CDN Drive] https://dev.bungtemin.net/api/drive/  │
       │                                          ▼ simpan lokal & verifikasi
       ▼ adminpanel_upsert_dlc (target_games)     user://dlc/
[Manifest API] /api/dlc?game=gasing               ├── manifest.json         (cache offline)
 (Turso DB: dlc_packages, qa_status, sha256)      ├── gasings/<id>/         (pack.json + model.glb + thumb.jpg)
       │                                          ├── stages/<id>/          (stage.json + props/*.glb + thumb.jpg)
       └──────────── HTTPS GET ──────────────────►├── parts/<id>.json       (paku & tali tambahan)
                                                  ├── config/<id>.json      (hotfix combat/physics balance)
                                                  ├── bgm/<id>.ogg          (musik tradisional daerah)
                                                  └── pcks/<id>.pck         (ProjectSettings.load_resource_pack)
                                                               │
                                                               ▼ emit GameEvents.dlc_catalog_reloaded
                                                  [GasingCatalog] -> [LobbyOverlay / BengkelOverlay / ArenaWorld]
```

### Jenis Paket DLC yang Didukung (Hybrid)

| Jenis (`kind`) | Isi Paket | Lokasi di `user://dlc/` | Mekanisme Muat di Godot 4.5 |
|---|---|---|---|
| `gasing` *(atau `cosmetic` + `meta_json.type="gasing"`)* | Metadata JSON gasing + file 3D Sculta `.glb` + thumbnail | `user://dlc/gasings/<id>/` | `GasingCatalog.load_glb_scene("user://...")` via `GLTFDocument` + merge ke `GASINGS` |
| `stage` *(atau `map`)* | JSON stage (palet langit/fog/tanah/lawan AI) + opsional prop Sculta `.glb` + thumbnail | `user://dlc/stages/<id>/` | Merge ke `STAGES` + `ArenaDecorBuilder` muat prop custom `.glb` |
| `part` *(atau `config`)* | JSON tambahan `pakus[]` & `talis[]` (atau opsional `.glb` paku modular) | `user://dlc/parts/<id>.json` | Merge ke `PAKUS` & `TALIS` di `GasingCatalog` |
| `config` | Override sebagian/penuh `combat_balance.json` / `physics_config.json` | `user://dlc/config/<id>.json` | Hot-reload `CombatConfig` & `PhysicsConfig` (live balance tuning!) |
| `bgm` | Audio `.ogg` / `.mp3` musik daerah Nusantara | `user://dlc/bgm/<id>.ogg` | `AudioStreamOggVorbis.load_from_file()` di `BgmManager` |
| `pck` | Godot Resource Pack `.pck` (scene, shader, VFX, mode baru) | `user://dlc/pcks/<id>.pck` | `ProjectSettings.load_resource_pack(path, false)` saat startup/install |

---

## 3. Roadmap & Checklist Implementasi Berfase

### Fase DLC-0 — Prasyarat Android, Backend & CI/CD (Wajib Sebelum Coding Client)
- [ ] **Izin Internet Android (`export_presets.cfg`):** Tambahkan `permissions/internet=true` (dan `permissions/access_network_state=true`) di `export_presets.cfg` agar APK Android bisa mengakses HTTPS Manifest & CDN. *(Saat ini belum tercantum di `export_presets.cfg`!)*
- [ ] **Isolasi CI/CD (`.github/workflows/build-apk.yml`):** Tambahkan `dlc/**` pada `paths-ignore` dan `dlc/*` pada `exclude_filter` di `export_presets.cfg` agar staging aset DLC tidak memicu build APK atau menggemukkan ukuran APK dasar.
- [ ] **Konfirmasi Multi-Game Backend (`/api/dlc` di `thecuptip-ranking`):**
  - [ ] Verifikasi filter `?game=gasing` di `api/dlc.js` agar **hanya** mengembalikan paket dengan `target_games` memuat `"gasing"` (dan paket Gasing Nusantara **tidak bocor** ke `cuptip` atau `ludo3d`).
  - [ ] Putuskan strategi `kind`:
    - *Opsi A (Cepat, 0 ubah backend):* Pakai `kind` eksisting (`cosmetic`, `map`, `config`, `bgm`, `pck`) dengan penanda spesifik di `meta_json` (`{"gasing_kind": "gasing" | "stage" | "part", ...}`).
    - *Opsi B (Rapi jangka panjang):* Tambah `"gasing"`, `"stage"`, `"part"` ke `VALID_KINDS` di `api/dlc.js` & `~/mcp-coding-server/adminpanel-tools.mjs`.
  - [ ] Pastikan dukungan channel QA (`?game=gasing&channel=qa` + header `X-QA-Key`) siap dipakai untuk uji coba DLC sebelum `qa_status="published"`.
- [ ] **Tambah Sinyal Event Bus (`modules/core/GameEvents.gd`):**
  - [ ] `signal dlc_sync_started()`
  - [ ] `signal dlc_manifest_loaded(packages: Array)`
  - [ ] `signal dlc_download_progress(pkg_id: String, ratio: float, status_text: String)`
  - [ ] `signal dlc_package_installed(pkg_id: String, kind: String)`
  - [ ] `signal dlc_package_removed(pkg_id: String)`
  - [ ] `signal dlc_catalog_reloaded(counts: Dictionary)`

---

### Fase DLC-1 — Core Engine Client (`modules/dlc/`, semua file `<= 450 baris`)
- [ ] **`modules/dlc/DlcConfig.gd` (~80 baris):**
  - [ ] Definisikan `DEFAULT_API_BASE = "https://thecuptip.nufat.id"`, `GAME_ID = "gasing"`, `DLC_ROOT = "user://dlc"`, `MANIFEST_CACHE = "user://dlc/manifest.json"`, `INSTALLED_INDEX = "user://dlc/installed.json"`.
  - [ ] Helper perbandingan semver `is_app_version_compatible(min_ver: String, current_ver: String) -> bool` (baca `ProjectSettings.get_setting("application/config/version")`).
  - [ ] Helper sanitasi slug `_safe_id(raw: String)` (`[a-z0-9_-]`) & pemetaan path tujuan per `kind`.
- [ ] **`modules/dlc/DlcStorage.gd` (~220 baris):**
  - [ ] Buat seluruh subdirektori `user://dlc/{gasings,stages,parts,config,bgm,pcks,thumbs,tmp}` otomatis (baik `user://` maupun `ProjectSettings.globalize_path()`).
  - [ ] Implementasi **Atomic Write** (`.tmp` → rename ke target) **dengan fallback wajib Android** (`FileAccess.open(dest, FileAccess.WRITE)` apabila `DirAccess.rename_absolute` gagal di scoped storage Android).
  - [ ] Implementasi verifikasi **SHA-256** menggunakan `HashingContext.HASH_SHA256` (bandingkan lowercase hex dengan `pkg.sha256`).
  - [ ] Validasi payload sebelum di-commit:
    - JSON (`JSON.parse_string()` + cek key wajib per jenis paket).
    - GLB (cek ukuran >= 12 byte & magic header `0x46546C67` / `"glTF"` + uji cepat `GLTFDocument.append_from_buffer`).
    - PCK (cek magic header `"GDPC"`).
  - [ ] Simpan & baca `installed.json` + `manifest.json` untuk dukungan **100% Offline Mode** (DLC yang sudah diunduh tetap bisa dimainkan tanpa internet!).
  - [ ] Fungsi `uninstall_package(pkg_id: String)` bersih (hapus file + cache thumbnail + update `installed.json`).
- [ ] **`modules/dlc/DlcDownloader.gd` (~230 baris):**
  - [ ] Kelola `HTTPRequest` khusus manifest (`timeout = 18.0`) & unduhan file (`timeout = 25.0`).
  - [ ] **WAJIB Android Gotcha:** Set `accept_gzip = false` pada **semua** `HTTPRequest` agar proxy Drive Vercel tidak memicu error dekompresi / SHA-256 mismatch.
  - [ ] Antrean unduhan berurutan (*download queue*) dengan dukungan **multi-file bundle** (mis. 1 paket Gasing mengunduh `pack.json` + `model.glb` dari `meta_json.glb_url` + `thumb.jpg` dari `thumb_url`).
  - [ ] Mekanisme **2x auto-retry** (jeda `1.5 detik`) untuk bertahan dari cold-start Vercel / jaringan HP tidak stabil (`RESULT_TIMEOUT`, `r=13 c=0`).
  - [ ] Laporkan progres unduhan berkala (`get_downloaded_bytes() / get_body_size()`) ke `GameEvents.dlc_download_progress`.
- [ ] **`modules/dlc/DlcManager.gd` (Autoload, ~260 baris):**
  - [ ] Daftarkan sebagai Autoload di `project.godot` (tepat setelah `GameEvents` dan sebelum/bersama `GasingCatalog`).
  - [ ] Saat `_ready()`: muat `manifest.json` & `installed.json` lokal → mount semua `.pck` terpasang (`ProjectSettings.load_resource_pack`) → picu merge awal offline.
  - [ ] Fungsi `sync_manifest(silent: bool = true)`: fetch `GET /api/dlc?game=gasing` → filter `min_app_version` & `active=1` → auto-antre paket `required=1` yang belum terpasang atau versinya lebih baru (`remote.version > local.version`).
  - [ ] Fungsi `download_package(pkg_id: String)` untuk paket opsional (`required=0`, on-demand dari UI Pusat DLC).
  - [ ] Fungsi `remove_package(pkg_id: String)` & `get_update_count() -> int` (untuk badge notifikasi di tombol Lobi).
  - [ ] Catat telemetri unduhan ringan (opsional, non-blocking) atau status debug terakhir (`last_status`).

---

### Fase DLC-2 — Integrasi Katalog, World, Audio & SaveData (Hot-Reload Tanpa Restart)
- [ ] **`modules/dlc/DlcCatalogMerger.gd` (~220 baris) + Hook di `modules/catalog/GasingCatalog.gd`:**
  - [ ] Pisahkan data bawaan (`_base_gasings`, `_base_pakus`, `_base_talis`, `_base_stages`) dari hasil merge DLC agar `reload_all()` idempoten & aman dipanggil berulang kali.
  - [ ] Merge DLC Gasing ke `GASINGS`:
    - Tandai setiap entri DLC dengan `"is_dlc": true`, `"dlc_id": pkg_id`, `"dlc_version": ver`.
    - Arahkan field `"glb"` ke path lokal `user://dlc/gasings/<id>/model.glb`.
    - Jika `id` sama dengan gasing bawaan → izinkan *safe override* atau tolak duplikat (default: DLC memakai prefix/slug unik seperti `dlc_dayak`, override hanya jika `allow_override: true`).
  - [ ] Merge DLC Stage ke `STAGES`:
    - Tetapkan `index` berurutan setelah stage bawaan, parse seluruh warna (`sky_top`, `fog_color`, `ground_color`, `accent_fabric`, dll.) dengan fallback aman, serta baca `custom_props` (array path `.glb` prop khas daerah).
  - [ ] Merge DLC Paku & Tali ke `PAKUS` & `TALIS`.
  - [ ] Hapus entri lama di `_scene_cache` (`invalidate_glb_cache(path)`) setiap kali paket DLC diperbarui ke versi baru agar model 3D langsung berganti tanpa restart!
- [ ] **Live Balance Override (`CombatConfig.gd` & `PhysicsConfig.gd`):**
  - [ ] Tambahkan `reload_with_override(override_dict: Dictionary)` agar paket `kind="config"` bisa menambal angka keseimbangan duel (mis. durasi parry / stamina RPM) secara OTA dengan batas aman (*clamped min/max* agar tidak merusak gameplay).
- [ ] **Custom Props Arena (`modules/world/ArenaDecorBuilder.gd`):**
  - [ ] Tambah slot prop dinamis opsional per stage (`stage.custom_props`) sehingga map DLC bisa mengganti/menambah landmark 3D Sculta (mis. *Gapura Pura Bali*, *Patung Mandau/Lamin Dayak*, *Atap Gonjong Minang*) yang dimuat dari `user://dlc/stages/<id>/`.
- [ ] **Musik Daerah Dinamis (`modules/audio/BgmManager.gd`):**
  - [ ] Dukung pemutaran file `.ogg` / `.mp3` dari `user://dlc/bgm/<id>.ogg` per stage (`stage.bgm_id`) dengan fallback mulus ke BGM prosedural bawaan bila file belum terunduh.
- [ ] **Keamanan Loadout (`modules/persistence/SaveData.gd`):**
  - [ ] Tambah `validate_equipped_loadout()` setelah `DlcCatalogMerger` selesai: jika `equipped_gasing` / `equipped_paku` / `equipped_tali` berasal dari DLC yang sudah dihapus atau tidak aktif, otomatis fallback aman ke `"panggal"` / `"besi_tumpul"` / `"rami_klasik"`!
  - [ ] Pastikan `current_stage_idx` di `Main.gd` selalu di-clamp ke `GasingCatalog.STAGES.size() - 1` saat stage DLC dilepas.

---

### Fase DLC-3 — UI Pusat DLC yang Ramah & Intuitif (`modules/ui/`)
- [ ] **Tombol & Badge di Lobi (`modules/ui/LobbyOverlay.gd`):**
  - [ ] Tambahkan tombol kompak **`📦 DLC`** di top bar (sebelah `❓ CARA MAIN`) dengan **titik notifikasi / angka badge** jika ada paket baru atau pembaruan tersedia.
  - [ ] Saat startup masuk Lobi, jalankan `DlcManager.sync_manifest()` secara asinkron di latar belakang (non-blocking — pemain tetap bisa langsung main offline!) dengan pill status kecil non-intrusif bila ada paket wajib sedang diunduh.
  - [ ] Hubungkan ke `GameEvents.dlc_catalog_reloaded` agar `LobbyOverlay`, `LobbyMapCarousel`, dan `BengkelOverlay` langsung me-refresh daftar Gasing, Paku, Tali, dan Map secara live!
- [ ] **Modal Pusat DLC (`modules/ui/DlcHubModal.gd`, `<= 420 baris`):**
  - [ ] Header: Judul **`📦 PUSAT DLC NUSANTARA`**, indikator status koneksi (`Online` / `Mode Offline`), ukuran total penyimpanan DLC terpakai (`MB`), tombol **`🔄 CEK UPDATE`**, dan **`✕ TUTUP`**.
  - [ ] Tab filter bersih: **`SEMUA`**, **`🌀 GASING`**, **`🗺️ GELANGGANG`**, **`⚙️ PAKU & BGM`**, **`✅ TERPASANG`**.
  - [ ] Kartu paket informatif:
    - Thumbnail 16:10 (atau preview ikon & aksen warna jika tanpa thumbnail).
    - Nama paket, tag kategori, versi (`v1` → `v2`), & ukuran file (`148 KB` / `1.2 MB`).
    - Deskripsi singkat + daftar isi (mis. `+1 Gasing Sculta · Jurus Baru`).
    - Tombol aksi dinamis: **`⬇ UNDUH`** → bar progres `45%` → **`✅ TERPASANG`** / **`⬆ PERBARUI`** / **`🗑 HAPUS`**.
  - [ ] Badge kecil **`DLC`** (emas/toska) pada kartu Gasing di `BengkelOverlay` dan kartu Map di `LobbyMapCarousel` agar pemain mudah mengenali konten tambahan.

---

### Fase DLC-4 — Pipeline Pembuatan, Validasi & Publikasi DLC (Sculta + MCP)
- [ ] **Folder Staging Lokal `dlc/` (terpisah dari `assets/` APK):**
  - [ ] Buat struktur `dlc/gasings/`, `dlc/stages/`, `dlc/parts/`, `dlc/configs/`, `dlc/bgm/`, `dlc/thumbs/` untuk menyimpan sumber paket DLC di repo tanpa ikut terpaket ke APK.
- [ ] **Script Validator & Packager (`tools/validate_dlc.py`):**
  - [ ] Validasi sintaks JSON & seluruh key wajib per tipe paket (`gasing`, `stage`, `part`, `config`).
  - [ ] Validasi setiap file `.glb` (header `glTF`, batas ukuran disarankan `<= 350 KB` per gasing / `<= 600 KB` per prop) dan thumbnail (`512x320` JPG `<= 150 KB`).
  - [ ] Validasi `jurus_style` hanya memakai gaya valid (`balanced`, `speed`, `heavy`, `fortress`, `vortex`, `pusaka`) dan statistik dalam rentang fair-play.
  - [ ] Hitung otomatis `sha256` & `size_bytes` serta cetak ringkasan siap publish untuk `gdrive_upload` + `adminpanel_upsert_dlc`.
- [ ] **Perbarui `tools/check_gd.py`:**
  - [ ] Pastikan seluruh file baru di `modules/dlc/` dan `modules/ui/DlcHubModal.gd` ikut dicek batas `<= 450 baris`, `class_name` unik, dan sintaks Godot 4.5.
- [ ] **SOP Publikasi 1-Menit (Zero APK Rebuild):**
  1. Pahat model `.glb` via **Sculta MCP** (`tx(reset)` → `eval(strict=true)` `WT=ok NM=0` → `inspect` PNG → `export` `.glb`).
  2. Tulis file manifest paket JSON di `dlc/<jenis>/<id>.json` + validasi dengan `python3 tools/validate_dlc.py`.
  3. Upload `.glb`, `.json`, dan thumbnail via `mcp-termux` `gdrive_upload` → gunakan URL publik **`https://dev.bungtemin.net/api/drive/<FILE_ID>`** *(JANGAN pakai `nudb.bungtemin.net/gdrive/file/...` yang 403!)*.
  4. Uji URL publik dengan `curl -fsSI "https://dev.bungtemin.net/api/drive/<FILE_ID>"` (wajib HTTP 200).
  5. Daftarkan via `adminpanel_upsert_dlc` dengan `target_games: "gasing"`, `qa_status: "review"` dulu untuk tes internal, lalu naikkan ke `qa_status: "published"` & `active: true`.
  6. Update konten? Cukup upload ulang file baru & naikkan `version = old_version + 1` → client otomatis unduh versi terbaru!

---

### Fase DLC-5 — Katalog Paket Konten DLC Perdana (Roadmap Konten Nusantara)
- [ ] **Paket DLC #1 — `gasing_dayak` (*Gasing Bagasing Dayak Borneo*):**
  - [ ] Pahat `gasing_dayak.glb` di Sculta MCP (kayu ulin gelap, ukiran perisai Dayak merah-kuning-putih, cincin rotan kuningan, `WT=ok NM=0`).
  - [ ] Stat fokus *Vortex/Heavy*, Jurus **`BADAI MANDAU`** (`vortex`), `min_app_version: "1.3.4"`.
- [ ] **Paket DLC #2 — `gasing_barong` (*Gasing Barong Bali*):**
  - [ ] Pahat `gasing_barong.glb` di Sculta MCP (mahkota emas ukiran Bali, kain poleng hitam-putih, permata merah delima).
  - [ ] Stat fokus *Fortress/Parry*, Jurus **`PERISAI BARONG`** (`fortress`).
- [ ] **Paket DLC #3 — `stage_pura_bali` (*Pelataran Pura Uluwatu Bali*):**
  - [ ] Pahat 1–2 prop khas Sculta (`prop_gapura_bali.glb` Candi Bentar + `prop_penjor_bali.glb`).
  - [ ] JSON stage senja jingga-ungu samudra, lawan AI *Bli Made — Empu Barong*, bintang 5.
- [ ] **Paket DLC #4 — `stage_festival_malam` (*Alun-Alun Festival Lampion Malam*):**
  - [ ] Atmosfer malam berbintang, lentera energy tinggi (`1.65`), kabut nila hangat, kunang-kunang emas padat, lawan bos event!
- [ ] **Paket DLC #5 — `parts_pusaka_nusantara` (*Paku & Tali Edisi Khusus*):**
  - [ ] Paku Kristal Merapi (`parry_bonus +0.08`, pangkah tajam) & Tali Sutra Bugis (`jurus_rate_mult 1.25`).
- [ ] **Paket DLC #6 — `bgm_nusantara_vol1` (*Audio Musik Daerah `.ogg`*):**
  - [ ] Trek looping ringan (`<= 450 KB` per trek, OGG Vorbis 96 kbps) untuk Pendopo Jawa, Pesisir Melayu, & Pura Bali.

---

### Fase DLC-6 — Pengujian End-to-End & Keamanan (QA Checklist)
- [ ] **Test Fresh Install Online:** Buka game pertama kali → manifest termuat → paket `required=1` terunduh otomatis → Gasing & Map baru langsung muncul di Lobi & Bengkel tanpa restart.
- [ ] **Test On-Demand Download & Cancel/Retry:** Unduh paket opsional dari `📦 PUSAT DLC` → putus koneksi di tengah jalan → pastikan tidak ada file korup (`.tmp` dibersihkan) & tombol Retry berhasil menyelesaikan unduhan.
- [ ] **Test SHA-256 Corrupt Rejection:** Simulasikan hash tidak cocok → file ditolak & versi lama tetap aman dipakai.
- [ ] **Test Update Versi (`v1 -> v2`):** Naikkan `version` di Admin Panel → buka ulang Lobi → badge update muncul → file `.glb` baru menggantikan cache lama di `GasingCatalog._scene_cache`.
- [ ] **Test Mode Pesawat (Offline 100%):** Matikan Wi-Fi/Data → buka game → seluruh DLC terpasang tetap bisa dipilih, di-render di 3D Arena, & dimainkan sampai selesai tanpa crash/freeze.
- [ ] **Test Hapus DLC Saat Sedang Dipakai:** Hapus DLC Gasing yang sedang diequip → `SaveData.validate_equipped_loadout()` otomatis kembali ke `panggal` tanpa error null.
- [ ] **Test Isolasi Multi-Game:** Verifikasi endpoint `/api/dlc?game=cuptip` & `/api/dlc?game=ludo3d` **tidak** menampilkan paket `target_games="gasing"`.

---

## 4. Kontrak Skema JSON Paket DLC

### A. Contoh Manifest Paket Gasing (`dlc/gasings/gasing_dayak.json`)
```json
{
  "schema_version": 1,
  "dlc_type": "gasing",
  "min_app_version": "1.3.4",
  "gasing": {
    "id": "dlc_dayak",
    "name": "Bagasing Ulin Dayak",
    "region": "Kalimantan",
    "style": "Gasing Pusaran Ulin",
    "desc": "Gasing kayu ulin Kalimantan bermotif tameng Dayak dengan cincin kuningan berat.",
    "jurus_name": "BADAI MANDAU",
    "jurus_style": "vortex",
    "glb_file": "model.glb",
    "price": 0,
    "mass": 1.18,
    "radius": 0.495,
    "inertia": 1.24,
    "max_rpm": 3280.0,
    "pangkah": 90,
    "uri": 86,
    "stability": 89,
    "accent": [0.88, 0.22, 0.16]
  },
  "assets": {
    "glb_url": "https://dev.bungtemin.net/api/drive/<GLB_FILE_ID>",
    "glb_sha256": "<64-hex-sha256>",
    "glb_size_bytes": 142800
  }
}
```

### B. Contoh Manifest Paket Gelanggang/Stage (`dlc/stages/stage_pura_bali.json`)
```json
{
  "schema_version": 1,
  "dlc_type": "stage",
  "min_app_version": "1.3.4",
  "stage": {
    "id": "dlc_pura_bali",
    "name": "Pelataran Pura Uluwatu",
    "region": "Bali",
    "tagline": "Tebing senja samudra dengan gapura candi bentar & penjor emas",
    "difficulty_label": "Legenda",
    "stars": 5,
    "opponent": "Bli Made",
    "opponent_title": "Empu Barong",
    "ai_gasing": "dlc_barong",
    "ai_paku": "baja_runcing",
    "ai_tali": "sutra_raja",
    "ai_skill": 0.84,
    "reward": 320,
    "sky_top": [0.22, 0.16, 0.42],
    "sky_horizon": [0.96, 0.54, 0.28],
    "sun_color": [1.0, 0.78, 0.52],
    "sun_energy": 1.32,
    "clay_tint": [0.64, 0.46, 0.34],
    "ground_color": [0.24, 0.26, 0.22],
    "plaza_color": [0.44, 0.38, 0.34],
    "accent_fabric": [0.92, 0.76, 0.18],
    "fog_color": [0.82, 0.52, 0.38],
    "fog_density": 0.013,
    "lantern_energy": 1.35,
    "bgm_id": "bgm_gamelan_bali"
  },
  "custom_props": [
    {
      "file": "prop_gapura_bali.glb",
      "url": "https://dev.bungtemin.net/api/drive/<PROP_FILE_ID>",
      "sha256": "<64-hex-sha256>",
      "pos": [0.0, -0.22, -10.8],
      "rot_y_deg": 0.0,
      "scale": 1.0
    }
  ]
}
```

---

## 5. Pembagian Kerja Paralel Tim (Bebas Konflik Merge)

| Tim / Peran | Ruang Lingkup File | Dependensi |
|---|---|---|
| **Tim Backend / Ops** | `api/dlc.js` (`target_games="gasing"`), `export_presets.cfg` (`permissions/internet`), `.github/workflows/build-apk.yml`, `tools/validate_dlc.py` | Bisa mulai duluan (Fase DLC-0) |
| **Tim Core DLC** | `modules/dlc/{DlcConfig,DlcStorage,DlcDownloader,DlcManager,DlcCatalogMerger}.gd`, `GameEvents.gd` | Kontrak JSON Bab 4 |
| **Tim Katalog & World** | Hook merge di `GasingCatalog.gd`, fallback `SaveData.gd`, slot prop `ArenaDecorBuilder.gd`, & `BgmManager.gd` | Sinyal di `GameEvents.gd` |
| **Tim UI/UX** | `modules/ui/DlcHubModal.gd`, tombol `📦 DLC` di `LobbyOverlay.gd`, badge DLC di `BengkelOverlay.gd` & `LobbyMapCarousel.gd` | API publik `DlcManager` |
| **Tim 3D Sculta & Konten** | Pahatan `.glb` baru (`gasing_dayak`, `gasing_barong`, `prop_gapura_bali`), JSON paket di `dlc/`, & thumbnail 512×320 | Dapat jalan paralel kapan saja! |
