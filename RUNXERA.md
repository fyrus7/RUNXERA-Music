# RUNXERA Music 1.7.0

Versi Android ARM64 untuk kegunaan pasukan. Garmin Sync telah dikeluarkan daripada
aplikasi. Folder garmin dan dokumen RX lama ialah arkib versi terdahulu.

## Eksport MP3

1. Muat turun lagu dalam aplikasi dan tunggu sehingga selesai.
2. Buka Library → Downloaded → Export MP3. Pilih lagu atau Select all.
3. Tekan Save MP3. Biarkan aplikasi terbuka sehingga bilangan berjaya dan gagal dipaparkan.
4. Buka Files → Download → RUNXERA Music. Nama fail menggunakan artis dan tajuk.
   Eksport berulang boleh menghasilkan salinan tambahan.

Eksport memerlukan Android 10 ke atas. WebM dan M4A ditukar kepada MP3 stereo
128 kbps, 44.1 kHz tanpa gambar atau tag. MP3 asal disalin terus. Lagu dalam
aplikasi kekal dan fail yang sudah siap kekal apabila Stop export ditekan.

## Binaan dan ujian

Gunakan workflow android dengan ANDROID_KEYSTORE_BASE64 dan ANDROID_KEYSTORE_PASSWORD
untuk kunci asal (alias looptone). Kekalkan com.runxera.music supaya pemasangan
boleh dikemas kini tanpa membuang koleksi. Jangan sertakan kunci dalam edaran.

1. Gunakan repo private pasukan. Semak dua secrets di Settings → Secrets and variables → Actions.
2. Pastikan branch yang mengandungi kemas kini sudah ada di GitHub. Untuk repo baharu,
   letak fail workflow pada default branch supaya butang Run workflow tersedia.
3. Di Actions → android → Run workflow, pilih branch versi 1.7.0 dan tekan Run workflow.
4. Selepas job apk berjaya, buka Artifacts → RUNXERA-Music-Android.
   Ekstrak RUNXERA-Music-1.7.0.apk. Workflow android tidak membuat GitHub Release.

Uji pemasangan atas 1.6.0, main semula offline, eksport satu dan beberapa lagu,
tajuk sama, hentikan semasa penukaran, ruang tidak cukup dan mainkan MP3 dari Files.
Semak Settings tiada pilihan Garmin Sync. Edarkan bersama sumber, LICENSE dan kredit Looptone.
