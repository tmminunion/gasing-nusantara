# PLAN — Gasing Nusantara 3D

Panduan arsitektur, desain mekanik, **pipeline pemodelan 3D dengan Sculta**, dan roadmap pengembangan **Gasing Nusantara** (`id.nufat.gasingnusantara`) di **Godot 4.5 (`GL Compatibility`, 1280×720 Landscape 16:9)**.

---

## 1. Visi & Identitas Permainan
- **Genre:** Simulasi & Aksi Tradisional **Gasing Pangkah & Adu Uri 3D** khas Nusantara.
- **Orientasi & Kontrol:** **Landscape 16:9+ (`1280×720` expand responsif 20:9, `orientation=4`)** dengan UI **Tombol Bulat Kaca 3D Transparan** (gaya *The Cup Tip / 3D Ludo* di `scripts/ui/GasingHudControls.gd`) + **Bar Kekuatan Full-Height** di sisi kanan layar:
  - **Kiri Bawah:** **Virtual Joystick Kaca 3D Transparan** (geser reticle saat Lempar Bareng, atau *lean-steer* gasing di lereng kerucut saat Duel!) + sentuh langsung arena.
  - **Kanan (Full-Height):** **Tabung Bar Kekuatan Vertikal Full-Height** dengan **★ Zona Emas (*Sweet-Spot*)** (berubah menjadi pilar RPM real-time saat duel!).
  - **Klaster Tombol Bulat Kaca 3D Transparan (Kanan):** Tombol utama besar (**LECUT!** → berubah jadi **⚡ SERBU PANGKAH!** saat duel), **KURVA / 🛡️ IMBANG**, **TENGAH / ⏩ 2×**, & **✕ KELUAR**.
- **Aturan Main `v1.2.0` — Adu Bebas Multi-Clash Mangkok Kerucut (Berhenti Duluan = Kalah!):**
  - **Arena Mangkok Kerucut Tertutup (`y(r) = 0.085·r + 0.025·r²`):** Gravitasi lereng menarik kedua gasing menukik ke pusat bentrok; dinding bingkai kayu (`r = 5.34`) menjadi **bumper pantul elastis penuh** (TIDAK ada kalah Ring-Out / mental!), sehingga kedua gasing **beradu bebas 6–15+ kali secara alami** (*CLASH → CLIMB / WALL BOUNCE → DIVE → CLASH!*).
  - **Syarat Kalah 100% Nyata:** Bukan yang mental ke pinggir, melainkan **yang gasingnya berhenti berputar / tumbang rebah duluan** (dilengkapi fase *Tidur Lelap → Oleng → Sekarat Klotok-Klotok → Photo-Finish*!).
  - **Adu Lempar Bareng Berbatas Waktu (`4.5 detik`):** Kedua pihak melempar bersamaan dengan bergantian peran **⚔️ PENYERANG (+12% Pangkah)** vs **🛡️ PENAHAN (+12% Stabil)**. Siapa yang **telat melempar melewati batas waktu** langsung terkena **penalti skor (`+1` untuk lawan)**!
  - **Tabung Bar Kanan Full-Height + Marker RPM Lawan:** Saat fase lempar berfungsi sebagai **Bar Kekuatan Lecutan** (`★ Zona Emas`), lalu berubah menjadi **Pilar RPM Real-Time** lengkap dengan **garis penanda merah RPM lawan**!
- **Nuansa Visual:** Kayu jati, nangka, merbau, ulin, eboni, kuningan/perunggu, tanah liat bergaris kapur putih & kuning, tiang **Soko Guru Pendopo**, dan **Gapura Candi Bentar**.

---

## 2. Standar & Pipeline Pemodelan 3D dengan Sculta (Wajib)
**Seluruh aset 3D di proyek ini wajib dipahat secara parametrik menggunakan Sculta MCP (`sculta` server: `tx`, `eval`, `inspect`, `export`) — tanpa aset eksternal pihak ketiga.**

### A. Prinsip Teknis Sculta → Godot 4.5
1. **Reset per Aset:** Selalu panggil `tx(action="reset")` sebelum memahat aset `.glb` baru agar scene tidak tercampur part dari model sebelumnya.
2. **Mode Strict & Multi-Part:** Selalu jalankan `eval` dengan `strict: true` (menjamin `WT=ok NM=0` *watertight*) dan `scene: true` saat ekspor agar seluruh named part beserta material PBR-nya ikut terbawa dalam `.glb`.
3. **Konversi Sumbu Otomatis (Z-up → Y-up):**
   - Di skrip `Sculta-Pipe`, sumbu tegak adalah **`+Z`** (bidang lantai `XY`).
   - Saat diekspor ke `.glb`, Sculta otomatis mengonversi ke standar glTF **`+Y` tegak** (bidang lantai `XZ`) — langsung cocok dengan Godot 4 tanpa perlu rotasi tambahan!
4. **Kontrak Titik Pivot (`z = 0.0` → `y = 0.0`):**
   - **Gasing:** Ujung bawah **paku (`paku`) wajib menyentuh `z = 0.0`**, sumbu simetri di `(0, 0)`, tinggi total `0.85m – 1.28m`, radius maksimum `0.45m – 0.64m`. Dengan begitu `TiltPivot` di Godot dapat oleng & rebah langsung berporos pada ujung paku.
   - **Arena Gelanggang Mangkok Kerucut:** Permukaan cekung mengikuti rumus persis `z(r) = 0.085*r + 0.025*r^2` (pusat bentrok terendah `z = 0.0` di `r = 0`, lingkaran kuning `r = 2.05` di `z = 0.279`, batas Ring-Out `r = 4.80` di `z = 0.984`, bibir bingkai kayu naik ke `z = 1.52`). Rumus ini identik 100% dengan `GasingBody.bowl_y(r)` di Godot!
   - **Prop Lingkungan:** Alas dasar prop wajib bertumpu di `z = 0.0`.
5. **Aksen Radial Wajib pada Gasing (Keterbacaan RPM):**
   - Karena gasing berputar cepat pada sumbu `+Y`, **setiap gasing wajib memiliki ornamen radial asimetris/berpola** (pin kuningan, rusuk perunggu, jari kipas kayu gelap, paku keling simpai, atau gigi surya `gear`) agar kecepatan putaran (*strobe* RPM) dan perlambatan oleng terbaca jelas secara visual.
6. **Ekspor & Verifikasi Studio 4-View:**
   - Ekspor simultan dalam 1 panggilan `eval`:
     - `out: ["assets/models/<nama>.glb", "assets/previews/<nama>.png"]` (`view: "quad"`, `size: 768`, `scene: true`).
   - Inspeksi gambar preview `.png` secara visual sebelum mendaftarkan model ke `scripts/GasingCatalog.gd`.
   - `assets/previews/*` dikecualikan di `export_presets.cfg` agar ukuran APK Android tetap ringan.

### B. Katalog 9 Aset 3D Sculta Saat Ini (`assets/models/`, total ~835 KB)

| File `.glb` | Primitif Utama Sculta | Material PBR & Ciri Khas | Peran Gameplay |
|---|---|---|---|
| `gasing_panggal.glb` | `revolve` + `torus` + 6× `sphere`/`box` radial | Kayu nangka, sabuk jati gelap, 6 pin kuningan, paku baja | **Gasing Panggal** (Jawa & Sunda) — *All-Rounder* |
| `gasing_jantung.glb` | `revolve` + simpai `revolve` + 12× `sphere` keling + 4× `box` | Kayu merbau tua, simpai timah berat, 12 paku keling emas | **Gasing Jantung** (Melayu Riau) — *Pemangkah Berat* |
| `gasing_piring.glb` | `revolve` cakram (`r=0.63`) + `torus` gading + 8× `box` kipas | Kayu jati madu, cincin kuningan luar, paku baja krom runcing | **Gasing Piring Leper** (Kepri & Natuna) — *Raja Adu Uri* |
| `gasing_berembang.glb` | `revolve` bertingkat + 2× `torus` perunggu + `pipe` + 6× `box` | Kayu ulin gelap, cincin perunggu ganda, lilit tenun merah | **Begasing Sasak** (Lombok NTB) — *Anti-Oleng / Defense* |
| `gasing_pusaka.glb` | `revolve` + `gear(16)` surya + 2× `torus` + 8× `box` + mahkota | Kayu eboni kilap, merah keraton, ring surya emas 16-gigi | **Pusaka Surya Majapahit** — *Legendaris* |
| `arena_gelanggang.glb` | `revolve` mangkok kerucut + 3 `torus` kapur + bingkai kayu + 8 lentera | Tanah liat cekung (`z=0.085r+0.025r²`), pusat emas, 3 ring kedalaman | **Gelanggang Mangkok Kerucut Nusantara** |
| `prop_candi_gate.glb` | `union` berundak `box` + `bevel` alas + `cone` puncak emas | Bata merah Majapahit, batu candi, puncak emas | **Gapura Candi Bentar** (landmark latar belakang) |
| `prop_pendopo_pillar.glb` | `revolve` umpak + `cyl` tiang + 2× `torus` + `box` mahkota | Batu umpak, kayu jati tua, cincin kuningan | **Tiang Soko Guru Pendopo** (4 pilar pengapit) |
| `prop_target_bambu.glb` | `revolve` ruas bambu + `pipe` kain merah + `torus` rotan | Bambu hijau, pita kain merah, ikat rotan | **Target Bambu Pangkah** (mode Latihan Pangkah) |

Preview 4-view studio Sculta tersimpan di `assets/previews/*.png`.

---

## 3. Arsitektur & Peta File Utama
- `project.godot`: Konfigurasi Godot 4.5 (`GL Compatibility`, `1280×720`, `orientation=4`), 4 Autoload (`GasingCatalog`, `SaveData`, `SfxManager`, `BgmManager`).
- `scenes/Main.tscn` + `scripts/Main.gd`: Koordinator layar (Lobi 3D interaktif dengan showcase gasing berputar, pemilih 5 Gelanggang Turnamen Nusantara, Bengkel 3D, Pertandingan, & Modal Hasil).
- `scripts/GasingCatalog.gd` *(Autoload)*: Data 5 Gasing, 3 Paku/Paksi, 3 Tali Lilitan, 5 Gelanggang Daerah, kalkulator stat gabungan (`compute_stats`), dan loader `.glb` dual-mode (`ResourceLoader` + fallback `GLTFDocument`).
- `scripts/SaveData.gd` *(Autoload)*: Persistensi `user://gasing_nusantara_save.cfg` (koin, koleksi, loadout, progres turnamen, rekor Adu Uri, skor latihan, audio).
- `scripts/SfxManager.gd` & `scripts/BgmManager.gd` *(Autoload)*: Synthesizer WAV 16-bit prosedural (**Continuous Spin Hum** real-time mengikuti RPM & oleng, whip-snap tali, benturan pangkah kayu-besi, pantulan dinding kayu, klotok-klotok sekarat, gesekan tanah, tumbukan bambu, & loop pentatonis Slendro Nusantara).
- `scripts/arena/GasingBody.gd`: Rig pivot giroskopik (`GasingBody -> TiltPivot -> SpinPivot -> ModelRoot` dengan ujung paku di `y=0`), fisika **Newtonian Restitution + Spin-Rim Ricochet**, *micro-hop* 3D saat bentrok keras, pantulan dinding kayu elastis (tanpa Ring-Out), fase *Tidur Lelap → Oleng → Sekarat Klotok-Klotok → Tumbang*, & *Airborne Dive Pangkah*.
- `scripts/arena/ArenaWorld.gd`: Lingkungan 3D gelanggang, tema langit/matahari/tanah per daerah, kamera dinamis (`LOBBY`, `BENGKEL`, `AIM`, `ACTION` auto-zoom sesuai jarak bentrok, `URI_ORBIT`) + trauma shake + raycast kerucut `screen_to_arena_xz`.
- `scripts/arena/ArenaVfx.gd`: Partikel 3D ringan GL Compatibility yang memantul presisi di permukaan kerucut `bowl_y(r)` (percikan api besi pangkah, serpihan kayu dinding, debu tanah liat, gelombang kejut, tali lecut 3D, proyeksi parabola bidikan).
- `scripts/arena/TargetBambu.gd`: Fisika jatuh target bambu untuk mode **Latihan Pangkah**.
- `scripts/arena/MatchController.gd`: Controller 3 mode permainan (**Adu Bebas Mangkok Skor 3**, **Adu Uri**, **Latihan Pangkah**), Adu Lempar Bareng 4.5 dtk (penalti skor telat), counter bentrok live per ronde, AI bebas alami, & keputusan kalah berdasarkan **gasing yang berhenti duluan** (+ *photo-finish*).
- `scripts/ui/UiTheme.gd`, `scripts/ui/GasingHudControls.gd`, & `scripts/ui/BengkelOverlay.gd`: Tema kayu jati-kuningan, **Tombol Bulat Kaca 3D Transparan + Full-Height Right Power Bar + Virtual Joystick Kaca 3D**, & Bengkel Gasing 3D real-time.
- `export_presets.cfg`, `tools/check_gd.py`, & `.github/workflows/build-apk.yml`: Pipeline CI/CD otomatis di `https://github.com/tmminunion/gasing-nusantara` (cek `gdtoolkit`, export Android APK `arm64-v8a` dengan persistent keystore `~/.gasingnusantara-keys/debug.keystore`, publish GitHub Release, & kirim notifikasi Direct APK ke Telegram).

---

## 4. Kontrak Antar-Komponen
- **Koordinat Arena:** Permukaan mangkok kerucut selalu mengikuti `y(r) = 0.085*r + 0.025*r^2` (`GasingBody.bowl_y(r)`), sinkron 100% dengan `arena_gelanggang.glb` dari Sculta. Pusat bentrok di `r = 0 (y = 0)`, lingkaran kuning *Pasang* `r = 2.05`, dinding bumper kayu pantul `r = 5.34` (tanpa Ring-Out).
- **Koordinat Model Gasing:** Semua model `.glb` dari Sculta berporos putar `+Y` dengan ujung paku menyentuh tepat `(0, 0, 0)` agar `TiltPivot` oleng & rebah langsung berporos pada ujung paku.
- **Keamanan `Engine.time_scale`:** `MatchController` wajib mengembalikan `Engine.time_scale = 1.0` di `_exit_tree()`, saat ronde selesai, dan saat keluar ke Lobi.

---

## 5. Rencana Pengembangan Berikutnya (Termasuk Ekspansi Aset Sculta)
- **Fase 2 (Polish, Audio Dinamis & Aset Sculta Baru):**
  - **Pahat Gasing Baru via Sculta:**
    - `gasing_dayak.glb` (**Begasing Dayak Kalimantan** — kayu belian berukir perisai radial + ring tembaga).
    - `gasing_bambu.glb` (**Gasing Bambu Berbunyi / Gasing Dengung** — ruas bambu berlubang angin `cut` untuk resonansi khas).
    - `gasing_barong.glb` (**Gasing Ukiran Bali / Cakra** — mahkota cakra perunggu `gear` + aksen merah-emas).
  - **Pahat Prop Lingkungan & Mekanik Baru via Sculta:**
    - `prop_tali_gulung.glb` (gulungan tali lilitan 3D di dekat kamera saat menahan *Tarik Tali*).
    - `prop_atap_joglo.glb` & `prop_bangku_bambu.glb` (pelengkap latar halaman kampung & pendopo).
    - **Modular Paku 3D (`.glb` terpisah via Sculta):** ganti bentuk ujung paku (`besi_tumpul`, `baja_runcing`, `kuningan_tempa`) tampil nyata secara visual di Bengkel & Arena!
  - Tambahkan **Spin Hum** (suara dengung putaran gasing real-time mengikuti RPM) dan kalibrasi sensitivitas drag di perangkat Android.
- **Fase 3 (Mabar & Kompetitif):**
  - Mode *Pass & Play* 2 Pemain di 1 HP (giliran Pasang vs Pemangkah).
  - Papan Peringkat Rekor *Adu Uri*, Turnamen Harian, & DLC Koleksi Gasing Sculta.
