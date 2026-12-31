# RUNXERA Music 1.5.1 · Smart Sync dan Manage Music untuk FR265

Pasang di atas repo Android 1.4.0 yang sudah ada penukaran MP3 1.3.3 dan projek jam rx-audio. Patch ini menggantikan kod jam 1.4.x. Jika kau sudah guna jam 1.4.5 dan Android 1.4.0, terus apply patch ini. Tidak perlu pasang 1.5.0 dahulu.

1. Extract ke root repo. Build APK dengan workflow android, tanpa tanda RX Link Test untuk aplikasi utama. Pastikan signing key sama. Pasang sebagai update.
2. Jalankan garmin/rx-audio/Build-FR265.cmd pada PC menggunakan kunci asal. Salin bin/RXAUDIO.PRG ke GARMIN/APPS dan eject.
3. Untuk Smart Sync, gunakan 1.5.1 di kedua-dua peranti. Jangan gabungkan versi 1.5 dengan versi 1.4.
4. Buka Settings → Garmin Sync. Pilih semua playlist yang ingin dikekalkan pada jam. Gunakan audio yang telah dimuat turun dan dibenarkan untuk disalin. Gunakan Wi-Fi peribadi atau hotspot yang dipercayai kerana HTTP tidak disulitkan.
5. Pilih IP telefon dan tekan Share playlist. Biarkan halaman terbuka. Telefon membaca fail untuk membina pengecam kandungan. Selepas PIN muncul, buka Sync playlist di jam, semak IP dan masukkan PIN. Sesi tamat selepas 15 minit tanpa permintaan jam.
6. Tunggu Ready pada jam sebelum Stop sharing. Semak Diagnostics → Smart Sync untuk New dan Kept, serta Audio free untuk anggaran baki cache audio yang dilaporkan Garmin.

## Manage Music di jam

Buka RUNXERA Music → Manage Music. Tak perlu Wi-Fi atau telefon. Pemadaman menghentikan playback RUNXERA. Paparan pengesahan dibuka dengan Cancel dipilih. BACK juga membatalkan tindakan.

- **Delete Playlist** membuka senarai playlist. Pilih satu nama. Paparan menunjukkan bilangan fail untuk dibuang dan lagu yang dikongsi dengan playlist lain. Pilih Delete playlist untuk mengesahkan. Jika semua lagu dikongsi, hanya nama playlist dibuang. Selepas pemadaman, tunggu sehingga mesej selesai. Jika Retry cleanup muncul, pilih untuk cuba buang fail berbaki.
- **Storage** menunjukkan ruang audio digunakan, baki dan kapasiti cache media yang dilaporkan Garmin dalam MiB, diikuti bilangan lagu unik dan playlist RUNXERA. Nilai ini boleh berbeza daripada jumlah kapasiti jam.
- **Delete All Music** mengosongkan cache audio RUNXERA di jam, termasuk fail ujian dan audio sync separa. Pilih Delete all hanya jika mahu membuang semuanya. Pilihan ini juga tersedia jika tiada playlist. Tetapan IP dan fail telefon dikekalkan.
- Pilihan Android tidak berubah melalui pemadaman offline. Jika mahu playlist kekal dibuang selepas sync, buang tanda pada playlist itu di Settings → Garmin Sync sebelum Share playlist.

Ujian ringkas dengan dua playlist yang berkongsi lagu B. Sediakan playlist pertama dengan A dan B, playlist kedua dengan B dan C. Selepas sync, matikan Wi-Fi. Pilih Delete Playlist untuk senarai pertama dan cuba Cancel. Pastikan tiga lagu masih ada. Ulang dan sahkan pemadaman. Senarai kedua sepatutnya masih memainkan B dan C.

## Had dan ruang

- Sehingga 500 lagu unik dan 20 playlist. Urutan Library menentukan 500 lagu pertama. Satu ID yang muncul dalam banyak playlist hanya memerlukan satu salinan. Rakaman sama dengan ID berbeza dikira berasingan.
- Semua playlist yang dipilih menjadi senarai baharu di jam. Selepas sync lengkap, lagu yang tidak lagi dipilih dikeluarkan daripada cache RUNXERA pada jam. Fail telefon dikekalkan.
- Versi 1.4 tidak menyimpan pengecam sumber. Sync pertama perlu memindahkan semula audio tersebut. Sediakan ruang untuk audio lama dan salinan baharu sehingga sync lengkap. Untuk menguji, pilih semua lagu lama yang mahu dikekalkan.
- Jika jam belum ada lagu RUNXERA dan ruang audio penuh, versi ini menyimpan setakat lagu lengkap yang muat dan memaparkan Full diikuti bilangan lagu. Jika library lama masih ada, Audio full mengekalkan senarai lama. Kurangkan pilihan atau kosongkan ruang sebelum cuba lagi. Saiz fail, ruang cache, storan aplikasi dan had firmware boleh mengehadkan jumlah sebenar.
- Jika sync terputus, mulakan sesi semula dengan pilihan yang sama. Fail lengkap yang direkodkan akan diperiksa semula. Fail yang terputus di tengah dipindahkan semula dari awal. Perubahan pilihan boleh membatalkan data sementara percubaan sebelumnya.

## Ujian

Sync dua playlist yang berkongsi satu lagu. Ulang tanpa perubahan. Telefon sepatutnya menunjukkan 0 pemindahan MP3 pada sesi kedua. Tambah satu lagu baharu. Jangkaan ialah New 1. Ubah susunan lagu dalam playlist dan semak urutan pada jam selepas sync.

## Jika sync terhenti

- Waiting Wi-Fi menunjukkan jam belum memasuki proses sync. Semak rangkaian yang disimpan pada jam.
- 1% atau Hello menunjukkan permintaan pertama. Waiting for watch di telefon bermakna permintaan dengan PIN betul belum diterima. Semak IP, PIN, alamat hotspot atau Wi-Fi dan pastikan perkongsian masih aktif. Jika Watch connected muncul, telefon menerima permintaan.
- Page ialah semakan kumpulan 8 lagu. MP3 ialah penukaran pada telefon. Audio ialah muat turun ke jam. List ialah kemas kini playlist. Save ialah pengesahan akhir.
- Semak Diagnostics → Sync. Kod 0 sahaja tidak mengenal pasti punca. Dua cubaan semula dibuat untuk kod 0, timeout, sambungan terputus dan beberapa ralat pelayan. Pembatalan sync oleh sistem jam perlu dimulakan semula oleh pengguna.
