# NutriScan — Analisa Informasi Nilai Gizi (Flutter Android + YOLO11 On-Device + ML Kit OCR + FastAPI Gemini Gateway)

Aplikasi mobile **Android** (Flutter) untuk menganalisa tabel **Informasi Nilai Gizi** pada kemasan produk makanan/minuman dan memberikan saran kelayakan konsumsi.

## Arsitektur Hybrid

```text
[Flutter Android App (mobile/)]
  1. Ambil foto produk (Kamera / Galeri)
  2. YOLO11n On-Device (TFLite: assets/models/best_float32.tflite)
     -> Deteksi letak tabel `informasi_nilai_gizi` & potong (crop)
  3. OCR On-Device (Google ML Kit Text Recognition)
     -> Membaca tulisan & angka dari potongan YOLO dan menyusun baris tabel
  4. Kirim teks OCR (+ gambar crop kecil opsional) via HTTP POST JSON
                         │
                         ▼
[Backend FastAPI Ringan (backend/) — Khusus Gemini Gateway]
  - Menyimpan GEMINI_API_KEY secara aman di server (backend/.env)
  - Memanggil Gemini 2.5 Flash (structured JSON output)
  - Mengembalikan skor (0–100), verdict, saran konsumsi, sorotan, & tabel gizi
```

## Struktur Direktori Utama

- `runs/detect/train-2/weights/best.pt` — Model YOLO11n hasil training (1 kelas: `informasi_nilai_gizi`, `imgsz=512`).
- `scripts/export_tflite.py` — Script konversi `best.pt` → `mobile/assets/models/best_float32.tflite` + verifikasi akurasi.
- `backend/` — Server FastAPI ringan (khusus Gemini Gateway).
- `mobile/` — Projek aplikasi Android Flutter (YOLO TFLite + ML Kit OCR + UI Material 3).

---

## Cara Cepat Menjalankan di Windows (`.bat`)

Di folder root projek tersedia 5 file `.bat` yang tinggal di-klik dua kali:

- `allow_firewall.bat` — _(Jalankan sekali saja)_ Membuka akses Windows Firewall (hapus blokir `python.exe` + buka TCP port `8000`) agar backend dapat diakses dari HP

---

## 1. Menjalankan Backend Gemini Gateway (`backend/`)

1. Salin `backend/.env.example` menjadi `backend/.env` lalu isi `GEMINI_API_KEY`:

   ```env
   GEMINI_API_KEY=AIzaSy...
   GEMINI_MODEL=gemini-2.5-flash
   ```

   _(Catatan: `backend/.env` sudah diabaikan oleh `.gitignore` sehingga API key tidak akan ter-commit ke git.)_

2. Install dependensi ringan backend (jika belum terpasang):

   ```bash
   cd backend
   py -3.14 -m pip install -r requirements.txt
   ```

3. Jalankan server FastAPI:

   ```bash
   cd backend
   py -3.14 -X utf8 -m uvicorn app.main:app --host 0.0.0.0 --port 8000
   ```

4. Uji kesehatan server:
   ```bash
   curl http://127.0.0.1:8000/health
   ```
   Pastikan `"gemini_configured": true`.

---

## 2. Menjalankan Aplikasi Flutter di Android (`mobile/`)

1. Ambil dependensi Flutter:

   ```bash
   cd mobile
   flutter pub get
   ```

2. Jalankan di Emulator Android atau HP Android (USB Debugging aktif) dengan `--dart-define=API_BASE_URL`:

   ```bash
   flutter run --dart-define=API_BASE_URL=http://<IP-LAN-KOMPUTER>:8001
   ```

   Atau build file APK debug siap pasang:

   ```bash
   flutter build apk --debug --dart-define=API_BASE_URL=http://<IP-LAN-KOMPUTER>:8001
   ```

   APK hasil build berada di `mobile/build/app/outputs/flutter-apk/app-debug.apk`.

3. **Konfigurasi URL Server Gateway**:
   - Nilai `--dart-define=API_BASE_URL=...` otomatis diprioritaskan saat aplikasi dibuka.
   - **Android Emulator**: gunakan `http://10.0.2.2:<PORT>`.
   - **HP Android Fisik**: pastikan HP dan komputer di Wi-Fi yang sama, jalankan `allow_firewall.bat` sekali, lalu gunakan `http://<IP-LAN-KOMPUTER>:<PORT>` (tetap bisa diubah sewaktu-waktu lewat ikon **Pengaturan** di kanan atas aplikasi).

---

## 3. Menjalankan Pengujian Otomatis

- **Backend**:
  ```bash
  cd backend
  py -3.14 -m pytest -v
  ```
- **Flutter**:
  ```bash
  cd mobile
  flutter analyze
  flutter test
  ```
- **Export ulang model YOLO → TFLite** (jika model dilatih ulang):
  ```bash
  py -3.14 scripts/export_tflite.py
  ```
