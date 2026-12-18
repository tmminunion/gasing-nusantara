# TODO — Gasing Nusantara 3D

**Status Versi:** `v1.0.2` (Play Store Build Code `3` ✅, basis fitur gameplay `v1.3.3` modular + environment Nusantara) — **Web `nufat.id/gangsing/` Live, Branding Google Play Store Lengkap (`id` & `en-US`), & CI/CD Multi-Track `alpha,beta,production` Aktif!**
**Package ID Android:** `id.nufat.gasingnusantara` | **Web Resmi:** `https://nufat.id/gangsing/`
**Aturan Versi Patch Berikutnya:** Gunakan format patch **`1`–`99`** (`1.0.3`–`1.0.99` / pola `X.Y.1`–`X.Y.99`) di `project.godot` & `export_presets.cfg` (Play Store `versionCode` otomatis sinkron via `node tools/playstore_publish.mjs --max-code`).
**Mesin Aset 3D:** **Sculta MCP** (19 aset `.glb` di `assets/models/`).
**Roadmap Hybrid DLC:** Lihat rincian teknis, skema JSON, & checklist lengkap di [`DLC_TODO.md`](DLC_TODO.md).

## Fase 1.8 — Google Play Store Branding, Web `nufat.id/gangsing/` & CI/CD Multi-Track (`v1.0.2` ✅ Code 3)
- [x] Bangun & deploy halaman resmi bilingual **`nufat.id/gangsing/`** di repo `profilnufat` (`gangsing/index.html`, `gangsing/privacy/index.html`, `gangsing/delete-data/index.html`, `logo.png` `512×512`, `showcase.png` `960×640`, & `sitemap.xml` — terverifikasi HTTP 200 di Netlify)
- [x] Perbaiki background kotak putih pada **`assets/icon_512.png`** (`512×512` RGB medali emas Surya Majapahit) & **`assets/boot_splash.png`** (`1280×720` RGB)
- [x] Buat generator aset grafis **`playstore/build_playstore_assets.py`** + **`playstore/.gdignore`** (13 aset terverifikasi visual: `icon_512.png`, `feature_graphic.png` `1024×500`, & 5 `phone_1..5.png` `1920×1080` Landscape untuk `id` dan `en`)
- [x] Unggah & commit **App Details** (`contactWebsite: https://nufat.id/gangsing`), Store Listing (`id`, `en-US`, plus `ms` & `ja-JP`), ikon, feature graphic, & 5 screenshot ke Google Play Console (`id.nufat.gasingnusantara`)
- [x] Upgrade CI/CD multi-track **`.github/workflows/publish-playstore.yml`** + zero-dependency **`tools/playstore_publish.mjs`** (1 atomic Edit untuk `alpha,beta,production`, sinkron `--max-code`, auto fallback `completed` → `draft` untuk app draft baru, exclude `playstore/*, *.mjs` di `export_presets.cfg`, & conflict-free version bump ke `main`)
- [x] Jalankan workflow multi-track GitHub Actions (`50366712154`) & verifikasi live di Google Play Console: `v1.0.2 (code 3)` terpasang di **`alpha`**, **`beta`**, & **`production`** (status `draft` otomatis karena aplikasi masih menunggu penyelesaian checklist perdana di Play Console; `internal` `1.0.1` code `2` `completed`)
- [ ] **[Tindakan di Play Console Web UI]** Selesaikan checklist perdana (App Content / Content Rating / Target Audience / Data Safety / Negara distribusi) untuk `id.nufat.gasingnusantara`, lalu kirim rilis perdana agar status aplikasi keluar dari mode *draft app* (setelah itu workflow otomatis memakai `status=completed`)

## Fase 1.7.3 — Environment Gelanggang Asri & UI Super Intuitif (`v1.3.3` ✅ Build 108)
- [x] Pahat **4 Prop Environment Nusantara Baru** via **Sculta MCP** (`WT=ok NM=0`): `prop_lentera_pendopo.glb`, `prop_payung_tedung.glb`, `prop_bangku_tali.glb`, & `prop_rumpun_bambu.glb`
- [x] Buat modul **`modules/world/ArenaDecorBuilder.gd`**: hamparan bertekstur prosedural, pelataran batu melingkar 16 ubin, cincin panduan kedalaman mangkok, siluet perbukitan 360°, 4 lentera berpijar (`OmniLight3D`), 4 payung tedung berganti warna per stage, 2 bangku tali, 8 rumpun bambu, & partikel kunang-kunang emas
- [x] Perkaya **`data/stages.json`** & **`modules/world/ArenaWorld.gd`** dengan kabut atmosfer lembut (*exponential fog*), palet tanah/pelataran/kain/lentera, bintang kesulitan, & tagline per daerah Nusantara
- [x] Rombak **`modules/ui/LobbyOverlay.gd`** + **`modules/ui/LobbyMapCarousel.gd`** jadi alur bernomor super jelas (`1. GASING KAMU` di kiri, showcase 3D lega di tengah, `2. PILIH MODE` beserta keterangan di kanan, `3. MAP CAROUSEL` & tombol `▶ MAIN SEKARANG` di bawah)
- [x] Buat **`modules/ui/HelpGuideModal.gd`** (Panduan visual 3 langkah *Cara Main* dapat dibuka dari tombol `❓ CARA MAIN` di Lobi)
- [x] Perjelas **`modules/ui/BengkelOverlay.gd`** (tab bernomor `1. GASING` / `2. PAKU` / `3. TALI`, chip stat & badge efek konkret, tombol langsung `▶ MAIN`)
- [x] Perjelas **HUD & Kontrol Duel** (`MatchHudOverlay.gd`, `GlassHudRenderer.gd`, `MatchHudSync.gd`, `GasingHudControls.gd`): label bar **Putaran & Jurus**, penanda **`★ EMAS`/`★ LEPAS!`** & **`MU` vs `AI`**, label joystick **`BIDIK`/`GERAK`**, halo berkedip **`TANGKIS!`** saat lawan telegraph, sisa detik cooldown (`1.5d`), & pill instruksi kontras tinggi
- [x] Upgrade **`modules/ui/ResultModal.gd`** & **`modules/match/MatchSummaryBuilder.gd`** dengan 3 kartu statistik jelas, tips taktis, & tombol cepat `🔧 GANTI GASING`

## Fase 1.7.2 — Refaktor Modular Penuh & 6 Gaya Jurus (`v1.3.2` ✅ Build 107)
- [x] Global `GameEvents` Event Bus, `data/physics_config.json`, seluruh modul `<= 450 baris`, 6 Gaya Jurus unik, & validator `tools/check_gd.py`

## Fase 1.7.1 — Hotfix Tata Letak Lobi 3D (`v1.3.1` ✅ Build 106)
- [x] Perbaiki anchor `bot_holder` di Lobi agar Carousel Map & Tombol `▶ MAIN SEKARANG` tampil penuh di layar

## Fase 1.7 — Arsitektur Modular Awal + Skill Combat + Tombol Besar (`v1.3.0` ✅ Build 105)
- [x] Pecah proyek ke `data/*.json` + `modules/`, 11 Gasing Sculta terbuka gratis, Skill Serang/Bertahan/Parry/Jurus, & tombol kaca 3D besar

## Fase 1.6 & Sebelumnya (`v1.0.0` – `v1.2.0` ✅)
- [x] Arena Mangkok Kerucut Cekung Sculta, Adu Lempar Bareng 4.5 dtk, Fisika Multi-Clash Berhenti Duluan Kalah, & CI/CD APK + Telegram

## Fase 2 — Sistem Hybrid DLC OTA & Kerja Paralel Tim (`v1.3.4+`)
- [ ] **[Sistem Hybrid DLC — Lihat [`DLC_TODO.md`](DLC_TODO.md)]** Implementasi penuh sistem DLC OTA tanpa rebuild APK:
  - [ ] Fase DLC-0: Tambah `permissions/internet=true` di `export_presets.cfg`, `dlc/**` di `paths-ignore`, & verifikasi `?game=gasing` di `/api/dlc`
  - [ ] Fase DLC-1: Modul `modules/dlc/` (`DlcConfig`, `DlcStorage` SHA-256 + atomic write, `DlcDownloader` `accept_gzip=false`, `DlcManager` Autoload)
  - [ ] Fase DLC-2: `DlcCatalogMerger` hot-reload `GasingCatalog` (`.glb`/JSON/Stage/Parts/Config/BGM) + fallback aman `SaveData`
  - [ ] Fase DLC-3: UI **`📦 PUSAT DLC`** (`modules/ui/DlcHubModal.gd`) & badge update di `LobbyOverlay`
  - [ ] Fase DLC-4 & 5: Validator `tools/validate_dlc.py` + Paket DLC Perdana (*Gasing Dayak*, *Gasing Barong*, *Pura Uluwatu Bali*, *Festival Malam*)
- [ ] **[Tim 3D Sculta]** Pahat model **Paku / Paksi modular** & gasing baru (`gasing_dayak.glb`, `gasing_barong.glb`) via **Sculta MCP** lalu distribusikan via DLC atau `data/gasings.json`
- [ ] **[Tim World/VFX]** Tambah animasi gulungan tali 3D saat menahan *Lecut* di `modules/world/`
- [ ] **[Tim UI/Plugin]** Tambah modul *Achievement / Lencana* dengan berlangganan sinyal di `GameEvents`

## Fase 3 — Mabar & Kompetitif
- [ ] Mode *Pass & Play* 2 Pemain (`modules/match/PassPlayHandler.gd`) / LAN
- [ ] Papan peringkat rekor *Adu Uri* & *Tangkis Sempurna*
