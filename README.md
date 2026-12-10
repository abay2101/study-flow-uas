# StudyFlow
Hidup teratur dapat dimulai dari hal kecil, misalnya mecatat tugas agar tidak terlambat. Karena itulah, saya membuat aplikasi StudyFlow.

StudyFlow adalah aplikasi mobile untuk membantu mahasiswa mencatat dan mengelola tugas kuliah beserta deadline-nya. Data tugas disimpan di perangkat, sementara nama dan preferensi tampilan disimpan sebagai pengaturan pengguna.

## Fitur Utama

- Menambahkan tugas dengan judul, mata kuliah, deskripsi, dan deadline.
Ini adalah dimana kalian menginput tugas kalian, dengan data lainnya seperti mata kuliah, deskripsi tugas, dan mengatur deadline sesuai ketentuan dosen.
- Organisir list tugas.
Ada 2 tab dalam hal ini, yaitu "Tugas" dan "Selesai". Opsi tugas adalah tempat kita mengecek tugas yang sudah kita input. kita juga bisa menekan tugas untuk mengecek detailnya, dan mengatur apakah tugas itu selesai atau belum. "Selesai" adalah tempat dimana kita dapat melihat tugas mana yang kita input sudah selesai. 
- Melihat ringkasan jumlah tugas aktif dan deadline terdekat di halaman beranda.
Tugas dengan deadline terdekat akan tampil di halaman utama. Jadi mengakses tugas yang mendekati akhir waktu lebih mudah.
- Menghapus satu atau beberapa tugas.
Kita dapat membersihkan tugas lama yang selesai, atau tugas baru yang salah input.
- Mengubah nama pengguna, tema terang/gelap, dan warna aksen.
Anda dapat mengganti nama dan tema agar terasa seperti rumah, dan nyaman digunakan.
- Mempertahankan data tugas dan preferensi secara lokal setelah aplikasi ditutup.
Tidak perlu khawatir data hilang saat keluar, karena data akan disimpan lokal.

## Fitur Tambahan UAS

**Fokus · Pomodoro** membantu mahasiswa mengatur waktu fokus dan istirahat saat mengerjakan tugas. Buka **Beranda → Fokus · Pomodoro** untuk memberi nama sesi, mengatur durasi kerja dan istirahat, serta menambahkan catatan. Timer dapat dijeda, dilanjutkan, atau dihentikan.

Satu putaran terdiri dari waktu kerja lalu istirahat. **Loop sesi** menambah putaran setelah putaran pertama. Nilai `0` menjalankan satu putaran dan nilai `1` menjalankan dua putaran.

Buka **Riwayat** dari halaman Pomodoro untuk melihat status dan detail sesi yang tersimpan di perangkat.

## Teknologi dan Package

- **Flutter** dan **Dart** untuk membangun aplikasi mobile.
- **sqflite** untuk menyimpan data tugas dan riwayat sesi Pomodoro di SQLite lokal.
- **shared_preferences** untuk menyimpan nama pengguna, tema, warna aksen, dan pengaturan durasi serta loop Pomodoro.
- **path** untuk membantu membentuk lokasi berkas basis data.
- **cupertino_icons** untuk ikon.

Operasi pembacaan dan penyimpanan menggunakan `Future`, `async`, dan `await`. Tampilan menunggu hasil operasi tersebut dan menampilkan indikator proses atau pesan kesalahan saat diperlukan.

## Persyaratan

- Flutter SDK dengan Dart **3.13.5 atau lebih baru**.
- Perangkat atau emulator Android/iOS untuk menjalankan aplikasi.

## Menjalankan Aplikasi

1. Clone repositori:

   ```bash
   git clone <URL_REPOSITORI>
   cd study_flow
   ```

2. Unduh dependency:

   ```bash
   flutter pub get
   ```

3. Jalankan pada perangkat atau emulator yang tersedia:

   ```bash
   flutter run
   ```

Ganti `<URL_REPOSITORI>` dengan tautan repositori GitHub aplikasi.
