# XSTREAM

Aplikasi streaming anime berbasis Flutter untuk Android dan iOS dengan backend API berbasis Animein dan proxy gambar fallback MyAnimeList.

## Fitur

- Beranda dengan carousel, trending, rilis terbaru, episode terbaru, hot, coming soon, dan rekomendasi acak
- Halaman daftar per section (terpisah dari tab pencarian)
- Pencarian dan eksplorasi dengan filter genre, tahun/musim, studio, tipe, dan pengurutan
- Jadwal rilis per hari
- Detail anime, daftar episode, dan season terkait
- Pemutar video (MP4 langsung atau embed), pilihan server/kualitas, dan kecepatan putar
- Login Google, watchlist, favorit, riwayat, dan lanjut tonton
- Komunitas: channel chat, thread, mention, reaksi, title, notifikasi, moderasi
- Nobar: room publik/privat, pemutaran tersinkron, chat dan reaksi
- Proxy gambar (`/api/image`) dengan fallback MyAnimeList API v2 dan cache L1/L2 (Supabase)

### Fitur API / Scraper (backend siap dipakai)

Seluruh endpoint berikut tersedia di `server.js` (parameter `limit` bersifat opsional dan mengikuti batas maksimal dari Animein jika tidak diisi):

- `GET /api/home` — data beranda lengkap (hot, newest, latestEpisodes, popular, waiting, random, trailers, sliders)
- `GET /api/new-releases?limit=&genre=` — daftar rilis terbaru
- `GET /api/latest-episodes?page=1&limit=` — update episode terbaru global
- `GET /api/episode-updater?page=1` — daftar pembaruan episode
- `GET /api/hot?limit=&genre=` — daftar anime hot
- `GET /api/popular-section?limit=&genre=` — daftar anime populer (section)
- `GET /api/random?limit=&genre=` — rekomendasi acak
- `GET /api/trailers?page=1&limit=` — daftar trailer
- `GET /api/genres` & `GET /api/years` — daftar genre dan tahun rilis
- `GET /api/popular?page=0`, `GET /api/search`, `GET /api/explore` — pencarian & eksplorasi
- `GET /api/genre/:genre` & `GET /api/filter/genre/:id` — filter berdasarkan genre
- `GET /api/filter/year/:year?page=1&sort=&season=` — filter berdasarkan tahun dan musim
- `GET /api/filter/studio/:studio?page=1&sort=` — filter berdasarkan studio
- `GET /api/filter/type/:type?page=1&sort=` — filter berdasarkan tipe
- `GET /api/schedule?day=ALL` — jadwal rilis harian (`SENIN`–`MINGGU`, `RANDOM`, atau `ALL`)
- `GET /api/anime/:id`, `GET /api/anime/:id/episodes`, `GET /api/anime/:id/episodes/all` — detail anime dan daftar episode
- `GET /api/episode/:id/stream` & `GET /api/stream?url=...` — sumber & proxy streaming
- `GET /api/setup`, `GET /api/apk-update`, `GET /api/maintenance` — utilitas konfigurasi dan status sumber
- `GET /health` — status server, Supabase cache, dan cooldown MyAnimeList

### Belum berfungsi

- Unduhan offline (baru tampilan)
- Push notification

## Teknologi

- **Aplikasi**: Flutter stable (Dart 3.12+), Dio, Firebase Auth, Supabase, `video_player`, `webview_flutter`, `cached_network_image`
- **Backend API**: Node.js, Express, HTTP/2 (`node:http2`), Supabase REST (cache poster), MyAnimeList API v2 (fallback cover)

## Struktur

```
lib/
  core/       konfigurasi, tema, widget bersama
  data/       model dan API service
  features/   layar per fitur
tool/         script pembuatan proyek iOS
```

## Persiapan

1. **Firebase**: aktifkan Google Sign-In, daftarkan package `com.xstream.app`, lalu simpan `google-services.json` di `android/app/` dan `GoogleService-Info.plist` di `ios/Runner/`. Untuk Android, daftarkan juga SHA-1 dari keystore.
2. **Supabase**: aktifkan Third-Party Auth Firebase (project id `xstream-3faa7`), lalu jalankan `supabase_schema.sql` dan `supabase_storage.sql` di SQL Editor.
3. **Firestore** (komunitas & nobar): buat database, lalu `firebase deploy --only firestore:rules --project xstream-3faa7`. Di Console, buat dokumen `user_roles/<uid kamu>` berisi `role: "super_admin"`, lalu buat channel chat.
4. **API**: sumber data diatur lewat `API_BASE_URL` (default ada di `lib/core/config/app_config.dart`).

## Menjalankan secara lokal

Proyek Android sudah ada di repo. Folder iOS dibuat dengan `tool/setup_ios.sh` (khusus macOS).

```bash
flutter pub get
flutter run \
  --dart-define=SUPABASE_URL=https://xxxx.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=isi_anon_key \
  --dart-define=MEDIA_SUPABASE_URL=https://xxxx.supabase.co \
  --dart-define=MEDIA_SUPABASE_ANON_KEY=isi_anon_key
```

## Build lewat GitHub Actions

Workflow berjalan saat push ke `main` atau dijalankan manual. Hasil build ada di tab Actions, bagian Artifacts.

| Secret | Keterangan |
|---|---|
| `SUPABASE_URL` | URL proyek Supabase |
| `SUPABASE_ANON_KEY` | Anon key Supabase |
| `GOOGLE_SERVICES_JSON` | Opsional, isi `google-services.json` |
| `GOOGLE_SERVICE_INFO_PLIST` | Opsional, isi `GoogleService-Info.plist` |
| `KEYSTORE_BASE64` | Keystore release dalam base64 |
| `KEYSTORE_PASSWORD` | Password keystore |
| `KEY_ALIAS` | Alias key |
| `KEY_PASSWORD` | Password key |

Tanpa keystore, APK ditandatangani dengan debug key sehingga Google Sign-In bisa gagal. File IPA yang dihasilkan belum ditandatangani.

## Disclaimer

XSTREAM hanya antarmuka pemutar dan tidak menyimpan file video. Hak atas konten dimiliki pemilik masing-masing. Pastikan sumber yang digunakan mengizinkan aksesnya.

## Lisensi

[MIT](LICENSE). Lisensi ini berlaku untuk kode, bukan untuk konten yang diputar.
