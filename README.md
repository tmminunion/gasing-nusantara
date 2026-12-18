# Gasing Nusantara 3D

Permainan tradisional **Gasing Nusantara 3D** berbasis **Godot 4.5 (`GL Compatibility`, Landscape 16:9+)** dengan **arsitektur modular kolaboratif (`data/` + `modules/`)**, sistem **Skill Combat (Serang, Bertahan / Tangkis Sempurna, & Jurus)**, dan **15 model 3D orisinal hasil pahatan Sculta**.

## Fitur Utama (`v1.3.0`)
- **Skill Combat Maksimal (Kontrol & Timing > Stat Gasing):**
  - **⚡ SERANG (`r=74px`):** Luncuran pangkah berenergi; tekan di jarak dekat atau saat menukik dari lereng atas untuk **⚡ SERANG KRITIS!**
  - **🛡️ BERTAHAN (`r=58px`):** Aktifkan **Perisai Kubah 3D Biru-Toska** + jendela **⚡ TANGKIS SEMPURNA (*Perfect Parry*)** saat lawan ancang-ancang merah → membalikkan serangan, pulihkan `+145 RPM`, & isi `+42%` Gauge Jurus!
  - **🔥 JURUS (`r=56px`):** Kumpulkan Gauge 100% dari bentrok & tangkisan untuk melepaskan jurus khas tiap gasing Nusantara!
  - **Semua Tombol Kaca 3D Diperbesar + Full-Height Right Power/RPM Bar** (lengkap dengan ★ Zona Emas & garis penanda merah RPM lawan).
- **Fisika Mangkok Kerucut Realistis (6–15+ Benturan Bebas):**
  - **Adu Lempar Bareng 4.5 dtk** (telat lempar = lawan +1 skor), dinding kayu memantul penuh (**tidak ada kalah Ring-Out**), micro-hop 3D, fase sekarat *klotok-klotok*, & **yang berhenti duluan dialah yang kalah!**
- **11 Gasing Nusantara 3D Sculta (Semua Terbuka Gratis Tanpa VP):**
  - Panggal Nangka Sunda, Panggal Bambu Betawi, Panggal Maung Pajajaran, Panggal Keraton Jogja, Panggal Baja Cirebon, Panggal Bara Merapi, Panggal Zamrud Parahyangan, Gasing Jantung, Gasing Piring Leper, Begasing Sasak, & Pusaka Surya Majapahit.
- **Arsitektur Modular untuk Kerja Tim:**
  - Data dipisah di `data/*.json` dan logika dipisah ke 8 modul fitur di `modules/` (`catalog`, `persistence`, `audio`, `physics`, `combat`, `world`, `ui`, `match`). Lihat panduan kolaborasi lengkap di [CONTRIBUTING.md](CONTRIBUTING.md).
- **Audio Prosedural & CI/CD Android:**
  - **Continuous Spin Hum** real-time, Parry Clang, Jurus Gong-Petir, & BGM Slendro Nusantara.
  - Export APK Android otomatis (`arm64-v8a`), GitHub Release, & notifikasi Direct APK ke Telegram via `.github/workflows/build-apk.yml`.
