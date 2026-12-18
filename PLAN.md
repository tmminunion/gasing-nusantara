# PLAN — Gasing Nusantara 3D

Panduan arsitektur **modular penuh (`v1.3.3`)**, lingkungan 3D Nusantara yang asri (**19 aset Sculta `.glb`**), **UI Lobi, Bengkel, Panduan 3-Langkah, & HUD Duel yang mudah dipahami**, mekanik **Skill Combat (Serang, Bertahan/Tangkis Sempurna, 6 Gaya Jurus)**, dan roadmap pengembangan **Gasing Nusantara** (`id.nufat.gasingnusantara`) di **Godot 4.5 (`GL Compatibility`, 1280×720 Landscape 16:9+)**.

---

## 1. Visi & Identitas Permainan (`v1.3.3`)
- **Genre:** Simulasi & Aksi Tradisional **Gasing Nusantara 3D** berbasis **Skill Kontrol & Fisika Nyata** — timing **⚡ SERANG / KRITIS**, **🛡️ BERTAHAN (Tangkis Sempurna / Perfect Parry)**, dan **🔥 JURUS PAMUNGKAS** unik per gaya gasing!
- **Lingkungan 3D Gelanggang Nusantara Asri & Dinamis (5 Tema Daerah):**
  - Setiap gelanggang memiliki palet langit, kabut atmosfer lembut (*exponential fog*), hamparan tanah/pantai/dermaga/terakota bertekstur prosedural, pelataran batu pijakan melingkar, cincin panduan kedalaman mangkok, 4 **Lentera Pendopo** berpijar hangat (`OmniLight3D`), 4 **Payung Tedung Adat** berwarna khas daerah, 2 **Bangku Bambu + Gulungan Tali**, 8 **Rumpun Bambu & Batu Taman**, siluet perbukitan 360°, serta kunang-kunang cahaya sore melayang!
- **UI Super Intuitif (Paham dalam 2 Detik):**
  - **Lobi 3 Langkah Bernomor:** Kiri **`1. GASING KAMU`** (switcher `◀ ▶`, 3 mini stat bar, tombol `🔧 GANTI / RAKIT`), Tengah lega 100% untuk pameran 3D gasing & gelanggang, Kanan **`2. PILIH MODE MAIN`** (3 kartu mode lengkap dengan penjelasan 1 baris), Bawah **`3. PILIH MAP`** (carousel 3 kartu + bintang tingkat kesulitan) + tombol besar **`▶ MAIN SEKARANG`**, plus tombol **`❓ CARA MAIN`** yang membuka panduan visual 3 langkah (`HelpGuideModal`).
  - **Bengkel Rakit Informatif:** Tab bernomor (`1. GASING`, `2. PAKU`, `3. TALI`) menampilkan chip stat & badge efek konkret (`+14% Serang`, `+18% Isi Jurus`, `+0.05d Tangkis`) + tombol langsung `▶ MAIN`.
  - **HUD & Kontrol Kaca 3D Jelas:** Label **Putaran (RPM) & Bar Jurus** terpisah jelas, bar kanan bertanda **`★ EMAS`/`★ LEPAS!`** (lempar) dan **`MU` vs `AI`** (duel), joystick berlabel **`BIDIK` / `GERAK`**, peringatan berkedip **`TANGKIS!`** saat lawan bersiap menyerang, angka sisa detik cooldown (`1.5d`), dan modal hasil 3 kartu statistik + tombol `🔧 GANTI GASING`.
- **Aturan Main Realistis:**
  - **Adu Lempar Bareng (`4.5 detik`):** Telat lempar = penalti skor `+1` lawan.
  - **Arena Mangkok Kerucut Tertutup (`y(r) = 0.085·r + 0.025·r²`):** Dinding kayu adalah bumper pantul penuh (**TIDAK ada kalah Ring-Out!**). Kedua gasing beradu bebas **6–15+ kali** sampai **yang berhenti / tumbang duluan dinyatakan kalah!**

---

## 2. Arsitektur Modular Penuh (`data/` + `modules/` + `GameEvents` Event Bus)
Seluruh modul dijaga ber-tanggung-jawab tunggal (**semua file ≤ 450 baris!**) agar kerja tim paralel bebas konflik (detail pembagian peran ada di [CONTRIBUTING.md](CONTRIBUTING.md)):

```
gasing-nusantara/
├── data/                                # 5 file Data JSON eksternal (tuning tanpa ubah GDScript!)
│   ├── gasings.json                     # 11 Gasing Nusantara Sculta (stats, jurus_name, jurus_style, glb)
│   ├── parts.json                       # 3 Paku/Paksi & 3 Tali Lilitan
│   ├── stages.json                      # 5 Map Gelanggang (kesulitan, tagline, langit, fog, tanah, pelataran, kain payung, lentera)
│   ├── combat_balance.json              # Parameter Serang, Bertahan, Parry, Jurus, & Cooldown
│   └── physics_config.json              # Parameter fisika kerucut, friksi RPM, oleng, pantulan, & micro-hop
├── modules/
│   ├── core/GameEvents.gd               # Autoload: Event Bus Global (sinyal longgar antar-modul)
│   ├── catalog/GasingCatalog.gd         # Autoload: JSON loader + dual-mode Sculta .glb cache
│   ├── persistence/SaveData.gd          # Autoload: simpan rekor (menang, tangkis, adu uri, loadout)
│   ├── audio/                           # Autoload: SfxManager & BgmManager
│   ├── physics/                         # ConeSurface, PhysicsConfig, GasingBody (fisika), GasingVisuals (3D/aura/perisai), TargetBambu
│   ├── combat/                          # CombatConfig, SkillSystem (6 jurus_style), ClashResolver, AiBrain
│   ├── world/                           # ArenaWorld (sky/fog/camera), ArenaDecorBuilder (props 360°/lentera/kunang-kunang), ArenaVfx
│   ├── ui/                              # UiTheme, LobbyOverlay, LobbyMapCarousel, HelpGuideModal, BengkelOverlay,
│   │                                    # ResultModal, MatchHudOverlay, GasingHudControls, & GlassHudRenderer
│   └── match/                           # MatchController, LaunchPhaseHandler, DuelPhaseHandler,
│                                        # PracticeModeHandler, MatchHudSync, & MatchSummaryBuilder
├── scenes/Main.tscn + scripts/Main.gd   # Router aplikasi tipis (~165 baris)
├── playstore/                           # Aset branding Play Store (diabaikan Godot via .gdignore & export exclude_filter)
│   ├── .gdignore                        # Cegah Godot mengimpor aset marketing ke .godot/
│   ├── build_playstore_assets.py        # Generator icon 512x512, feature graphic 1024x500, & 5 phone screenshots 1920x1080 (id/en)
│   ├── icon_512.png                     # Ikon aplikasi full-bleed Surya Majapahit 512x512 RGB
│   ├── id/ & en/                        # Paket grafis bilingual (feature_graphic.png + phone_1..5.png)
├── .github/workflows/
│   ├── build-android.yml                # Build debug APK + Telegram
│   └── publish-playstore.yml            # CI/CD Signed AAB Multi-Track Google Play (internal/alpha/beta/production)
└── tools/
    ├── check_gd.py                      # Validator sintaks GDScript, duplikat class_name, batas <=450 baris, & JSON/.glb
    └── playstore_publish.mjs            # Publisher Play API v3 zero-dependency (atomic multi-track, --max-code, auto draft fallback)
```

---

## 3. Standar & Pipeline Pemodelan 3D dengan Sculta (Wajib)
**Seluruh aset 3D di `assets/models/` wajib dipahat secara parametrik menggunakan Sculta MCP (`sculta` server: `tx`, `eval`, `inspect`, `export`) — tanpa aset pihak ketiga.**

1. **Reset & Strict:** `tx(action="reset")` → `eval(strict=true, scene=true)` (`WT=ok NM=0`).
2. **Sumbu & Pivot:** Z-up di Sculta otomatis menjadi Y-up di `.glb` Godot. Dasar prop & ujung bawah `paku` gasing wajib di `z = 0.0`.
3. **Katalog 19 Aset Sculta Saat Ini (`assets/models/`):**
   - **11 Gasing Nusantara:** `gasing_panggal.glb`, `gasing_panggal_bambu.glb`, `gasing_panggal_maung.glb`, `gasing_panggal_keraton.glb`, `gasing_panggal_baja.glb`, `gasing_panggal_merapi.glb`, `gasing_panggal_jade.glb`, `gasing_jantung.glb`, `gasing_piring.glb`, `gasing_berembang.glb`, `gasing_pusaka.glb`.
   - **8 Gelanggang & Prop Lingkungan:** `arena_gelanggang.glb`, `prop_candi_gate.glb`, `prop_pendopo_pillar.glb`, `prop_target_bambu.glb`, `prop_lentera_pendopo.glb`, `prop_payung_tedung.glb`, `prop_bangku_tali.glb`, `prop_rumpun_bambu.glb`.

---

## 4. Kontrak Antar-Komponen & Pipeline Google Play Store
- **Koordinat Arena:** `ConeSurface.bowl_y(r) = 0.085*r + 0.025*r^2` (pusat `r=0`, dinding bumper kayu `r=5.34`, tanpa Ring-Out).
- **Ekspor Android (`export_presets.cfg`):**
  - `include_filter="assets/*, assets/models/*, data/*, *.json"` agar seluruh JSON data & GLB terbungkus di APK/AAB.
  - `exclude_filter="assets/previews/*, tools/*, gdtoolkit/*, build/*, playstore/*, *.md, *.py, *.mjs"` agar aset marketing & skrip CI tidak memperbesar ukuran `.aab`.
- **Pipeline Google Play Store (`id.nufat.gasingnusantara`):**
  - **Web Resmi & Kebijakan:** `https://nufat.id/gangsing/`, `https://nufat.id/gangsing/privacy/`, & `https://nufat.id/gangsing/delete-data/` (dikelola di repo `tmminunion/profilnufat`).
  - **CI/CD Multi-Track:** `.github/workflows/publish-playstore.yml` mendukung input `track` (mis. `internal`, `alpha`, `beta`, `production`, atau gabungan `alpha,beta,production`), `play_status` (`completed` default dengan `AUTO_DRAFT_FALLBACK=true` saat app masih draft di Play Console, atau `draft` eksplisit), serta `bump` (`patch`/`minor`/`major`/`none`).
  - **Sinkronisasi Versi:** `versionCode` otomatis dihitung dari `max(lokal, Play Console --max-code) + 1`, sedangkan `version/name` mengikuti pola patch **`1`–`99`** (`1.0.1`–`1.0.99`) dan di-commit balik ke `main` secara conflict-free dengan `[skip ci]`.
  - **Keystore & Secret:** Keystore rilis (`~/.gasingnusantara-keys/gasing-release.keystore` & GitHub Secret `ANDROID_KEYSTORE_BASE64`) dan `PLAY_STORE_SERVICE_ACCOUNT_JSON` tidak pernah di-commit ke repositori.
- **Keamanan `Engine.time_scale` & Audio:** Selalu pulihkan `Engine.time_scale = 1.0` dan `SfxManager.stop_spin_hum()` di `_exit_tree()` dan saat ronde selesai.

---

## 5. Rencana Pengembangan Berikutnya
- **Fase 2 — Sistem Hybrid DLC OTA (`v1.3.4+`, detail lengkap di [`DLC_TODO.md`](DLC_TODO.md)):**
  - Tambah folder modular `modules/dlc/` (`DlcConfig`, `DlcStorage`, `DlcDownloader`, `DlcManager` Autoload, `DlcCatalogMerger`) yang terhubung ke manifest multi-game `/api/dlc?game=gasing` + CDN Google Drive (`https://dev.bungtemin.net/api/drive/<FILE_ID>`).
  - Manfaatkan jalur `GLTFDocument` runtime di `GasingCatalog.load_glb_scene()` untuk memuat model Sculta `.glb`, JSON Stage/Gasing/Part, BGM `.ogg`, live balance `config`, dan paket `.pck` langsung dari `user://dlc/` dengan verifikasi SHA-256 & dukungan 100% offline.
  - Tambah UI **`📦 PUSAT DLC`** (`modules/ui/DlcHubModal.gd`) di Lobi, validator `tools/validate_dlc.py`, serta `permissions/internet=true` di `export_presets.cfg`.
  - Pahat paket perdana via **Sculta MCP** (*Gasing Dayak*, *Gasing Barong*, *Pura Uluwatu Bali*, *Festival Lampion Malam*), animasi gulungan tali 3D saat menahan *Lecut*, dan plugin *Achievement / Lencana* via `GameEvents`.
- **Fase 3 (Mabar & Kompetitif):**
  - Mode *Pass & Play* 2 Pemain (`modules/match/PassPlayHandler.gd`) / LAN multiplayer.
  - Papan peringkat rekor *Adu Uri* & *Tangkis Sempurna*.
