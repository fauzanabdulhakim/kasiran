# Panduan Kontribusi (Contributing Guide)

Terima kasih atas ketertarikan Anda untuk berkontribusi pada **Kasiran POS**! Semua kontribusi—baik laporan bug, perbaikan keamanan, pengujian, dokumentasi, maupun fitur baru—sangat kami hargai.

## Prasyarat Lingkungan

- Flutter SDK `>= 3.50.0` (channel `stable`)
- Dart SDK `^3.14.0`
- Git

## Alur Kontribusi

1. **Fork** repositori ini dan buat branch baru dari `main`:
   ```bash
   git checkout -b feat/nama-fitur
   # atau
   git checkout -b fix/nama-perbaikan
   ```
2. Pastikan kode mengikuti standar proyek:
   - Arsitektur **MVVM + Provider** dan *Clean Code*.
   - Komentar kode, pesan UI, dan dokumentasi menggunakan **Bahasa Indonesia** yang jelas.
   - Gunakan *parameterized query* untuk seluruh akses SQLite (`sqflite`) dan jangan pernah menaruh rahasia/kredensial/path lokal di dalam kode atau dokumentasi.
3. Tambahkan atau perbarui unit/widget test di folder `test/` untuk setiap perubahan logika bisnis atau perbaikan bug.
4. Pastikan pemeriksaan kualitas lulus tanpa error maupun warning sebelum membuat Pull Request:
   ```bash
   flutter analyze
   flutter test
   ```
5. Ajukan **Pull Request** ke branch `main` dengan penjelasan perubahan, alasan, dan bukti pengujian (screenshot bila mengubah UI).

## Aturan Keamanan Kontribusi

- **Dilarang keras** menyertakan file kredensial atau kunci penandatanganan (`*.jks`, `*.keystore`, `key.properties`, `.env`, `google-services.json`, `GoogleService-Info.plist`, API key, token, atau data pribadi).
- Jangan mengubah identitas aplikasi (`com.zantech.kasiran`) atau file konfigurasi produksi kecuali diminta secara khusus.

## Lisensi Kontribusi

Dengan mengajukan Pull Request ke repositori ini, Anda menyetujui bahwa kontribusi Anda akan dilisensikan di bawah **GNU General Public License v3.0 (GPL-3.0)** sesuai file [LICENSE](LICENSE).
