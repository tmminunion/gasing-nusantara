# PLAN — Gasing Nusantara 3D

Panduan arsitektur **modular kolaboratif**, desain mekanik **Skill Combat (Serang, Bertahan/Tangkis Sempurna, Jurus)**, **pipeline pemodelan 3D dengan Sculta**, dan roadmap pengembangan **Gasing Nusantara** (`id.nufat.gasingnusantara`) di **Godot 4.5 (`GL Compatibility`, 1280×720 Landscape 16:9+)**.

---

## 1. Visi & Identitas Permainan (`v1.3.1`)
- **Genre:** Simulasi & Aksi Tradisional **Gasing Nusantara 3D** berbasis **Skill Kontrol & Fisika Nyata** — bukan semata-mata stat gasing mahal, melainkan timing **⚡ SERANG**, **🛡️ BERTAHAN (Tangkis Sempurna / Perfect Parry)**, dan **🔥 JURUS PAMUNGKAS**!
- **Semua Terbuka Gratis (Tanpa VP / Tanpa Koin):** Seluruh **11 Gasing Nusantara 3D Sculta**, 3 Paku, 3 Tali, & 5 Map Gelanggang langsung bisa dipakai dari Lobi Carousel ala *3D Ludo* & Bengkel 3D!
- **Orientasi & Kontrol BESAR (Tombol Bulat Kaca 3D Transparan):**
  - **Kiri Bawah:** **Virtual Joystick Kaca 3D BESAR (`r=88px`)** (`BIDIK` saat lempar → `MIRING` saat duel).
  - **Kanan Ujung (Full-Height):** **Tabung Bar Kekuatan / RPM Full-Height (`w=56px`)** dengan **★ Zona Emas** saat lempar & **penanda merah (`◀`) RPM Lawan** saat duel!
  - **Klaster 3 Tombol Bulat Kaca 3D BESAR (Kanan Bawah):**
    1. **Tombol Utama (`r=74px`):** `🌀 LECUT!` → **`⚡ SERANG`** (menyala emas **`⚡ KRITIS!`** saat jarak dekat/meluncur lereng!).
    2. **Tombol Bertahan (`r=58px`):** `↶ KURVA` → **`🛡️ BERTAHAN`** (Perisai Kubah 3D Biru-Toska + jendela `0.42 dtk` **⚡ TANGKIS SEMPURNA** yang membalikkan serangan lawan, memulihkan `+145 RPM`, & mengisi `+42%` Jurus!).
    3. **Tombol Jurus (`r=56px`):** `🎯 TENGAH` → **`🔥 JURUS`** (cincin progress 0–100%, melepaskan jurus khas tiap gasing!).
  - **Tombol Kanan Atas (`r=30px`):** `⏩ 2×` & `✕ KELUAR`.
- **Aturan Main Realistis:**
  - **Adu Lempar Bareng (`4.5 detik`):** Telat lempar = penalti skor `+1` lawan.
  - **Arena Mangkok Kerucut Tertutup (`y(r) = 0.085·r + 0.025·r²`):** Dinding kayu adalah bumper pantul penuh (**TIDAK ada kalah Ring-Out!**). Kedua gasing beradu bebas **6–15+ kali** sampai **yang berhenti / tumbang duluan dinyatakan kalah!**

---

## 2. Arsitektur Modular Kolaboratif (`data/` + `modules/`)
Proyek dipisah per domain fitur agar beberapa kontributor / AI agent bisa bekerja paralel tanpa konflik (lihat detail pembagian kerja di [CONTRIBUTING.md](CONTRIBUTING.md)):

```
gasing-nusantara/
├── data/                         # Data JSON eksternal (edit balancing/gasing tanpa sentuh GDScript!)
│   ├── gasings.json              # 11 Gasing Nusantara Sculta (stats, jurus_name, glb)
│   ├── parts.json                # 3 Paku/Paksi & 3 Tali Lilitan
│   ├── stages.json               # 5 Map Gelanggang Daerah Nusantara
│   └── combat_balance.json       # Tuning cooldown, parry window, damage Serang/Bertahan/Jurus
├── modules/
│   ├── catalog/GasingCatalog.gd  # Autoload: JSON loader + dual-mode .glb cache
│   ├── persistence/SaveData.gd   # Autoload: simpan rekor (menang, tangkis, adu uri, loadout)
│   ├── audio/                    # Autoload: SfxManager (Spin Hum, Parry Clang, Jurus, Wall Bounce) & BgmManager
│   ├── physics/                  # ConeSurface, GasingBody (giroskop, micro-hop, perisai/telegraph 3D), TargetBambu
│   ├── combat/                   # CombatConfig, SkillSystem, ClashResolver (Newtonian + Skill Matrix), AiBrain (telegraph!)
│   ├── world/                    # ArenaWorld (auto-zoom camera, stage themes), ArenaVfx (parry/jurus/wood chips)
│   ├── ui/                       # UiTheme, GasingHudControls (tombol besar kaca 3D), MatchHudOverlay, BengkelOverlay
│   └── match/MatchController.gd  # Orkestrator pertandingan tipis yang merangkai semua modul
├── scenes/Main.tscn + scripts/Main.gd  # Entrypoint Lobi 3D Ludo-style Carousel
└── tools/check_gd.py             # Validator otomatis GDScript (`scripts/` + `modules/`) & `data/*.json` + `.glb`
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
- **Aturan Versi Patch & CI/CD:** Update patch berikutnya memakai inkremen digit patch **`1`–`99`** (pola `1.0.1`–`1.0.99` / `X.Y.1`–`X.Y.99`) di `project.godot`, sementara `versionCode` tetap auto-increment (`100 + github.run_number`) agar APK Android bisa langsung ditimpa tanpa uninstall.
- **Keamanan `Engine.time_scale` & Audio:** Selalu pulihkan `Engine.time_scale = 1.0` dan `SfxManager.stop_spin_hum()` di `_exit_tree()` dan saat ronde selesai.

---

## 5. Rencana Pengembangan Berikutnya
- **Fase 2 (Ekspansi Paralel Tim):**
  - Pahat model **Paku / Paksi modular** & **Gasing Baru** (`gasing_dayak.glb`, `gasing_barong.glb`) via **Sculta MCP** → cukup tambah entri di `data/gasings.json`!
  - Tambah **Efek Jurus Unik per Gaya** (`balanced`, `heavy`, `speed`, `stamina`, `defense`, `legend`) di `modules/combat/SkillSystem.gd`.
  - Tambah animasi gulungan tali 3D saat menahan *Lecut* di `modules/world/`.
- **Fase 3 (Mabar & Kompetitif):**
  - Mode *Pass & Play* 2 Pemain di 1 perangkat / LAN multiplayer.
  - Papan peringkat rekor *Adu Uri* & *Tangkis Sempurna*.
