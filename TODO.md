# TODO — Gasing Nusantara 3D

**Status Versi:** `v1.3.2` — **Refaktor Modular Penuh!** Seluruh 4 monolit besar dipecah ke modul ringkas (`<= 450 baris/file`), ditambah Global `GameEvents` Event Bus, `data/physics_config.json`, & 6 Gaya Jurus unik per jenis gasing!
**Aturan Versi Patch Berikutnya:** Gunakan format patch **`1`–`99`** (`1.3.1`–`1.3.99` / pola `X.Y.1`–`X.Y.99`) untuk setiap update patch berikutnya (bukan loncat minor version).
**Mesin Aset 3D:** **Sculta MCP** (15 aset `.glb` di `assets/models/` + studio preview di `assets/previews/`).

## Fase 1.7.2 — Refaktor Modular Penuh & 6 Gaya Jurus (`v1.3.2`)
- [x] Tambah **Global Event Bus** (`modules/core/GameEvents.gd` Autoload) untuk komunikasi longgar antar-modul (siap untuk plugin Achievement, Tutorial, & Multiplayer tanpa ubah `MatchController`)
- [x] Eksternaliskan seluruh parameter fisika mangkok/giroskop/pantulan ke **`data/physics_config.json`** + **`modules/physics/PhysicsConfig.gd`**
- [x] Pecah `scripts/Main.gd` (547 → ~145 baris) ke **`modules/ui/LobbyOverlay.gd`** & **`modules/ui/ResultModal.gd`**
- [x] Pecah `modules/physics/GasingBody.gd` (629 → ~350 baris fisika murni) dengan memisahkan visual 3D, aura, perisai, & telegraph ke **`modules/physics/GasingVisuals.gd`**
- [x] Pecah `modules/ui/GasingHudControls.gd` (613 → ~225 baris input multi-touch) dengan memisahkan renderer vektor 2D kubah kaca ke **`modules/ui/GlassHudRenderer.gd`**
- [x] Pecah `modules/match/MatchController.gd` (1096 → ~425 baris orkestrator tipis) ke 5 modul khusus: **`LaunchPhaseHandler.gd`**, **`DuelPhaseHandler.gd`**, **`PracticeModeHandler.gd`**, **`MatchHudSync.gd`**, & **`MatchSummaryBuilder.gd`**
- [x] Implementasikan **6 Gaya Jurus Unik** (`balanced`, `heavy`, `speed`, `stamina`, `defense`, `legend`) di `modules/combat/SkillSystem.gd`
- [x] Upgrade `tools/check_gd.py` dengan deteksi duplikasi `class_name`, audit batas `<= 450 baris/modul`, & validasi 5 file `data/*.json` + aset `.glb`

## Fase 1.7.1 — Hotfix Tata Letak Lobi 3D (`v1.3.1` ✅ Build 106)
- [x] Perbaiki anchor `bot_holder` di Lobi agar Carousel Map, Pilihan Mode, & Tombol **`▶ MAIN SEKARANG`** tampil penuh & lega di bagian bawah layar + rapikan bingkai kamera `CamMode.LOBBY`

## Fase 1.7 — Arsitektur Modular Awal + Skill Combat + Tombol Besar (`v1.3.0` ✅ Build 105)
- [x] Pecah proyek awal ke `data/*.json` + 8 modul fitur (`modules/`), integrasikan 11 Gasing Sculta terbuka gratis & Lobi Carousel 3D
- [x] Sistem skill **⚡ SERANG / KRITIS**, **🛡️ BERTAHAN / TANGKIS SEMPURNA**, **🔥 JURUS**, AI Telegraph, & perbesar seluruh tombol kaca 3D

## Fase 1.6 — Fisika Gasing Nyata Multi-Clash & Aturan Berhenti Duluan (`v1.2.0` ✅ Build 104)
- [x] Hapus kalah instan Ring-Out, dinding kayu jadi bumper pantul penuh, Newtonian Multi-Clash, Death Wobble, & Continuous Spin Hum

## Fase 1.5 & Fase 1 — Arena Mangkok Kerucut, Sculta 3D, & CI/CD (`v1.0.0` – `v1.1.0` ✅)
- [x] Arena Mangkok Kerucut Cekung Sculta, Adu Lempar Bareng 4.5 dtk, Full-Height Right Power Bar, 3D Glass Buttons, & GitHub Actions Android APK + Telegram

## Fase 2 — Kerja Paralel Tim (Siap Dikerjakan Bareng!)
- [ ] **[Tim 3D Sculta]** Pahat model **Paku / Paksi modular** & gasing baru (`gasing_dayak.glb`, `gasing_barong.glb`) via **Sculta MCP** lalu daftarkan ke `data/gasings.json`
- [ ] **[Tim World/VFX]** Pahat prop latar tambahan (`prop_tali_gulung.glb`, `prop_bangku_bambu.glb`, `prop_atap_joglo.glb`) & animasi gulungan tali 3D saat menahan *Lecut*
- [ ] **[Tim UI/Plugin]** Tambah modul *Tutorial 1-Slide* & *Achievement* cukup dengan berlangganan sinyal di `GameEvents`

## Fase 3 — Mabar & Kompetitif
- [ ] Mode *Pass & Play* 2 Pemain (`modules/match/PassPlayHandler.gd`) / LAN
- [ ] Papan peringkat rekor *Adu Uri* & *Tangkis Sempurna*
