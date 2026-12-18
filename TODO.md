# TODO — Gasing Nusantara 3D

**Status Versi:** `v1.3.1` — Hotfix Lobi 3D (Carousel Map, Pilihan Mode, & Tombol **`▶ MAIN SEKARANG`** kembali tampil penuh & lega di bagian bawah layar, kamera showcase 3D diangkat pas di ruang terbuka tengah!).
**Aturan Versi Patch Berikutnya:** Gunakan format patch **`1`–`99`** (`1.3.1`–`1.3.99`, atau `1.0.1`–`1.0.99`) untuk setiap update patch berikutnya (bukan loncat minor version).
**Mesin Aset 3D:** **Sculta MCP** (15 aset `.glb` di `assets/models/` + studio preview di `assets/previews/`).

## Fase 1.7.1 — Hotfix Tata Letak Lobi 3D (`v1.3.1`)
- [x] Perbaiki anchor `bot_holder` di `scripts/Main.gd` (sebelumnya `PRESET_BOTTOM_WIDE` saat kosong membuat Carousel Map, Pilihan Mode, & Tombol `MAIN SEKARANG` melorot keluar bawah layar `y > 720`!)
- [x] Atur ulang tinggi kartu Map Carousel & bingkai kamera `CamMode.LOBBY` di `ArenaWorld.gd` agar Gasing 3D berputar tepat di ruang terbuka tengah atas tanpa tertutup kartu map

## Fase 1.7 — Arsitektur Modular Tim + Skill Combat + Tombol Besar (`v1.3.0`)
- [x] Pecah proyek menjadi arsitektur modular kolaboratif: `data/*.json` + 8 modul fitur di `modules/` (`catalog`, `persistence`, `audio`, `physics`, `combat`, `world`, `ui`, `match`)
- [x] Integrasikan seluruh 11 model Gasing Sculta (termasuk 6 Panggal baru dari `978a7b2`), unlock-all tanpa VP/koin, & Lobi Carousel ala 3D Ludo ke `data/gasings.json` & `SaveData.gd`
- [x] Bangun sistem skill tempur modular (`modules/combat/`: `CombatConfig`, `SkillSystem`, `ClashResolver`, `AiBrain`):
  - [x] **⚡ SERANG** + bonus **⚡ KRITIS!** (timing jarak dekat / meluncur dari lereng atas)
  - [x] **🛡️ BERTAHAN** dengan **Perisai Kubah 3D Biru-Toska** & jendela **⚡ TANGKIS SEMPURNA (Perfect Parry)** yang membalikkan serangan lawan, memulihkan `+145 RPM`, & mengisi `+42%` Gauge Jurus
  - [x] **🔥 JURUS PAMUNGKAS** unik untuk tiap 11 gasing Nusantara saat Gauge 100%
  - [x] **AI Telegraph** (cincin merah berdenyut + desing peringatan `0.56 dtk` sebelum lawan menyerang agar pemain bisa menangkis dengan skill!)
- [x] Perbesar seluruh tombol kaca 3D transparan (`GasingHudControls.gd`: `primary r=74px`, `sec1 r=58px`, `sec2 r=56px`, `2× & ✕ r=30px`, `joystick r=88px`, `power bar w=56px`) + pisahkan HUD atas ke `MatchHudOverlay.gd`
- [x] Tambahkan SFX skill (`play_guard_up`, `play_parry_clang`, `play_telegraph_warn`, `play_jurus_burst`) & VFX (`spawn_parry_burst`, `spawn_jurus_burst`)
- [x] Upgrade `tools/check_gd.py` untuk validasi GDScript (`scripts/` + `modules/`) + validasi JSON & keberadaan `.glb`, serta tulis `CONTRIBUTING.md`

## Fase 1.6 — Fisika Gasing Nyata Multi-Clash & Aturan Berhenti Duluan (`v1.2.0`)
- [x] Hapus kekalahan instan Ring-Out — dinding bibir kayu mangkok (`r=5.34`) menjadi bumper pantul elastis penuh
- [x] Kalibrasi tumbukan **Newtonian Restitution + Spin-Rim Ricochet** & micro-hop 3D untuk 6–15+ benturan bebas alami hingga salah satu berhenti duluan (+ *Photo-Finish*)
- [x] Tambahkan **Fase Sekarat (*Death Wobble / Rim-Chatter*)** + **Continuous Spin Hum** real-time + kamera auto-zoom + marker merah RPM lawan

## Fase 1.5 — Arena Mangkok Kerucut, Lempar Bareng & UI Kaca 3D (`v1.1.0`)
- [x] Pahat ulang `arena_gelanggang.glb` v2 via **Sculta MCP** menjadi Arena Mangkok Kerucut Cekung (`z(r) = 0.085·r + 0.025·r²`)
- [x] Adu Lempar Bareng 4.5 dtk (penalti skor +1 jika telat) + Full-Height Right Power Bar + Tombol Bulat Kaca 3D Transparan

## Fase 1 — Fondasi, Aset 3D Sculta & CI/CD Android (`v1.0.0`)
- [x] Pahat 5 model Gasing awal + 4 aset Gelanggang & Prop Nusantara via **Sculta MCP** (+ 6 Panggal baru total 11 Gasing!)
- [x] Setup Godot 4.5 (`GL Compatibility`), persistent keystore, GitHub Actions CI/CD, GitHub Release, & Telegram delivery

## Fase 2 — Kerja Paralel Tim (Siap Dikerjakan Bareng!)
- [ ] **[Tim Combat]** Bedakan efek khusus Jurus per `jurus_style` (`balanced`, `heavy`, `speed`, `stamina`, `defense`, `legend`) di `modules/combat/SkillSystem.gd`
- [ ] **[Tim 3D Sculta]** Pahat model **Paku / Paksi modular** & gasing baru (`gasing_dayak.glb`, `gasing_barong.glb`) via **Sculta MCP** lalu daftarkan ke `data/gasings.json`
- [ ] **[Tim World/VFX]** Pahat prop latar tambahan (`prop_tali_gulung.glb`, `prop_bangku_bambu.glb`, `prop_atap_joglo.glb`) & animasi gulungan tali 3D saat menahan *Lecut*
- [ ] **[Tim UI]** Tambah layar tutorial interaktif singkat (1 slide) untuk *Tangkis Sempurna* & *Jurus*

## Fase 3 — Mabar & Kompetitif
- [ ] Mode *Pass & Play* 2 Pemain di 1 perangkat / LAN
- [ ] Papan peringkat rekor *Adu Uri* & *Tangkis Sempurna*
