# RUNXERA Music 1.0.0 · Android preview

Fork Looptone yang diubah pada 31 Disember 2026. Lesen asal AGPL-3.0 dikekalkan. Lihat LICENSE. Jika mengedarkan APK, sediakan kod sumber sepadan kepada penerima mengikut lesen itu. Logo RUNXERA dibekalkan untuk projek ini.

## Bina APK pada fork GitHub

1. Jika menggunakan ZIP patch, ekstrak kandungannya ke root repo yang sepadan dengan looptone-main.zip. Pastikan folder .github turut disalin. Jika menggunakan ZIP penuh, gunakan kandungan dalam folder runxera-music sahaja.
2. Semak perubahan, commit dan push ke fork sendiri. Buka Actions dalam fork dan aktifkan workflow jika belum aktif.
3. Pilih workflow android, tekan Run workflow dan pilih branch yang mengandungi perubahan. Jika workflow belum muncul, pastikan fail .github/workflows/android.yml berada dalam default branch.
4. Selepas build berjaya, buka Artifacts dan ambil RUNXERA-Music-Android. Ekstrak APK untuk telefon ARM64. Jangan pasang pada jam.
5. Tanpa secrets signing, workflow membina APK debug dengan kunci sementara. Build seterusnya mungkin memerlukan uninstall dan boleh memadam data tempatan. Untuk penggunaan tetap, guna satu kunci sendiri, alias looptone, dan simpan ANDROID_KEYSTORE_BASE64 serta ANDROID_KEYSTORE_PASSWORD di GitHub Actions Secrets. Jangan commit kunci.

## Ujian

- Android menggunakan com.runxera.music dan 127.0.0.1 pada port 4518. Data Looptone asal tidak diimport. Jika pernah membina Looptone secara tempatan, pindahkan folder janaannya apps/native/src-tauri/gen/android ke tempat lain sebelum membina. Arahan tempatan selepas memasang keperluan dalam apps/native/README.md ialah pnpm install --frozen-lockfile kemudian pnpm android:build --debug.
- Semak logo pembukaan, Home, Settings dan About. Uji tema gelap dan cerah. Buka Settings → Garmin Sync. Tandakan playlist, tutup dan buka semula untuk mengesahkan pilihan disimpan.
- FR165 biasa dan FR265 boleh diuji melalui Music Controls semasa audio dimainkan pada telefon. Pilih Control Phone pada FR265. Uji play, pause, next dan previous dengan skrin telefon dikunci. Tiada pemasangan tambahan pada jam untuk ujian ini.
- Preview ini menyimpan pilihan sahaja. Tiada pelayan LAN, pemindahan Wi-Fi atau fail Garmin PRG. Sambungan FR265 dan audio luar talian pada jam belum diuji.
- Sasaran edisi ini ialah Android. Kod paparan dikongsi bersama web dan desktop. Konfigurasi desktop, updater desktop dan laman promosi masih milik projek asal. Gunakan workflow android untuk ujian ini.
