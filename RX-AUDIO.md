# RUNXERA Music 1.2.0 · Ujian audio FR265

Patch untuk repo 1.1.1 (31 Disember 2026). Lesen asal AGPL-3.0 dikekalkan. Ujian menggunakan MP3 sintetik 540 Hz, 8 bip, 12 saat, stereo 44.1 kHz, 128 kbps. Tiada akses ke fail pengguna atau playlist melalui pelayan ujian. Gunakan Wi-Fi yang dipercayai.

## Telefon

1. Ekstrak ke root repo, semak perubahan dan push. Pastikan apps/native/plugin/android/src/main/res/raw/rx_test.mp3 turut masuk ke Git.
2. Di GitHub Actions pilih android → Run workflow dan tandakan Install a separate RX Link test app. Pasang APK RX-Link-Test 1.2.0. Jangan padam RUNXERA Music utama. Jika kunci debug bertukar, versi ujian lama mungkin perlu dinyahpasang dahulu, yang akan menghapuskan data app ujian tersebut.
3. Buka Settings → Garmin Sync. Pastikan skrin menunjukkan FR265 · Offline audio test. Pilih Wi-Fi atau Hotspot, pilih IP telefon pada rangkaian itu dan tekan Start test. Kekalkan skrin ini sehingga selesai. Pelayan berhenti selepas 5 minit. Jangan jalankan dua pelayan ujian pada masa sama.

## Jam

1. Dalam garmin/rx-audio, jalankan Build-FR265.cmd dengan SDK dan JDK yang sama. Copy bin/RXAUDIO.PRG ke GARMIN/APPS melalui USB. Putuskan USB. RX Link yang lama boleh kekal pada jam.
2. Buka Music Providers → RUNXERA Music. Cari Download test melalui menu penyedia atau library. Gunakan rangkaian yang sama seperti ujian kod. Masukkan IP dengan UP/DOWN dan START, misalnya 192.168.001.008 untuk 192.168.1.8. Tekan START sekali lagi untuk sync. Jika diminta, sahkan sync. Kod RX Link hanya untuk aplikasi lama.
3. Pastikan telefon menunjukkan MP3 sent dan buka semula menu penyedia untuk melihat Offline ready. Jika gagal, catat status jam dan telefon. MP3 sent hanya mengesahkan pelayan selesai menulis data.
4. Tekan Stop test, matikan telefon, sambung earphone Bluetooth ke jam. Pilih Play offline dan tekan Play jika perlu. Mulakan dengan volume perlahan. Ujian lulus jika kedengaran lapan bip. Cuba semula selepas membuka semula penyedia.
5. Jika tiada Play offline, catat mesej bawah Download test, contohnya Status -1002 atau No audio ref. Jika menu tiada langsung, semak nama PRG dan hasil build fr265. Simpan fail kunci .der secara peribadi.

Versi ini khusus untuk satu sampel. Belum menyokong pemindahan playlist. APK Android dan kompilasi khusus profil FR265 perlu dibuat di GitHub Actions dan komputer Windows masing-masing.
