PROJEK UAS KECERDASAN BUATAN
MOHAMMAD ILHAM SYAHPUTRA (243107030092)
MUHAMMAD FIKRI WAFIUDDIN (243107030080)
# NutriScan — Sistem Deteksi Tabel Informasi Nilai Gizi pada Kemasan Makanan dan Minuman untuk Prediksi Kelayakan Konsumsi Berbasis YOLOv11, OCR, dan LLM

Aplikasi mobile **Android** (Flutter) untuk mendeteksi tabel **Informasi Nilai Gizi** pada kemasan produk makanan/minuman, mengekstrak teksnya dengan OCR, dan memberikan analisis serta saran kelayakan konsumsi berbasis LLM.

> **Mata Kuliah:** Kecerdasan Buatan (UAS Semester Genap 2026/2027)  
> **Program Studi:** D3 Manajemen Informatika — PSDKU Politeknik Negeri Malang di Kota Kediri  
> **Kelompok:** _(Isi Nama & NIM Anggota 1, Nama & NIM Anggota 2)_

---

## Latar Belakang & Inovasi

### Permasalahan yang Diselesaikan
Banyak konsumen kesulitan membaca dan memahami tabel Informasi Nilai Gizi pada kemasan makanan/minuman karena ukuran tulisan yang kecil, tata letak tabel yang beragam, serta kurangnya pemahaman terhadap batas aman asupan harian (gula, garam/natrium, lemak jenuh, kalori).

### Inovasi & Perbedaan dengan Aplikasi Sejenis
1. **Pendekatan Hybrid 3-Tahap (YOLOv11 + OCR + LLM):** Tidak hanya melakukan pemindaian barcode (yang sering gagal pada produk lokal/UMKM), sistem mendeteksi langsung area tabel gizi pada foto kemasan menggunakan **YOLOv11n** on-device, mengekstrak teks terstruktur menggunakan **Google ML Kit OCR**, lalu menganalisis kelayakan konsumsi secara kontekstual menggunakan **LLM (Gemini 2.5 Flash)**.
2. **Deteksi & OCR On-Device:** Inferensi deteksi objek dan OCR berjalan langsung di perangkat Android sehingga lebih cepat dan hemat bandwidth sebelum dikirim ke gateway LLM.
3. **Output Terstruktur & Mudah Dipahami:** Menghasilkan skor kelayakan (0–100), verdict, sorotan nutrisi penting, serta saran konsumsi.

### Keterbatasan
- Kualitas deteksi dan pembacaan OCR dipengaruhi oleh pencahayaan, pantulan cahaya pada kemasan plastik/mengkilap, dan sudut pengambilan gambar.
- Analisis kelayakan konsumsi saat ini bersifat umum (belum dipersonalisasi berdasarkan riwayat penyakit atau kebutuhan kalori spesifik pengguna).
- Fitur analisis LLM memerlukan koneksi internet untuk menghubungi backend gateway Gemini.

### Rencana Pengembangan
- Penambahan profil kesehatan pengguna (misalnya diabetes, hipertensi, diet rendah kalori) agar saran LLM lebih personal.
- Penambahan dataset kemasan dengan kondisi pencahayaan minim, kemasan melengkung, dan variasi bahasa.
- Dukungan pemindaian barcode sebagai pelengkap jika tabel gizi pada kemasan rusak/terpotong.

---

## Dataset

- **Sumber Dataset:** Dikumpulkan secara mandiri dari foto kemasan makanan dan minuman, kemudian dianotasi dan dikelola melalui Roboflow.
- **Tautan Dataset:** [Roboflow Universe — tabel_informasi_nilai_gizi (v2)](https://universe.roboflow.com/mohilhams-workspace/tabel_informasi_nilai_gizi/dataset/2) (Lisensi: CC BY 4.0)
- **Karakteristik Dataset:**
  - **Kelas:** 1 kelas (`informasi_nilai_gizi`)
  - **Pembagian Data (Split):**
    - Training: 102 citra
    - Validation: 20 citra
    - Testing: 14 citra

---

## Hasil Pelatihan & Evaluasi Model YOLOv11

Model dilatih menggunakan `train.py` (`yolo11n.pt`, `epochs=50`, `imgsz=512`, `batch=4`). Hasil evaluasi pada epoch ke-50 (`runs/detect/train-2/results.csv`):

| Metrik | Nilai |
| :--- | :--- |
| **Precision (B)** | 0.9880 (98.80%) |
| **Recall (B)** | 1.0000 (100.00%) |
| **mAP@0.5** | 0.9950 (99.50%) |
| **mAP@0.5:0.95** | 0.9612 (96.12%) |

Grafik pelatihan, confusion matrix, dan contoh prediksi validasi tersimpan di `runs/detect/train-2/`, sedangkan hasil uji citra baru (`abon.jpg`, `kopi.jpeg`, `susu.jpeg`) tersimpan di `runs/detect/predict/` hingga `predict-4/`.

---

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

- `train.py` — Script pelatihan dan validasi model YOLOv11n.
- `test_one.py` — Script pengujian inferensi model pada citra baru.
- `runs/detect/train-2/weights/best.pt` — Model YOLO11n hasil training (1 kelas: `informasi_nilai_gizi`, `imgsz=512`).
- `scripts/export_tflite.py` — Script konversi `best.pt` → `mobile/assets/models/best_float32.tflite` + verifikasi akurasi.
- `tabel_informasi_nilai_gizi.v2i.yolov11/` — Dataset format YOLOv11 (train, valid, test).
- `backend/` — Server FastAPI ringan (khusus Gemini Gateway).
- `mobile/` — Projek aplikasi Android Flutter (YOLO TFLite + ML Kit OCR + UI Material 3).
- `mobile/build/app/outputs/flutter-apk/app-debug.apk` — File APK Android siap pasang.

---

## Cara Cepat Menjalankan di Windows (`.bat`)

- `allow_firewall.bat` — _(Jalankan sekali saja)_ Membuka akses Windows Firewall (hapus blokir `python.exe` + buka TCP port `8000`) agar backend dapat diakses dari HP.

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
