# RUNXERA Music 1.1.0 · ujian sambungan FR265

Patch untuk fork Android RUNXERA Music 1.0.0. Perubahan pada 31 Disember 2026. Lesen asal AGPL-3.0 dikekalkan. Kod jam RX Link disertakan dalam folder garmin/rx-link dan dibina berasingan.

## Android

1. Ekstrak patch ke root repo termasuk .github, apps dan garmin. Semak perubahan sebelum commit. Push ke branch utama fork.
2. GitHub → Actions → android → Run workflow. Biarkan pilihan Install a separate RX Link test app ditanda. Pilihan ini menggunakan ID com.runxera.linktest, port dalaman 4520 dan library kosong. Build biasa masih menggunakan com.runxera.music dan port 4518. Workflow menyemak ID ujian sebelum menyerahkan APK.
3. Ambil artifak RUNXERA-Music-Android. Pasang APK RX-Link-Test pada telefon. Jangan padam RUNXERA Music asal jika Android meminta penggantian atau tandatangan tidak sepadan. Build debug baharu mungkin menggunakan kunci baharu.
4. Selesaikan skrin pertama dan buka Settings → Garmin Sync. Benarkan Local network jika diminta. Tekan Refresh. Tiada lagu diperlukan.

## Jam Forerunner 265

1. Di Windows, gunakan Garmin Connect IQ SDK Manager untuk aktifkan SDK dan pasang profil Forerunner 265 (fr265). Pastikan Java tersedia dalam PATH.
2. Masuk ke garmin/rx-link dan jalankan Build-FR265.cmd. Skrip menjana kunci peribadi sekali di %LOCALAPPDATA%\RunxeraMusic\rxlink.der. Simpan di luar repo. Jika SDK tidak dijumpai, jalankan .\Build-FR265.ps1 -SdkBin "C:\lokasi-sdk\bin" dalam PowerShell. Parameter -KeyPath menerima kunci pembangun DER sendiri. Jika Windows menyekat skrip, gunakan VS Code dengan extension Monkey C dan pilih Build for Device → fr265 pada folder projek ini.
3. Sambung jam melalui USB. Salin hanya bin\RXLINK.PRG ke GARMIN\APPS. Cabut dengan selamat. Buka RX Link dari senarai aplikasi jam. Ini app ujian sementara. Ia tidak muncul dalam Music Providers.
4. Untuk buang selepas ujian, sambung semula melalui USB dan gunakan Garmin Express → IQ Apps → RX Link → X → Sync.

## Buat dua ujian

- Wi-Fi rumah. Simpan rangkaian yang sama pada jam dan sambungkan telefon. Elakkan Wi-Fi tetamu yang mengasingkan peranti. Dalam tab Wi-Fi, pilih IPv4 Wi-Fi telefon.
- Hotspot. Hentikan ujian pertama. Aktifkan hotspot 2.4 GHz dengan kata laluan pada telefon dan simpan rangkaian itu pada jam. Pastikan jam tidak memilih Wi-Fi rumah semasa sync. Pilih tab Hotspot, Refresh dan pilih IP hotspot. Nama interface berbeza ikut model. Tab hanya memberi panduan, tidak menukar rangkaian sistem.
- Tekan Start test pada telefon. Biarkan skrin ini terbuka. Pada jam masukkan IP telefon menggunakan UP/DOWN untuk ubah digit, START untuk ke digit seterusnya dan BACK untuk kembali. Contoh 192.168.1.8 dimasukkan sebagai 192.168.001.008. Semak IP, kemudian tekan START untuk memulakan sync. Pada ujian kedua tekan UP dari skrin keputusan untuk ubah IP.
- Buka semula RX Link selepas sync. Kod empat digit baharu mesti sama dengan kod pada telefon bagi setiap ujian. Catat kod status atau mesej ralat dan bilangan permintaan jika gagal. Tekan Stop test. Pelayan juga berhenti apabila keluar dari halaman atau selepas lima minit.
- Jika gagal, uji dari pelayar peranti lain di rangkaian sama dengan http://IP-TELEFON:4519/rx/test menggunakan IP sebenar tanpa sifar tambahan. Jika kod keluar di pelayar sahaja, laluan ke telefon berfungsi untuk peranti itu. Permintaan pelayar turut dikira pada telefon, jadi mulakan sesi baharu sebelum menguji jam.

## Had ujian

HTTP tempatan pada port 4519 hanya menjawab dengan nombor protokol dan kod rawak. Kod ini untuk membandingkan respons sahaja dan bukan pengesahan identiti. Tiada metadata, fail muzik atau token dikongsi. Gunakan rangkaian dipercayai. Kejayaan mengesahkan permintaan JSON sahaja. Pemindahan audio, pemasangan Music Provider dan main balik luar talian masih belum tersedia.

Ujian pembangunan meliputi UI dengan respons simulasi, pelayan Java melalui loopback, semakan TypeScript, ujian Vitest dan kompilasi Monkey C generik. APK baharu, profil peranti fr265, skrip Windows dan rangkaian sebenar masih perlu diuji.
