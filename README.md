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

## Fitur Utama (`v1.2.0`)
- **3 Mode Permainan:**
  1. **Adu Bebas Mangkok Kerucut (Skor 3 & Turnamen 5 Daerah Nusantara)** — **Adu Lempar Bareng 4.5 dtk** (telat lempar kena penalti skor lawan +1), bergantian peran **Penyerang** & **Penahan**, lalu kedua gasing **beradu bebas berkali-kali** di mangkok kerucut! Dinding kayu memantulkan balik ke tengah (TIDAK kalah mental/Ring-Out) — **yang berhenti duluan dialah yang kalah!**
  2. **Adu Uri (Adu Awet Putaran)** — adu teknik *Lecutan Sempurna* & ketahanan putaran giroskopik (dilengkapi percepatan `2×`).
  3. **Latihan Pangkah** — 5 target bambu tradisional di lereng kerucut untuk mengasah akurasi & kurva lemparan.
- **Fisika Giroskopik Realistis Multi-Clash:** Putaran *tidur lelap* pada RPM tinggi, tumbukan elastis *Newtonian + Spin-Rim Ricochet* dengan *micro-hop* 3D, pantulan dinding kayu elastis, fase sekarat *klotok-klotok* menyapu tanah liat, dan kamera dinamis auto-zoom.
- **UI Kaca 3D Transparan + Bar Full-Height Kanan:** Tombol bulat kaca 3D transparan (gaya *The Cup Tip / 3D Ludo*), Virtual Joystick kaca 3D, & tabung **Full-Height Power/RPM Bar** di sisi kanan lengkap dengan **marker merah RPM Lawan**.
- **Bengkel Gasing 3D:** Kustomisasi 5 Gasing Sculta, 3 jenis Paku/Paksi, dan 3 jenis Tali Lilitan dengan pratinjau 3D real-time.
- **Audio Prosedural Tradisional:** **Spin Hum** dengung putaran real-time mengikuti RPM, SFX lecutan tali, benturan kayu-besi, pantulan dinding kayu, klotok-klotok sekarat, tumbukan bambu, serta BGM pentatonis Slendro Nusantara.
- **CI/CD Android Otomatis:** Export Android APK (`arm64-v8a`), rilis GitHub Releases, dan notifikasi Direct APK ke Telegram lewat `.github/workflows/build-apk.yml`.
