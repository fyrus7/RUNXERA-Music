# RUNXERA Music 1.3.0 beta untuk FR265

Ekstrak folder apps dan garmin terus ke root repo RUNXERA-Music yang sudah ada ujian audio 1.2.x. Kekalkan fail lain termasuk sampel MP3 sedia ada.

## Android

Build semula melalui Actions → android. Pilihan RX Link Test menggunakan aplikasi berasingan dengan library sendiri. Jika mahu mengemas kini aplikasi utama, gunakan package dan kunci tandatangan yang sama. Jangan uninstall app yang menyimpan library untuk menyelesaikan konflik tandatangan.

## Jam

Jalankan Build-FR265.cmd dalam garmin/rx-audio pada PC yang sama seperti sebelum ini. Salin bin/RXAUDIO.PRG ke GARMIN/APPS dan eject jam. Gunakan kunci lama. Fail PRG dan kunci persendirian tiada dalam patch ini.

## Ujian

1. Pilih satu playlist kecil dengan dua rakaman yang dibenarkan dan sudah dimuat turun dalam app. Beta ini hanya memeriksa folder downloads dalaman app. Ia tidak mengimbas folder Music telefon.
2. Buka Settings → Garmin Sync. Tandakan playlist di bawah, pilih alamat Wi-Fi atau hotspot dan tekan Share playlist. Pemindahan HTTP tidak disulitkan. Gunakan rangkaian peribadi sahaja.
3. Dalam RUNXERA Music pada jam, pilih Sync playlist. Sahkan IP dengan START. UP dan DOWN menukar digit, START maju dan BACK undur. START pada digit keenam PIN memulakan sync.
4. Biarkan app di hadapan dan skrin telefon hidup. Tunggu Ready pada jam. Tekan Stop sharing pada telefon.
5. Matikan Wi-Fi dan putuskan sambungan telefon. Kekalkan earphone Bluetooth pada jam. Semak Track list dan cuba Play offline, Next dan Previous. Semak bahawa kedua-dua rakaman berbunyi.

## Had beta

Sehingga 500 muat turun unik diperiksa mengikut susunan playlist dalam Library. Lima fail MP3 atau M4A pertama membentuk satu senarai. Fail WebM dilangkau. Sambungan M4A sahaja tidak menjamin codec boleh dimainkan. Tiada penukaran format. Ready menunjukkan fail diterima ke cache dan tidak menjamin bunyi.

Sesi tamat selepas 15 minit, lima permintaan salah sebelum sambungan pertama, atau apabila keluar dari halaman. Jika gagal, pilih Refresh dan mulakan sesi baharu. Senarai lama dikekalkan sehingga senarai baharu lengkap. Pastikan ada ruang untuk kedua-duanya semasa sync. Download test masih menguji sampel MP3 secara berasingan.
