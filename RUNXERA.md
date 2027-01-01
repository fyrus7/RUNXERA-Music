# RUNXERA Music+ 1.6.3

Pilih aplikasi jam dalam Settings → Garmin Sync → App on your watch. RUNXERA Music menggunakan PIN enam digit dan port 4519. RUNXERA Player (Connect IQ) menggunakan PIN empat digit dan port 4521. Hanya satu sasaran aktif pada satu masa. PRG RUNXERA Music kekal pada versi 1.6.0.

Android 1.6.1 mengekalkan Garmin Sync dan menggunakan PRG jam 1.6.0. Untuk simpan salinan MP3 pada Android 10 ke atas, buka Library → Downloaded → Export MP3. Pilih lagu yang anda dibenarkan salin, kemudian tekan Save MP3. Fail disimpan dalam `Download/RUNXERA Music`.

## Nota binaan asal 1.6.0

Patch untuk kod v1.5.1, 31 Disember 2026. Android ARM64 dan penyedia muzik Garmin menggunakan ID aplikasi asal. Ujian jam fizikal setakat ini meliputi v1.5.1 pada Forerunner 265. Senarai profil ialah sasaran binaan v1.6.0. Rekodkan ujian setiap model sebelum menandakan sokongan rasmi.

## Pasang patch

1. Simpan perubahan tempatan dalam Git. Ekstrak semua kandungan ZIP di root fork v1.5.1, tempat fail package.json berada. Gabungkan folder termasuk .github dan ganti fail yang sepadan. Semak git diff.
2. Commit dan push perubahan, termasuk garmin/rx-audio/Build-Release.cmd. Fail audio lama apps/native/plugin/android/src/main/res/raw/rx_test.mp3 tidak lagi digunakan. Workflow membuangnya daripada salinan binaan. Folder garmin/rx-link lama tidak diperlukan.
3. Bina APK dan PRG menggunakan kunci sedia ada. Jangan sertakan sebarang kunci dalam repo atau ZIP awam.

## Android

Pilih Actions → android → Run workflow pada branch yang dikemas kini. Workflow memerlukan ANDROID_KEYSTORE_BASE64 dan ANDROID_KEYSTORE_PASSWORD untuk keystore dengan alias looptone. Gunakan keystore yang menandatangani APK terdahulu. Jika kunci tiada, pulihkan sandaran. Aplikasi com.runxera.linktest yang lama berasingan daripada com.runxera.music.

Ambil RUNXERA-Music-Android dari Artifacts. Ekstrak RUNXERA-Music-1.6.3.apk dan uji pemasangan di atas versi lama. Workflow menyemak tandatangan, ID, versi dan status debuggable. Jika Android menolak kemas kini, semak tandatangan dan versi dahulu. Uninstall boleh memadam library.

## Garmin pada Windows

1. Gunakan JDK 21 dan aktifkan SDK dalam Connect IQ SDK Manager. Pasang profil jam yang dikehendaki daripada [senarai profil](RX-AUDIO.md). Pastikan kunci asal ada di %LOCALAPPDATA%\RunxeraMusic\rxlink.der.
2. Klik dua kali garmin\rx-audio\Build-Release.cmd. Skrip menyemak profil terpasang dalam folder Garmin\ConnectIQ\Devices di APPDATA dan LOCALAPPDATA. Jika SDK tidak ditemui, seret folder bin SDK ke atas fail CMD.
3. Untuk satu profil sahaja, jalankan contoh ini di Command Prompt dari folder garmin\rx-audio.

       Build-Release.cmd "" fr965

   Gantikan fr965 dengan ID yang dikehendaki. Pilihan ini turut menulis bin\RXAUDIO.PRG selepas berjaya. Build-FR265.cmd lama memanggil skrip yang sama untuk satu profil.
4. Semak ringkasan dan folder bin\1.6.0-<masa>\public yang dicetak oleh binaan terkini. Setiap ZIP dinamakan mengikut ID profil. Ambil hanya ZIP model yang berjaya dibina dan diuji. Fail dalam folder kerja lain termasuk XML kompilasi tidak perlu diedarkan.
5. Ekstrak ZIP model yang betul. Salin RXAUDIO.PRG dengan nama yang sama ke GARMIN\APPS melalui USB. Putuskan sambungan dengan selamat dan pilih RUNXERA Music di Music Providers. Jangan pasang PRG daripada profil lain.

## Ujian sebelum edaran

- Uji kemas kini tanpa uninstall. Semak library telefon, playlist tersimpan pada jam dan Now Playing.
- Pilih dua playlist dengan satu lagu yang sama. Uji Wi-Fi dan hotspot, PIN salah, sambung selepas terputus dan sync semula tanpa perubahan.
- Matikan Wi-Fi, sambungkan fon telinga ke jam dan uji Play offline, Next, Previous, Pause, Repeat, Shuffle dan paparan metadata.
- Uji Manage Music dengan playlist percubaan. Pastikan lagu yang dikongsi kekal. Uji sync semula dan semak ruang kosong.
- Terbitkan APK bersama ZIP profil yang lulus sahaja. Sediakan kod sumber lengkap bagi versi yang diedarkan, termasuk LICENSE dan kredit Looptone (AGPL-3.0). ZIP patch ini hanya untuk penyelenggara.
- Bagi Connect IQ Store, pilih hanya produk yang lulus ujian dalam manifest, kemudian gunakan Monkey C → Export Project untuk pakej .iq dan ikut panduan https://developer.garmin.com/connect-iq/submit-an-app.

## Perubahan

Menu ujian, audio percubaan, kod status dalaman dan pilihan aplikasi ujian telah dikeluarkan daripada aliran pengguna. Smart Sync asal menggunakan PIN enam digit. Setiap binaan jam disasarkan kepada satu profil untuk pemasangan USB. Had kekal 500 lagu unik dan 20 playlist, tertakluk pada ruang jam.
