# RUNXERA Music 1.4.0 · FR265

Gunakan patch ini di atas versi Android 1.3.3 yang sudah berjaya sync MP3 dan versi jam 1.3.0. Salin folder apps dan garmin ke root repo. Fail audio asal, penukaran MP3 dan signing key kekal seperti sebelumnya.

1. Build APK melalui Actions → android dengan RX Link Test tidak ditanda untuk aplikasi utama. Gunakan signing key yang sama dan pasang sebagai update.
2. Jalankan garmin/rx-audio/Build-FR265.cmd menggunakan kunci jam yang sama. Salin bin/RXAUDIO.PRG ke GARMIN/APPS. Eject jam.
3. Di telefon, pilih semua playlist yang mahu disimpan dalam Settings → Garmin Sync. Tekan Share playlist pada rangkaian yang dipercayai. Di jam, pilih Sync playlist dan masukkan IP serta PIN.
4. Selepas Ready, tekan Stop sharing pada telefon. Cuba Playlists → nama playlist → Play all atau pilih satu lagu. Play offline memainkan semua lagu unik. All tracks membolehkan pilihan lagu tanpa menapis playlist.

## Had dan ujian

- Nama playlist, tajuk, artis dan album dihantar berasingan daripada fail MP3. Album dan artis bergantung pada maklumat Library. Tiada gambar album dalam versi ini.
- Sync semula sekali untuk maklumat baharu. Lagu lama masih boleh dibuka melalui All tracks sebelum sync.
- Selepas sync lengkap, pilihan baharu menggantikan senarai sebelumnya. Had beta ialah lima lagu unik keseluruhan daripada lima playlist pertama yang dipilih dan mengandungi muat turun, mengikut susunan Library. Playlist yang tiada lagu dalam lima fail itu tidak muncul.
- Untuk menguji, gunakan dua playlist yang berkongsi satu lagu dan susun lagu secara berbeza. Semak urutan, tajuk dan artis selepas Wi-Fi dimatikan. Cuba butang pintas Next dan menu UP untuk Previous. Susunan akhir kawalan ditentukan firmware jam.
