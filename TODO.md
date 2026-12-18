# TODO — Gasing Nusantara 3D

**Status Versi:** `v1.2.0` — Fisika Gasing Realistis Multi-Clash (6–15+ Benturan Bebas), Hapus Kalah Ring-Out (Berhenti Duluan = Kalah!), Continuous Spin Hum, Micro-Hop 3D, Pantulan Dinding Kayu, & Marker RPM Lawan!
**Mesin Aset 3D:** **Sculta MCP** (seluruh model `.glb` di `assets/models/` + studio preview 4-view di `assets/previews/`).

## Fase 1.6 — Fisika Gasing Nyata Multi-Clash & Aturan Berhenti Duluan (`v1.2.0`)
- [x] Hapus kekalahan instan Ring-Out — ubah dinding bibir kayu mangkok (`r = 5.34`) menjadi **bumper pantul elastis penuh** dengan *spin-wall deflection*, serpihan kayu, & *micro-hop* 3D agar gasing kembali turun beradu berkali-kali
- [x] Kalibrasi ulang fisika tumbukan ke **Newtonian Restitution + Spin-Rim Ricochet** & damage RPM bertahap (`~100–260 RPM/bentrok`) sehingga duel berlangsung **6–15+ benturan bebas alami** hingga salah satu **berhenti duluan** (+ deteksi *Photo-Finish*)
- [x] Tambahkan **Fase Sekarat (*Death Wobble / Rim-Chatter*)**: gasing oleng melebar, pinggir kayu menyeret tanah liat dengan suara klotok-klotok & kepulan debu sebelum akhirnya rebah berhenti
- [x] Tambahkan **Continuous Spin Hum** prosedural 16-bit loop di `SfxManager.gd` (pitch & volume mengikuti RPM real-time) + SFX pantulan dinding kayu (`play_wall_bounce`) & klotok-klotok (`play_rim_chatter`)
- [x] Tingkatkan kamera `ACTION` dinamis (auto-zoom mendekat saat bentrok jarak dekat / sekarat), partikel memantul mengikuti permukaan kerucut `bowl_y(r)`, counter bentrok live per ronde, & **marker merah RPM Lawan** pada Full-Height Bar Kanan
- [x] Rapikan `.gitignore` (`gdtoolkit/`) & perbarui dokumentasi `PLAN.md`, `TODO.md`, `README.md`

## Fase 1.5 — Arena Mangkok Kerucut, Lempar Bareng & UI Kaca 3D Transparan (`v1.1.0`)
- [x] Pahat ulang `arena_gelanggang.glb` v2 via **Sculta MCP** menjadi **Arena Mangkok Kerucut Cekung** (`z(r) = 0.085·r + 0.025·r²`) dengan pusat bentrok emas & 3 cincin kedalaman
- [x] Sinkronkan fisika kerucut (`GasingBody.bowl_y` & `bowl_slope`), gravitasi lereng menuju tengah, raycast mangkok cekung (`ArenaWorld.screen_to_arena_xz`), & pantulan bentrok beruntun
- [x] Rombak gameplay ke **Adu Lempar Bareng Berbatas Waktu (`4.5 detik`)** + bergantian peran (**⚔️ Penyerang** vs **🛡️ Penahan**) + **Penalti Skor +1** untuk pihak yang telat melempar
- [x] Tambahkan kontrol duel aktif di mangkok: **Lean Steer** (Joystick kiri), **⚡ SERBU PANGKAH** (dash serang), & **🛡️ IMBANG** (anti-oleng)
- [x] Bangun `scripts/ui/GasingHudControls.gd`: **Bar Kekuatan Full-Height** vertikal di sisi kanan layar + **Tombol Bulat Kaca 3D Transparan** & **Virtual Joystick Kaca 3D** (gaya *The Cup Tip / 3D Ludo*), responsif 16:9 hingga 20:9 Android

## Fase 1 — Fondasi, Aset 3D Sculta, Gameplay Inti & CI/CD Android (`v1.0.0` b101)
- [x] Pahat 5 model Gasing Nusantara autentik (`.glb` + preview 4-view `.png`) dengan **Sculta MCP**:
  - [x] `gasing_panggal.glb` (Jawa & Sunda — `revolve` + sabuk jati + 6 pin kuningan radial)
  - [x] `gasing_jantung.glb` (Melayu Riau — simpai timah berat + 12 paku keling kuningan)
  - [x] `gasing_piring.glb` (Kepri & Natuna — cakram lebar `r=0.63` + cincin kuningan + 8 jari kipas)
  - [x] `gasing_berembang.glb` (Lombok Sasak — kayu ulin bertingkat + cincin perunggu ganda + pita tenun merah)
  - [x] `gasing_pusaka.glb` (Pusaka Surya Majapahit — kayu eboni + `gear(16)` ring surya emas + mahkota emas)
- [x] Pahat 4 aset 3D gelanggang & prop Nusantara dengan **Sculta MCP**:
  - [x] `arena_gelanggang.glb` (tanah liat datar `y=0`, kapur kuning & putih, bingkai kayu-rotan, 8 lentera batu)
  - [x] `prop_candi_gate.glb` (Gapura Candi Bentar)
  - [x] `prop_pendopo_pillar.glb` (Tiang Soko Guru Pendopo)
  - [x] `prop_target_bambu.glb` (Target Bambu Latihan Pangkah)
- [x] Generate ikon aplikasi `assets/icon_512.png` dan `assets/boot_splash.png` dari render studio Sculta
- [x] Buat konfigurasi Godot 4.5 (`GL Compatibility`, `1280×720`, `orientation=4`) & Autoload (`GasingCatalog`, `SaveData`, `SfxManager`, `BgmManager`)
- [x] Implementasi fisika giroskopik & pangkah realistis (`GasingBody.gd`, `ArenaVfx.gd`, `TargetBambu.gd`)
- [x] Implementasi dunia 3D dinamis & kamera sinematik 5 tema daerah Nusantara (`ArenaWorld.gd`)
- [x] Implementasi 3 mode permainan penuh (`MatchController.gd`): Pangkah Tradisional Bo3, Adu Uri, & Latihan Pangkah
- [x] Implementasi Lobi 16:9, Bengkel Gasing 3D real-time (`BengkelOverlay.gd`), & audio prosedural Nusantara (`SfxManager.gd`, `BgmManager.gd`)
- [x] Verifikasi seluruh 12 file GDScript lolos parsing `gdtoolkit` & import Godot 4.5.2 tanpa error
- [x] Siapkan `export_presets.cfg` Android (`id.nufat.gasingnusantara`, `arm64-v8a`), persistent keystore (`~/.gasingnusantara-keys/debug.keystore`), & `.github/workflows/build-apk.yml`
- [x] Buat repo publik `tmminunion/gasing-nusantara`, set secret (`ANDROID_DEBUG_KEYSTORE_B64`, `TELEGRAM_BOT_TOKEN`, `TELEGRAM_CHAT_ID`), rilis APK `v1.0.0` (b101) & kirim otomatis ke Telegram

## Fase 2 — Ekspansi Aset 3D Sculta, Audio Dinamis & Polish Android
- [x] Uji langsung APK `v1.0.0` / `v1.1.0` di perangkat Android & iterasi fisika ke `v1.2.0`
- [ ] Pahat 3 Gasing Nusantara baru dengan **Sculta MCP** (`gasing_dayak.glb`, `gasing_bambu.glb`, `gasing_barong.glb`) + daftarkan ke `GasingCatalog.gd`
- [ ] Pahat 3 model **Paku / Paksi modular** via **Sculta MCP** agar pergantian paku di Bengkel langsung mengubah bentuk ujung paku 3D
- [ ] Pahat prop latar kampung & gulungan tali 3D via **Sculta MCP** (`prop_tali_gulung.glb`, `prop_bangku_bambu.glb`, `prop_atap_joglo.glb`)
- [x] Tambahkan *Spin Hum* (suara dengung gasing real-time menyesuaikan pitch & volume dengan RPM)
- [ ] Tambahkan animasi tali melilit 3D di dekat kamera saat menahan *Tarik Tali*

## Fase 3 — Mabar & Kompetitif
- [ ] Tambahkan mode *Pass & Play* (Mabar 2 Pemain lokal di 1 perangkat — bergantian Pasang & Pemangkah)
- [ ] Tambahkan papan peringkat rekor *Adu Uri* & paket koleksi Gasing Sculta tambahan
