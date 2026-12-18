# TODO — Gasing Nusantara 3D

**Status Versi:** `v1.0.0` (`build 101`) — Public GitHub `tmminunion/gasing-nusantara` • Android APK 28.0 MB terbit & terkirim via Telegram!

## Fase 1 — Fondasi, Aset 3D Sculta, Gameplay Inti & CI/CD Android (`v1.0.0` b101)
- [x] Pahat 5 model Gasing Nusantara autentik (`.glb` + preview 4-view `.png`) via Sculta MCP:
  - [x] `gasing_panggal.glb` (Jawa & Sunda)
  - [x] `gasing_jantung.glb` (Melayu Riau — simpai timah + 12 paku keling)
  - [x] `gasing_piring.glb` (Kepri & Natuna — cakram lebar + cincin kuningan)
  - [x] `gasing_berembang.glb` (Lombok Sasak — kayu ulin bertingkat + cincin perunggu ganda)
  - [x] `gasing_pusaka.glb` (Pusaka Surya Majapahit — kayu eboni + ring surya 16-gigi emas)
- [x] Pahat aset 3D lingkungan gelanggang Nusantara via Sculta MCP:
  - [x] `arena_gelanggang.glb` (tanah liat, kapur kuning & putih, bingkai kayu-rotan, 8 lentera batu)
  - [x] `prop_candi_gate.glb` (Gapura Candi Bentar)
  - [x] `prop_pendopo_pillar.glb` (Tiang Soko Guru Pendopo)
  - [x] `prop_target_bambu.glb` (Target Bambu Latihan Pangkah)
- [x] Generate ikon aplikasi `assets/icon_512.png` dan `assets/boot_splash.png`
- [x] Buat konfigurasi Godot 4.5 (`GL Compatibility`, `1280×720`, `orientation=4`) & Autoload (`GasingCatalog`, `SaveData`, `SfxManager`, `BgmManager`)
- [x] Implementasi fisika giroskopik & pangkah realistis (`GasingBody.gd`, `ArenaVfx.gd`, `TargetBambu.gd`)
- [x] Implementasi dunia 3D dinamis & kamera sinematik 5 tema daerah Nusantara (`ArenaWorld.gd`)
- [x] Implementasi 3 mode permainan penuh (`MatchController.gd`): Pangkah Tradisional Bo3, Adu Uri, & Latihan Pangkah
- [x] Implementasi Lobi 16:9, Bengkel Gasing 3D real-time (`BengkelOverlay.gd`), & audio prosedural Nusantara (`SfxManager.gd`, `BgmManager.gd`)
- [x] Verifikasi seluruh 12 file GDScript lolos parsing `gdtoolkit` & import Godot 4.5.2 tanpa error
- [x] Siapkan `export_presets.cfg` Android (`id.nufat.gasingnusantara`, `arm64-v8a`), persistent keystore (`~/.gasingnusantara-keys/debug.keystore`), & `.github/workflows/build-apk.yml`
- [x] Buat repo publik `tmminunion/gasing-nusantara`, set secret (`ANDROID_DEBUG_KEYSTORE_B64`, `TELEGRAM_BOT_TOKEN`, `TELEGRAM_CHAT_ID`), rilis APK `v1.0.0` (b101) & kirim otomatis ke Telegram

## Fase 2 — Polish Visual, Audio Dinamis & Gameplay Lanjutan
- [ ] Uji langsung APK `v1.0.0` di perangkat Android untuk kalibrasi sensitivitas drag & ukuran font Landscape
- [ ] Tambahkan *Spin Hum* (suara dengung gasing real-time menyesuaikan pitch & volume dengan RPM)
- [ ] Tambahkan animasi tangan/tali melilit 3D di dekat kamera saat menahan *Tarik Tali*
- [ ] Tambahkan mode *Pass & Play* (Mabar 2 Pemain lokal di 1 perangkat)
