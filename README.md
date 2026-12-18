# Gasing Nusantara 3D

Permainan tradisional **Gasing Pangkah & Adu Uri 3D** berbasis **Godot 4.5 (`GL Compatibility`, Landscape 16:9)** dengan seluruh model 3D orisinal dipahat secara parametrik menggunakan **Sculta** (pure-Rust headless 3D modeling engine via Sculta MCP).

## Pipeline Aset 3D dengan Sculta
Seluruh 9 aset `.glb` di `assets/models/` (~835 KB total, *watertight* `WT=ok NM=0`, PBR material bawaan, Y-up otomatis siap pakai di Godot 4.5) dipahat menggunakan **Sculta**:
- **5 Gasing Nusantara:**
  1. **Gasing Panggal** (`gasing_panggal.glb`) — Jawa & Sunda (*All-Rounder*, kayu nangka + sabuk jati + 6 pin kuningan).
  2. **Gasing Jantung** (`gasing_jantung.glb`) — Melayu Riau (*Pemangkah Berat*, kayu merbau + simpai timah + 12 paku keling).
  3. **Gasing Piring Leper** (`gasing_piring.glb`) — Kepri & Natuna (*Raja Adu Uri*, cakram lebar + cincin kuningan + paku krom runcing).
  4. **Begasing Sasak** (`gasing_berembang.glb`) — Lombok NTB (*Anti-Oleng*, kayu ulin bertingkat + cincin perunggu ganda + pita merah).
  5. **Pusaka Surya Majapahit** (`gasing_pusaka.glb`) — Legendaris (kayu eboni + ring surya emas 16-gigi `gear` + mahkota emas).
- **4 Aset Gelanggang & Prop Nusantara:** `arena_gelanggang.glb`, `prop_candi_gate.glb`, `prop_pendopo_pillar.glb`, dan `prop_target_bambu.glb`.
- Render studio 4-view hasil Sculta tersedia di folder `assets/previews/`.

## Fitur Utama
- **3 Mode Permainan:**
  1. **Pangkah Tradisional (Bo3 & Turnamen 5 Daerah Nusantara)** — bergantian peran *Pemangkah* & *Pasang* di lingkaran kapur tanah liat.
  2. **Adu Uri (Adu Awet Putaran)** — adu teknik *Lecutan Sempurna* & ketahanan putaran giroskopik (dilengkapi percepatan `2×`).
  3. **Latihan Pangkah** — 5 target bambu tradisional untuk mengasah akurasi & kurva lemparan.
- **Fisika Giroskopik Realistis:** Putaran *tidur lelap* pada RPM tinggi, presesi oleng saat RPM turun/terpangkah, gesekan bibir kayu ke tanah liat, benturan *Pangkah Telak* ber-slow-motion (`0.24x`), dan deteksi *Ring-Out*.
- **Bengkel Gasing 3D:** Kustomisasi 5 Gasing Sculta, 3 jenis Paku/Paksi, dan 3 jenis Tali Lilitan dengan pratinjau 3D real-time.
- **Audio Prosedural Tradisional:** SFX lecutan tali, benturan kayu-besi, tumbukan bambu, serta BGM pentatonis Slendro Nusantara.
- **CI/CD Android Otomatis:** Export Android APK (`arm64-v8a`), rilis GitHub Releases, dan notifikasi Direct APK ke Telegram lewat `.github/workflows/build-apk.yml`.
