KALKULATOR ZAKAT - PROYEK FLUTTER SEDERHANA

CARA MENJALANKAN
1. Buka folder kalkulator_zakat (folder yang berisi pubspec.yaml).
2. Jalankan: flutter create --platforms=android,web .
3. Jalankan: flutter pub get
4. Jalankan: flutter analyze
5. Jalankan: flutter run

FITUR
- Pilihan tiga perhitungan: zakat penghasilan, zakat emas, dan fidyah.
- Halaman Riwayat terpisah.
- Peringatan di tengah layar jika belum memenuhi nisab atau haul.
- Harga emas otomatis per gram dalam Rupiah dari XAUS.
- Fidyah otomatis dari jumlah hari x tarif contoh.
- Pemisah ribuan otomatis dengan koma.
- Tombol Simpan.

CATATAN
- Harga emas memerlukan internet dan merupakan harga spot indikatif, bukan harga buyback Antam.
- Tarif fidyah Rp65.000/hari adalah tarif contoh dalam aplikasi. Sesuaikan dengan ketetapan BAZNAS/LAZ daerah.
- Nisab penghasilan Rp7.640.144/bulan adalah acuan yang dicantumkan untuk 2026.
- Riwayat hanya disimpan selama aplikasi berjalan.
- Untuk Android, pastikan izin internet tersedia di android/app/src/main/AndroidManifest.xml:
  <uses-permission android:name="android.permission.INTERNET" />
