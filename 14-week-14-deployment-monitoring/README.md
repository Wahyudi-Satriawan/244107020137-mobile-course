# Modul 14 — Deployment, Distribusi Beta, & Monitoring Aplikasi
**Aplikasi:** `campus_notify`  
**Mata Kuliah:** Pemrograman Mobile — Semester 5  
**Institusi:** Jurusan Teknologi Informasi — Politeknik Negeri Malang  

---

## 👤 Identitas Mahasiswa

| Atribut | Keterangan |
|:---|:---|
| **Nama** | Wahyudi Satriawan Hamid |
| **NIM** | 244107020137 |
| **Kelas** | TI 3H / Pemrograman Mobile |
| **Program Studi** | D-IV Teknik Informatika |
| **Modul Praktikum** | #14 \| Deployment, Distribusi Beta & Monitoring |
| **Repositori GitHub** | [244107020137-mobile-course](https://github.com/Wahyudi-Satriawan/244107020137-mobile-course) |
| **Direktori Kerja** | `14-week-14-deployment-monitoring/` |
| **Proyek Flutter** | [`campus_notify/`](campus_notify/) |
| **Versi Kandidat Rilis** | `1.2.0+3` (`versionName: 1.2.0`, `versionCode: 3`) |
| **Commit Kandidat Rilis** | [`6596b14`](https://github.com/Wahyudi-Satriawan/244107020137-mobile-course/commit/6596b14) |
| **Rencana Git Release Tag** | `v1.2.0-beta.1` |

---

## 🎯 1. Tujuan Praktikum & Alur Rilis–Monitoring

Praktikum Modul 14 berfokus pada penyiapan kandidat rilis beta aplikasi `campus_notify`, distribusi pengujian internal melalui **Firebase App Distribution**, serta pemantauan stabilitas dan penggunaan tanpa data pribadi menggunakan **Firebase Crashlytics** dan **Firebase Analytics**.

### A. Tujuan Pembelajaran
1. Mengintegrasikan **Firebase Crashlytics** (`FlutterError.onError` dan `PlatformDispatcher.instance.onError`) serta **Firebase Analytics** ke dalam aplikasi Flutter mode `--release`.
2. Menjalankan gerbang kualitas lokal dan membangun artefak kandidat rilis Android ganda (`app-release.apk` dan `app-release.aab`) dengan Semantic Versioning `1.2.0+3`.
3. Mendistribusikan kandidat beta ke perangkat uji fisik melalui **Firebase App Distribution** serta mendokumentasikan keterbatasan konfigurasi *signing* dan ketiadaan akun Google Play Console secara transparan.
4. Memverifikasi pelaporan crash uji dan custom event non-PII pada konsol Firebase sebagai dasar pengambilan keputusan rilis (*hold* atau lanjut).

### B. Alur Kerja Rilis & Monitoring
```mermaid
flowchart LR
    A["Quality Gate Lokal\n(Format, Analyze, 45 Tests)"] --> B["Release Build\n(APK 52.73 MB & AAB 52.5 MB)"]
    B --> C["Firebase App Distribution\n(Rilis Beta 1.2.0+3 APK)"]
    C --> D["Uji Perangkat Fisik\n(Feedback & Crash Test)"]
    D --> E["Telemetry Non-PII\n(Analytics Realtime & Crashlytics)"]
    E --> F["Evaluasi & Keputusan Rilis\n(Hold Ekspansi Publik)"]
```

---

## 📂 2. Struktur Direktori Modul 14

```text
14-week-14-deployment-monitoring/
├── README.md
├── docs/
│   └── release-report.md
├── screenshots/
│   ├── 01-app-distribution-release.png
│   ├── 02-device-beta-test.jpg
│   ├── 03-crashlytics-dashboard.png
│   ├── 04-analytics-dashboard.png
│   └── 05-analytics-realtime.png
└── campus_notify/
    ├── pubspec.yaml                              # Versi 1.2.0+3, firebase_crashlytics, firebase_analytics
    ├── android/
    │   ├── settings.gradle.kts                   # Plugin com.google.firebase.crashlytics 3.0.8
    │   └── app/build.gradle.kts                  # Penerapan plugin crashlytics & signingConfig debug
    ├── lib/
    │   ├── main.dart                             # FlutterError.onError & PlatformDispatcher.instance.onError
    │   ├── core/telemetry_service.dart           # beta_feedback_sent, non-fatal check, triggerTestCrash
    │   └── features/announcements/presentation/pages/home_page.dart  # Menu Uji Beta pada AppBar
    └── test/unit/telemetry_service_test.dart     # 3 unit test baru untuk TelemetryService
```

---

## 📦 3. Ringkasan Kandidat Rilis `1.2.0+3` & Verifikasi

| Komponen | Hasil / Nilai Aktual |
| :--- | :--- |
| **Commit Kandidat Rilis** | `6596b14` (`feat(week-14): add Crashlytics, Analytics telemetry, and beta candidate 1.2.0+3`) |
| **`flutter pub get`** | ✅ Berhasil |
| **`dart format --output=none --set-exit-if-changed`** | ✅ `48` file Dart (`lib`, `test`, `integration_test`), `0 changed` |
| **`flutter analyze --fatal-infos`** | ✅ `No issues found!` |
| **`flutter test`** | ✅ `45/45` test lulus (`All tests passed!`) |
| **Artefak `app-release.aab`** | **52.5 MB** (`55,047,677` bytes) — kandidat rilis lokal (di-ignore Git) |
| **Artefak `app-release.apk`** | **52.73 MB** (`55,292,165` bytes) — didistribusikan via Firebase App Distribution (di-ignore Git) |

> [!IMPORTANT]
> Aplikasi masih menggunakan `signingConfig = signingConfigs.getByName("debug")` pada [`android/app/build.gradle.kts`](campus_notify/android/app/build.gradle.kts#L39) dan didistribusikan sebagai APK via Firebase App Distribution karena belum memiliki akun Google Play Console. File `.aab` disimpan lokal sebagai kandidat rilis.

---

## 📊 4. Ringkasan Integrasi Monitoring & Privasi

* **Firebase Analytics:** Mengirim custom event non-sensitif `beta_feedback_sent` (`screen_name: 'home_page'`, `release_track: 'beta'`) via [`TelemetryService`](campus_notify/lib/core/telemetry_service.dart). Terverifikasi masuk pada **Analytics Realtime** (`1` active user di Indonesia; `beta_feedback_sent = 1`, `app_exception = 1`, `screen_view = 2`, `first_open = 1`, `session_start = 1`, `user_engagement = 1`). Tab *Events* standar masih kosong karena rentang laporannya berakhir pada H-1 (`Nov 11 - Dec 8, 2026`) dan memerlukan waktu agregasi.
* **Firebase Crashlytics:** Handler global `FlutterError.onError` dan `PlatformDispatcher.instance.onError` aktif di [`main.dart`](campus_notify/lib/main.dart#L18-L22). Simulasi crash fatal uji `FirebaseCrashlyticsTestCrash` (`a2.run`, `r8-map-id-9edfb60b098b102cb194c17168480b380a...`) tercatat pada versi `1.2.0` (`1` event, `1` user, *crash-free* `0%` karena crash disengaja pada perangkat uji). Non-fatal `BetaTelemetryCheckException` diimplementasikan dan teruji di unit test, namun tidak tampak pada screenshot Crashlytics karena filter konsol aktif pada `Event type = "Crashes"`.
* **Perangkat Uji:** Samsung Galaxy A52, Android 14
* **Privasi:** Tidak ada email, kata sandi, token autentikasi, token FCM utuh, maupun Gemini API Key yang dikirim ke Analytics/Crashlytics atau di-commit ke Git.

---

## 🖼️ 5. Galeri Bukti Tangkapan Layar

| No | Bukti Pengujian | Tangkapan Layar |
| :---: | :--- | :--- |
| **1** | **Firebase App Distribution (`1.2.0 (3)`)** — Rilis beta diunggah `9 Des 2026 10:21 UTC+7`, `Invited: 1` *(email tester disamarkan)* | ![App Distribution Release](screenshots/01-app-distribution-release.png) |
| **2** | **Perangkat Uji Beta** — `Dashboard Pengumuman`, `FCM Token (Truncated)`, dan `Menu Uji Beta` | ![Device Beta Test](screenshots/02-device-beta-test.jpg) |
| **3** | **Firebase Crashlytics** — `FirebaseCrashlyticsTestCrash` (`a2.run`) pada versi `1.2.0` (`1` crash, `1` user, `0%` crash-free) | ![Crashlytics Dashboard](screenshots/03-crashlytics-dashboard.png) |
| **4** | **Firebase Analytics Dashboard** — `1` active user (`Top Countries: Indonesia`) & rentang historis `Nov 11 - Dec 8, 2026` | ![Analytics Dashboard](screenshots/04-analytics-dashboard.png) |
| **5** | **Firebase Analytics Realtime** — Event `beta_feedback_sent = 1`, `app_exception = 1`, `screen_view = 2`, `first_open = 1`, `session_start = 1`, `user_engagement = 1` | ![Analytics Realtime](screenshots/05-analytics-realtime.png) |

---

## 📄 6. Laporan Lengkap & Keputusan Rilis

👉 **[Buka Laporan Rilis Lengkap (docs/release-report.md)](docs/release-report.md)**

**Keputusan Rilis:** **Tahan (Hold) perluasan distribusi publik / tetap pada pengujian internal terbatas.**  
Alasan utama: `signingConfig` release masih menggunakan *debug key*, menu simulasi crash fatal masih terbuka pada UI `--release` di [`home_page.dart`](campus_notify/lib/features/announcements/presentation/pages/home_page.dart#L86-L103), pengujian baru dilakukan pada 1 perangkat, serta AAB belum melalui validasi Google Play Console. Target perbaikan dijadwalkan pada versi **`1.2.1+4` / `1.2.0+4`** (pengaturan *production keystore*, pembatasan menu uji crash ke mode debug/staging, dan verifikasi lintas perangkat).

---

## 💡 7. Refleksi Singkat

1. **Bukti sebelum perluasan beta:** Lolos *quality gate* (`format`, `analyze`, `test`), memakai *production signing*, bebas menu simulasi crash di UI rilis, dan terbukti stabil pada uji multi-perangkat.
2. **Dasar keputusan rilis:** Bergantung pada metrik *crash-free*, *issue* Crashlytics, kesiapan keamanan build, dan cakupan uji perangkat—bukan sekadar build berhasil.
3. **Data terlarang di monitoring:** Seluruh PII (email, NIM, nama akun) dan kredensial rahasia (token autentikasi, token FCM utuh, API key, password, isi pesan pribadi).

---

## 📚 8. Referensi Resmi Jobsheet #14

1. **Politeknik Negeri Malang.** (2026). *Slide & Jobsheet Praktikum Minggu 14: Deployment, Distribusi Beta & Monitoring*. Jurusan Teknologi Informasi.
2. **Google Flutter Team.** (2026). *Build and release an Android app*. Flutter Documentation. [https://docs.flutter.dev/deployment/android](https://docs.flutter.dev/deployment/android)
3. **Firebase.** (2026). *Firebase App Distribution for Android*. [https://firebase.google.com/docs/app-distribution/android/distribute-console](https://firebase.google.com/docs/app-distribution/android/distribute-console)
4. **Firebase.** (2026). *Get started with Firebase Crashlytics in Flutter*. [https://firebase.google.com/docs/crashlytics/get-started?platform=flutter](https://firebase.google.com/docs/crashlytics/get-started?platform=flutter)
5. **Firebase.** (2026). *Get started with Google Analytics in Flutter*. [https://firebase.google.com/docs/analytics/get-started?platform=flutter](https://firebase.google.com/docs/analytics/get-started?platform=flutter)
6. **Android Developers.** (2026). *Sign your app & Android App Bundle (AAB)*. [https://developer.android.com/studio/publish/app-signing](https://developer.android.com/studio/publish/app-signing)
