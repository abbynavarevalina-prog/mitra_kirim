# ALUR PENGGUNA — Mitra Kirim

Dokumen ini menjelaskan alur aplikasi **Mitra Kirim** dari awal hingga akhir, dengan inti fitur login/logout, pemantauan ongkir, kualitas pengiriman, dan perilaku pelanggan (anti-churn), dibungkus dengan AI Assistant.

---

## 1. Ringkasan Alur (High-Level)

```
SPLASH
  │
  ├─ Token tersimpan? ──► /home (Beranda)
  │
  └─ Belum ada token ───► /login (AuthPage)
        │
        ├─ Login sukses ──► /home (AppShell)
        ├─ Daftar baru ───► /register ──► /login
        └─ Lupa sandi ───► /forgot-password ──► /login
              │
              └─ Reset sukses ──► /login

/home (AppShell) ── Bottom Navigation ──► [Beranda, Kalkulator, Ekspor, Asisten, Profil]
                                              │
                                              └─ Profil ──► [Keluar dari Akun] ──► /login (token dihapus)
```

---

## 2. Detail Setiap Tahap

### 2.1 Splash Screen (`lib/splash.dart`)
- App memuat token login yang tersimpan di `shared_preferences` melalui `ApiService.init()`.
- Jika token ada → arahkan ke `/home` (langsung masuk ke dashboard).
- Jika tidak ada token → arahkan ke `/login`.
- Tampilan branding: "Mitra Kirim — Teman tumbuh UMKM Indonesia."

### 2.2 Login (`lib/auth.dart` — view `login`)
- Input: Email atau Nomor HP, Kata Sandi.
- Tombol "Masuk" memanggil `ApiService.login()`.
- Jika sukses: token disimpan, pindah ke `/home` dengan `pushReplacementNamed` (tidak bisa kembali ke login dengan tombol back).
- Jika gagal (backend belum terhubung): tampilkan pesan
  *"Tampilan siap. Autentikasi belum aktif karena backend FastAPI belum terhubung."*
- Tautan: "Lupa kata sandi?" → `/forgot-password`, "Belum punya akun?" → `/register`.

### 2.3 Registrasi (`lib/auth.dart` — view `register`)
- Input: Nama lengkap, Nama toko UMKM, Kategori produk, Provinsi asal, Email/HP, Kata sandi (min. 8 karakter), Setuju Syarat & Ketentuan.
- Setelah registrasi berhasil → kembali ke view login.

### 2.4 Lupa Kata Sandi (`lib/auth.dart` — view `forgot`)
- Input: Email Gmail terdaftar → `POST /api/auth/forgot-password`.
- OTP 6 digit dari backend ditampilkan di layar setelah loading simulasi ±3 detik (mode demo, belum dikirim ke email/SMS).
- Masukkan kode OTP + kata sandi baru → `POST /api/auth/reset-password` (OTP salah/expired/kedaluwarsa ditolak backend).
- Setelah reset berhasil → kembali ke login.

### 2.5 Halaman Utama / Home (`lib/app_shell.dart`)
Bottom Navigation dengan 5 halaman:

| Index | Halaman | Fungsi |
|-------|---------|--------|
| 0 | **Beranda** | Ringkasan metrik toko: total transaksi, rating, repeat order, risiko tinggi, insight hari ini. |
| 1 | **Kalkulator** | Hitung estimasi ongkir & batas subsidi aman per rute. Bandingkan kurir. Simulasi what-if subsidi. |
| 2 | **Ekspor** | Data agregat pengiriman, distribusi risiko churn, peta rating provinsi, ulasan pelanggan. |
| 3 | **Asisten** | AI Assistant chat untuk konsultasi ongkir, kurir, dan strategi bisnis UMKM. |
| 4 | **Profil** | Informasi toko, simulasi tersimpan, pengaturan notifikasi churn, tombol Keluar. |

### 2.6 Logout (`lib/profil.dart` — `_logout()`)
- Dipicu dari tombol "Keluar dari Akun" di halaman Profil.
- Memanggil `ApiService.logout()` yang menghapus token dari `shared_preferences` dan mem-set `_token = null`.
- Setelah logout: `pushNamedAndRemoveUntil('/login', (_) => false)` — membersihkan semua halaman sebelumnya agar user tidak bisa kembali ke home dengan tombol back.
- Arahkan ke halaman login.

---

## 3. Alur Fitur Intian UMKM

### 3.1 Memantau Ongkir
- **Beranda**: kartu metrik total transaksi dan insight rute (contoh: "Rute Jawa Tengah → Maluku Utara meningkat").
- **Kalkulator**: input berat, asal, tujuan, kategori → estimasi ongkir per kurir + durasi.
- **Ekspor**: data agregat per provinsi dan kategori.

### 3.2 Memantau Kualitas Pengiriman
- **Kurir** (`lib/kurir.dart`): bandingkan rating, estimasi waktu, dan harga per kurir (J&T, SiCepat, JNE, Pos Indonesia).
- **Ekspor**: rating berdasarkan durasi kirim (1–3 hari = 4,8, > 7 hari = 2,3), ulasan pelanggan positif/negatif.

### 3.3 Memantau Perilaku Pelanggan (Anti-Churn)
- **Beranda**: kartu "Risiko Tinggi" menunjukkan persentase transaksi rentan churn.
- **Ekspor**: distribusi risiko churn (Rendah/Sedang/Tinggi) dan ulasan terbaru dengan sentimen.
- **Profil**: toggle "Notifikasi Risiko Churn" untuk peringatan saat pelanggan mulai tidak aktif.

### 3.4 AI Assistant (`lib/asisten.dart`)
- Chatbot "Asisten Mitra Kirim" tersedia di navigasi bawah.
- User bisa menanya tentang kurir terbaik, strategi subsidi, atau cara menekan ongkir.
- Suggestion chips: "Kurir terbaik ke Papua?", "Kenapa ongkir tinggi?", "Strategi subsidi".
- Terintegrasi dengan endpoint `/api/chat` melalui `ApiService.chat()`.

---

## 4. Alur Keamanan Sesi

```
Login berhasil
  │
  ▼
Token disimpan ke shared_preferences (kunci: mitra_kirim_token)
  │
  ▼
Setiap request data (stats, chat, dll.) sertakan header: Authorization: Bearer <token>
  │
  ▼
User menekan "Keluar dari Akun" di Profil
  │
  ▼
ApiService.logout() → hapus token dari shared_preferences + set _token = null
  │
  ▼
Arahkan ke /login, semua halaman sebelumnya dihapus dari stack
  │
  ▼
Saat buka ulang aplikasi → Splash membaca token (null) → arahkan ke /login
```

---

## 5. File-file Terkait

| File | Peran |
|------|-------|
| `lib/main.dart` | Entry point, routing, inisialisasi `ApiService`. |
| `lib/splash.dart` | Splash screen, routing berdasarkan status token. |
| `lib/auth.dart` | Login, registrasi, lupa kata sandi. |
| `lib/app_shell.dart` | Shell utama dengan bottom navigation (5 halaman). |
| `lib/beranda.dart` | Dashboard metrik & insight toko. |
| `lib/kalkulator.dart` | Kalkulator ongkir & risiko per rute. |
| `lib/ekspor.dart` | Data agregat, risiko churn, ulasan pelanggan. |
| `lib/asisten.dart` | AI Assistant chat. |
| `lib/kurir.dart` | Perbandingan kurir pengiriman. |
| `lib/profil.dart` | Profil toko, pengaturan, tombol logout. |
| `lib/api_service.dart` | Komunikasi ke backend FastAPI, manajemen token. |
| `lib/app_theme.dart` | Tema dan komponen UI bersama. |
| `test/auth_flow_test.dart` | Uji alur login/registrasi/lupa sandi. |
| `test/profile_logout_test.dart` | Uji logout (hapus token + arah ke login). |

---

## 6. Backend yang Diperlukan (FastAPI)

Endpoint yang diharapkan oleh `lib/api_service.dart`:

| Endpoint | Method | Deskripsi |
|----------|--------|-----------|
| `/api/auth/register` | POST | Pendaftaran mitra UMKM. |
| `/api/auth/login` | POST | Login, kembalikan `access_token`. |
| `/api/auth/me` | GET | Data profil user yang login. |
| `/api/auth/forgot-password` | POST | Minta OTP reset kata sandi (OTP ikut di response untuk demo). |
| `/api/auth/reset-password` | POST | Verifikasi OTP lalu ganti kata sandi. |
| `/api/health` | GET | Health check. |
| `/api/stats/summary` | GET | Ringkasan metrik toko. |
| `/api/stats/charts` | GET | Data grafik dengan filter. |
| `/api/meta/filters` | GET | Opsi filter (provinsi, kategori, dll.). |
| `/api/reviews` | GET | Ulasan pelanggan. |
| `/api/transactions` | GET | Data transaksi. |
| `/api/routes/stats` | GET | Statistik rute asal → tujuan. |
| `/api/chat` | POST | Pertanyaan ke AI Assistant. |

Jalankan Flutter dengan:
```bash
flutter run --dart-define=API_URL=http://127.0.0.1:8000
```

Untuk Android emulator gunakan `http://10.0.2.2:8000`.

---

## 7. Cara Menjalankan Uji

```bash
flutter test
```

Hasil yang diharapkan: semua uji lulus (auth flow, kalkulator, profil/logout).
