# PLAN — Gasing Nusantara 3D

Panduan arsitektur **modular penuh (`v1.3.2`)**, desain mekanik **Skill Combat (Serang, Bertahan/Tangkis Sempurna, 6 Gaya Jurus)**, **pipeline pemodelan 3D dengan Sculta**, dan roadmap pengembangan **Gasing Nusantara** (`id.nufat.gasingnusantara`) di **Godot 4.5 (`GL Compatibility`, 1280×720 Landscape 16:9+)**.

---

## 1. Visi & Identitas Permainan (`v1.3.2`)
- **Genre:** Simulasi & Aksi Tradisional **Gasing Nusantara 3D** berbasis **Skill Kontrol & Fisika Nyata** — timing **⚡ SERANG / KRITIS**, **🛡️ BERTAHAN (Tangkis Sempurna / Perfect Parry)**, dan **🔥 JURUS PAMUNGKAS** unik per gaya gasing!
- **Semua Terbuka Gratis (Tanpa VP / Tanpa Koin):** Seluruh **11 Gasing Nusantara 3D Sculta**, 3 Paku, 3 Tali, & 5 Map Gelanggang langsung bisa dipakai dari Lobi Carousel ala *3D Ludo* & Bengkel 3D!
- **Orientasi & Kontrol BESAR (Tombol Bulat Kaca 3D Transparan):**
  - **Kiri Bawah:** **Virtual Joystick Kaca 3D BESAR (`r=88px`)** (`BIDIK` saat lempar → `MIRING` saat duel).
  - **Kanan Ujung (Full-Height):** **Tabung Bar Kekuatan / RPM Full-Height (`w=56px`)** dengan **★ Zona Emas** saat lempar & **penanda merah (`◀`) RPM Lawan** saat duel!
  - **Klaster 3 Tombol Bulat Kaca 3D BESAR (Kanan Bawah):**
    1. **Tombol Utama (`r=74px`):** `🌀 LECUT!` → **`⚡ SERANG`** (menyala emas **`⚡ KRITIS!`** saat jarak dekat/meluncur lereng!).
    2. **Tombol Bertahan (`r=58px`):** `↶ KURVA` → **`🛡️ BERTAHAN`** (Perisai Kubah 3D Biru-Toska + jendela `0.42 dtk` **⚡ TANGKIS SEMPURNA** yang membalikkan serangan lawan, memulihkan `+145 RPM`, & mengisi `+42%` Jurus!).
    3. **Tombol Jurus (`r=56px`):** `🎯 TENGAH` → **`🔥 JURUS`** (cincin progress 0–100%, 6 gaya jurus berbeda: `balanced`, `heavy`, `speed`, `stamina`, `defense`, `legend`!).
  - **Tombol Kanan Atas (`r=30px`):** `⏩ 2×` & `✕ KELUAR`.
- **Aturan Main Realistis:**
  - **Adu Lempar Bareng (`4.5 detik`):** Telat lempar = penalti skor `+1` lawan.
  - **Arena Mangkok Kerucut Tertutup (`y(r) = 0.085·r + 0.025·r²`):** Dinding kayu adalah bumper pantul penuh (**TIDAK ada kalah Ring-Out!**). Kedua gasing beradu bebas **6–15+ kali** sampai **yang berhenti / tumbang duluan dinyatakan kalah!**

---

## 2. Arsitektur Modular Penuh (`data/` + `modules/` + `GameEvents` Event Bus)
Seluruh monolit besar telah dipecah ke modul ber-tanggung-jawab tunggal (**semua file ≤ 450 baris!**) agar kerja tim paralel benar-benar bebas konflik (detail pembagian peran ada di [CONTRIBUTING.md](CONTRIBUTING.md)):

```
gasing-nusantara/
├── data/                                # 5 file Data JSON eksternal (tuning tanpa ubah GDScript!)
│   ├── gasings.json                     # 11 Gasing Nusantara Sculta (stats, jurus_name, jurus_style, glb)
│   ├── parts.json                       # 3 Paku/Paksi & 3 Tali Lilitan
│   ├── stages.json                      # 5 Map Gelanggang Daerah Nusantara
│   ├── combat_balance.json              # Parameter Serang, Bertahan, Parry, Jurus, & Cooldown
│   └── physics_config.json              # Parameter fisika kerucut, friksi RPM, oleng, pantulan, & micro-hop
├── modules/
│   ├── core/GameEvents.gd               # Autoload: Event Bus Global (sinyal longgar antar-modul)
│   ├── catalog/GasingCatalog.gd         # Autoload: JSON loader + dual-mode Sculta .glb cache
│   ├── persistence/SaveData.gd          # Autoload: simpan rekor (menang, tangkis, adu uri, loadout)
│   ├── audio/                           # Autoload: SfxManager & BgmManager
│   ├── physics/                         # ConeSurface, PhysicsConfig, GasingBody (fisika), GasingVisuals (3D/aura/perisai), TargetBambu
│   ├── combat/                          # CombatConfig, SkillSystem (6 jurus_style), ClashResolver, AiBrain
│   ├── world/                           # ArenaWorld (auto-zoom camera, stage themes), ArenaVfx
│   ├── ui/                              # UiTheme, LobbyOverlay, BengkelOverlay, ResultModal, MatchHudOverlay,
│   │                                    # GasingHudControls (input multi-touch) & GlassHudRenderer (renderer 2D murni)
│   └── match/                           # MatchController (orkestrator tipis), LaunchPhaseHandler, DuelPhaseHandler,
│                                        # PracticeModeHandler, MatchHudSync, & MatchSummaryBuilder
├── scenes/Main.tscn + scripts/Main.gd   # Router aplikasi tipis (~145 baris)
└── tools/check_gd.py                    # Validator sintaks GDScript, duplikat class_name, batas <=450 baris, & JSON/.glb
```

---

## 3. Standar & Pipeline Pemodelan 3D dengan Sculta (Wajib)
**Seluruh aset 3D di `assets/models/` wajib dipahat secara parametrik menggunakan Sculta MCP (`sculta` server: `tx`, `eval`, `inspect`, `export`) — tanpa aset pihak ketiga.**

1. **Reset & Strict:** `tx(action="reset")` → `eval(strict=true, scene=true)` (`WT=ok NM=0`).
2. **Sumbu & Pivot:** Z-up di Sculta otomatis menjadi Y-up di `.glb` Godot. Ujung bawah `paku` gasing wajib di `z = 0.0`, dilengkapi ornamen radial agar RPM terlihat jelas.
3. **Katalog 15 Aset Sculta Saat Ini (`assets/models/`):**
   - **11 Gasing Nusantara:** `gasing_panggal.glb`, `gasing_panggal_bambu.glb`, `gasing_panggal_maung.glb`, `gasing_panggal_keraton.glb`, `gasing_panggal_baja.glb`, `gasing_panggal_merapi.glb`, `gasing_panggal_jade.glb`, `gasing_jantung.glb`, `gasing_piring.glb`, `gasing_berembang.glb`, `gasing_pusaka.glb`.
   - **4 Gelanggang & Prop:** `arena_gelanggang.glb` (mangkok kerucut cekung), `prop_candi_gate.glb`, `prop_pendopo_pillar.glb`, `prop_target_bambu.glb`.

---

## 4. Kontrak Antar-Komponen
- **Koordinat Arena:** `ConeSurface.bowl_y(r) = 0.085*r + 0.025*r^2` (pusat `r=0`, dinding bumper kayu `r=5.34`, tanpa Ring-Out).
- **Ekspor Android (`export_presets.cfg`):** Wajib memuat `include_filter="assets/*, assets/models/*, data/*, *.json"` agar seluruh JSON data terbungkus di APK.
- **Aturan Versi Patch & CI/CD:** Update patch memakai inkremen digit patch **`1`–`99`** (`1.3.1`–`1.3.99` / pola `X.Y.1`–`X.Y.99`) di `project.godot`, sementara `versionCode` tetap auto-increment (`100 + github.run_number`) agar APK Android bisa langsung ditimpa tanpa uninstall.
- **Keamanan `Engine.time_scale` & Audio:** Selalu pulihkan `Engine.time_scale = 1.0` dan `SfxManager.stop_spin_hum()` di `_exit_tree()` dan saat ronde selesai.

---

## 5. Rencana Pengembangan Berikutnya
- **Fase 2 (Ekspansi Paralel Tim):**
  - Pahat model **Paku / Paksi modular** & **Gasing Baru** (`gasing_dayak.glb`, `gasing_barong.glb`) via **Sculta MCP** → cukup tambah entri di `data/gasings.json`!
  - Tambah animasi gulungan tali 3D saat menahan *Lecut* di `modules/world/`.
  - Tambah modul plugin *Tutorial 1-Slide* & *Achievement* cukup dengan berlangganan ke `GameEvents`!
- **Fase 3 (Mabar & Kompetitif):**
  - Mode *Pass & Play* 2 Pemain di 1 perangkat / LAN multiplayer (cukup tambah `modules/match/PassPlayHandler.gd`).
  - Papan peringkat rekor *Adu Uri* & *Tangkis Sempurna*.
