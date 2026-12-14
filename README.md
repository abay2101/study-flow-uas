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

### Notifikasi lokal Pomodoro (Android)

Saat memulai sesi, aplikasi meminta izin notifikasi dan, jika diperlukan, izin **Alarm & pengingat** untuk pengingat tepat waktu. Notifikasi memberitahukan akhir fokus, akhir istirahat, dan akhir seluruh sesi. Akhir istirahat terakhir digabung dengan pemberitahuan sesi selesai.

Semua akhir fase dijadwalkan melalui Android sehingga tidak bergantung pada timer Dart yang berjalan di latar belakang. Jeda dan hentikan membatalkan pengingat yang masih menunggu; lanjut menjadwalkan ulang berdasarkan sisa waktu. Jika izin notifikasi ditolak atau penjadwalan gagal, timer tetap dapat digunakan dan menampilkan pesan. Jika izin alarm tepat waktu ditolak, pengingat menggunakan jadwal perkiraan dan dapat terlambat.

Jika izin Alarm & pengingat aktif, akhir fase menggunakan mode `alarmClock` untuk alarm yang waktunya penting bagi pengguna. Android dapat menampilkan indikator alarm berikutnya. Mode ini dipilih setelah pengukuran pada OPPO CPH2695 menemukan keterlambatan pada mode `exactAllowWhileIdle`; hasil ketepatan waktu tetap perlu diuji pada perangkat yang digunakan.

Timer aktif belum dipulihkan setelah proses aplikasi dihentikan atau perangkat dimulai ulang. Saat aplikasi dibuka kembali, jadwal lama dibersihkan dan sesi sebelumnya ditandai Terhenti melalui mekanisme riwayat yang sudah ada. Jangan gunakan force-stop untuk menguji kondisi latar belakang; cukup kembali ke layar utama HP.

Pengujian di HP: jalankan fokus/istirahat masing-masing 1 menit, coba loop 0 dan 1, pindahkan aplikasi ke latar belakang, periksa pengingat tiap fase, kemudian uji jeda/lanjut, hentikan, dan izin ditolak. Periksa juga tugas, pengaturan, serta riwayat setelah aplikasi dibuka ulang. Kemunculan notifikasi dan ketepatan waktunya perlu diverifikasi pada perangkat Android.

## Teknologi dan Package

- **Flutter** dan **Dart** untuk membangun aplikasi mobile.
- **sqflite** untuk menyimpan data tugas dan riwayat sesi Pomodoro di SQLite lokal.
- **shared_preferences** untuk menyimpan nama pengguna, tema, warna aksen, dan pengaturan durasi serta loop Pomodoro.
- **path** untuk membantu membentuk lokasi berkas basis data.
- **cupertino_icons** untuk ikon.
- **flutter_local_notifications** untuk izin dan penjadwalan notifikasi lokal Android.
- **timezone** untuk mengubah waktu akhir fase menjadi waktu absolut pada jadwal notifikasi.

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
