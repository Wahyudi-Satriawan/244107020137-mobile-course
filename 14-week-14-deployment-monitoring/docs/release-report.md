# Laporan Rilis Beta, Distribusi Internal, & Monitoring Telemetri (Minggu 14)

**Modul:** #14 | Deployment, Distribusi Beta & Monitoring  
**Aplikasi:** `campus_notify` (`com.example.campus_notify`)  
**Penyusun:** Wahyudi Satriawan Hamid (NIM: 244107020137)  
**Kelas / Prodi:** TI 3H — D-IV Teknik Informatika, Politeknik Negeri Malang  
**Subdirektori Proyek:** [`campus_notify/`](../campus_notify/)  
**Dokumentasi Induk:** [`README.md`](../README.md)

---

## 1. Identitas Kandidat Rilis & Verifikasi Prarilis Lokal

### A. Metadata Kandidat Rilis
| Atribut | Nilai Terverifikasi |
| :--- | :--- |
| **Nama Aplikasi / Package** | `campus_notify` (`com.example.campus_notify`) |
| **Versi Kandidat Rilis** | `1.2.0+3` (`versionName`: `1.2.0`, `versionCode`: `3`) |
| **Versi Baseline Sebelumnya** | `1.1.0+2` (Modul 13 — CI/CD dan Otomatisasi) |
| **Commit Kandidat Rilis** | [`6596b14`](https://github.com/Wahyudi-Satriawan/244107020137-mobile-course/commit/6596b14) (`feat(week-14): add Crashlytics, Analytics telemetry, and beta candidate 1.2.0+3`) |
| **Rencana Git Release Tag** | `v1.2.0-beta.1` |
| **SDK & Toolchain** | Flutter `3.47.1` (`stable`), Dart `3.13.1`, AGP `9.1.0`, Kotlin `2.4.0` |
| **Dependensi Telemetry Baru** | `firebase_crashlytics: ^5.4.1`, `firebase_analytics: ^12.6.1`, Gradle Crashlytics plugin `3.0.8` |

### B. Hasil Verifikasi Prarilis Lokal
Seluruh pemeriksaan prarilis dijalankan langsung pada direktori [`14-week-14-deployment-monitoring/campus_notify/`](../campus_notify/):

| Tahap Verifikasi | Perintah | Hasil Aktual |
| :--- | :--- | :--- |
| **Resolusi Dependensi** | `flutter pub get` | ✅ Berhasil tanpa konflik dependensi |
| **Pemeriksaan Format Kode** | `dart format --output=none --set-exit-if-changed lib test integration_test` | ✅ `48` file Dart diperiksa, `0` perubahan format |
| **Analisis Statis Ketat** | `flutter analyze --fatal-infos` | ✅ `No issues found!` |
| **Pengujian Unit & Widget** | `flutter test` | ✅ `45/45` test lulus (42 test baseline + 3 test baru pada [`telemetry_service_test.dart`](../campus_notify/test/unit/telemetry_service_test.dart)) |

> [!NOTE]
> Pada lingkungan Windows, pemanggilan `dart format .` dari root `campus_notify/` memicu `PathNotFoundException` saat melintasi path panjang artefak sementara di dalam `build/app/intermediates/`. Seluruh 48 file sumber dan pengujian diverifikasi langsung melalui target direktori `lib`, `test`, dan `integration_test`.

### C. Artefak Biner Lokal (Di-ignore dari Git)
Kompilasi mode rilis (`flutter build apk --release` dan `flutter build appbundle --release`) menghasilkan artefak lokal berikut yang dikecualikan dari kontrol versi oleh [`.gitignore`](../campus_notify/.gitignore):

| Artefak | Ukuran Aktual | Path Lokal | Status Git |
| :--- | :---: | :--- | :---: |
| **`app-release.aab`** | **52.5 MB** (`55,047,677` bytes) | `campus_notify/build/app/outputs/bundle/release/app-release.aab` | Di-ignore |
| **`app-release.apk`** | **52.73 MB** (`55,292,165` bytes) | `campus_notify/build/app/outputs/flutter-apk/app-release.apk` | Di-ignore |
| **`mapping.txt` (R8)** | 21.3 MB (`22,337,470` bytes) | `campus_notify/build/app/outputs/mapping/release/mapping.txt` | Di-ignore |
| **`native-debug-symbols.zip`** | 26.6 MB (`27,929,834` bytes) | `campus_notify/build/app/outputs/native-debug-symbols/release/native-debug-symbols.zip` | Di-ignore |

Metadata pada `build/app/outputs/apk/release/output-metadata.json` mengonfirmasi varian `release` dengan `applicationId: com.example.campus_notify`, `versionCode: 3`, dan `versionName: 1.2.0`.

---

## 2. Distribusi Pengujian Internal & Keterbatasan

### A. Jalur Distribusi: Firebase App Distribution (APK)
Distribusi kandidat beta `1.2.0+3` menggunakan **Firebase App Distribution** dengan mengunggah berkas `app-release.apk`. Pemilihan jalur ini didasarkan pada kondisi aktual berikut:
1. Belum tersedia akun **Google Play Console** aktif untuk mengelola *Internal Testing Track* maupun mengaktifkan *App Signing by Google Play*.
2. Pengunggahan format `.aab` melalui Firebase App Distribution mensyaratkan tautan proyek Firebase ke akun Google Play Console yang terverifikasi, sehingga `.aab` (`55,047,677` bytes) disimpan sebagai artefak kandidat rilis lokal sementara distribusi ke perangkat uji memakai `.apk`.

### B. Keterbatasan Konfigurasi Build Saat Ini
Secara transparan, blok `buildTypes.release` pada [`android/app/build.gradle.kts`](../campus_notify/android/app/build.gradle.kts#L35-L41) masih menggunakan konfigurasi penandatanganan debug:
```kotlin
buildTypes {
    release {
        signingConfig = signingConfigs.getByName("debug")
    }
}
```
Konfigurasi ini memadai untuk memverifikasi build `--release` (R8 minification + tree-shaking) pada pengujian internal privat, tetapi **tidak memenuhi syarat publikasi Google Play Store** dan memiliki risiko integritas sertifikat apabila artefak didistribusikan di luar tester internal.

### C. Bukti Rilis Firebase App Distribution
![Rilis Firebase App Distribution 1.2.0 (3)](../screenshots/01-app-distribution-release.png)  
*Gambar 1: Rilis `1.2.0 (3)` pada Firebase App Distribution (`December 9, 2026 at 10:21:28 AM UTC+7`, `Invited: 1`, `Accepted: 0`, `Downloaded: 0`, `Feedback: 0`). Alamat email pribadi tester pada daftar Testers telah disamarkan.*

---

## 3. Pengujian Perangkat & Verifikasi Telemetry

### A. Pengujian Aplikasi pada Perangkat Fisik
* **Perangkat & Sistem Operasi:** Samsung Galaxy A52, Android 14
* **Fungsionalitas Terverifikasi di UI:** Aplikasi berjalan dalam mode `--release`, menampilkan `Dashboard Pengumuman`, kartu `FCM Token (Truncated)` dengan nilai terpotong `c5cY8bw5SBWr...` (12 karakter pertama via `truncateToken()` pada [`format.dart`](../campus_notify/lib/core/format.dart#L8-L13)), daftar pengumuman kampus, tombol `Tanya AI` & `Catatan`, serta menu titik tiga `Menu Uji Beta` pada sudut kanan atas `AppBar` ([`home_page.dart`](../campus_notify/lib/features/announcements/presentation/pages/home_page.dart#L86-L103)).

![Pengujian Aplikasi Campus Notify di Perangkat Uji](../screenshots/02-device-beta-test.jpg)  
*Gambar 2: Tampilan `Dashboard Pengumuman` pada perangkat uji menampilkan token FCM terpotong (`c5cY8bw5SBWr...`) dan menu aksi beta di `AppBar`.*

### B. Verifikasi Firebase Analytics
1. **Instrumentasi Event Non-Sensitif:**  
   Pada [`TelemetryService.logBetaFeedback()`](../campus_notify/lib/core/telemetry_service.dart#L34-L42), aplikasi mencatat custom event `beta_feedback_sent` dengan parameter:
   * `screen_name`: `'home_page'` (asal layar pemicu aksi uji).
   * `release_track`: `'beta'` (penanda kanal pengujian beta).  
   Event ini merepresentasikan konfirmasi pengiriman umpan balik/telemetri beta oleh penguji tanpa membawa identitas akun maupun isi teks bebas.

2. **Bukti Analytics Dashboard & Realtime:**  
   * **Analytics Dashboard (`Firebase overview`):** Kartu *Realtime* mencatat `ACTIVE USERS IN LAST 30 MINUTES: 1` dengan *Top Countries*: **Indonesia (`1`)**, sementara metrik historis pada rentang `Last 28 days (Nov 11 - Dec 8, 2026)` masih bernilai `0` / `No data available`.
   * **Analytics Realtime (`Realtime overview`):** Menampilkan `ACTIVE USERS IN LAST 30 MINUTES: 1` (`ACTIVE USERS IN LAST 5 MINUTES: 0`) dan rincian event berikut:

| Nama Event | Jumlah Tercatat (Realtime) | Keterangan Sumber |
| :--- | :---: | :--- |
| `screen_view` | `2` | Event otomatis perpindahan layar Firebase Analytics |
| `app_exception` | `1` | Event pengecualian aplikasi saat simulasi crash uji |
| `beta_feedback_sent` | `1` | Custom event non-PII dari [`TelemetryService.logBetaFeedback()`](../campus_notify/lib/core/telemetry_service.dart#L34-L42) |
| `first_open` | `1` | Pembukaan perdana aplikasi pada perangkat uji (*Key event*: `1`) |
| `session_start` | `1` | Awal sesi aktif pengguna |
| `user_engagement` | `1` | Pencatatan keterlibatan aktif sesi |

3. **Alasan Tab *Events* Standar Belum Menampilkan Data:**  
   Laporan historis pada tab *Events* dan kartu harian *Firebase overview* menggunakan agregasi harian dengan batas tanggal hingga H-1 (`Nov 11 - Dec 8, 2026`), sedangkan pengujian dijalankan pada tanggal berjalan `9 Desember 2026`. Karena adanya jeda pemrosesan batch (*aggregation latency*, umumnya beberapa jam hingga 24 jam) serta jendela pelaporan hingga H-1, event hari berjalan belum tampil di tab *Events* standar walaupun sudah masuk seketika di *Realtime*.

![Dashboard Firebase Analytics](../screenshots/04-analytics-dashboard.png)  
*Gambar 3: Firebase Analytics Dashboard menunjukkan `1` active user (`Top Countries: Indonesia`) dan metrik historis `Nov 11 - Dec 8, 2026` masih kosong sebelum agregasi harian.*

![Firebase Analytics Realtime](../screenshots/05-analytics-realtime.png)  
*Gambar 4: Firebase Analytics Realtime mencatat `beta_feedback_sent = 1`, `app_exception = 1`, `screen_view = 2`, `first_open = 1`, `session_start = 1`, dan `user_engagement = 1`.*

### C. Verifikasi Firebase Crashlytics
1. **Konfigurasi Global Error Handler:**  
   Pada [`lib/main.dart`](../campus_notify/lib/main.dart#L18-L22), aplikasi memasang dua handler fatal tingkat global setelah `Firebase.initializeApp()`:
   * `FlutterError.onError = FirebaseCrashlytics.instance.recordFlutterFatalError;` untuk menangkap galat pada kerangka kerja widget/Flutter.
   * `PlatformDispatcher.instance.onError` yang memanggil `FirebaseCrashlytics.instance.recordError(error, stack, fatal: true)` untuk menangkap galat asinkron di luar zona Flutter.
2. **Hasil Crash Fatal Uji pada Konsol Crashlytics:**  
   Pemicuan melalui dialog konfirmasi `Simulasi Crash Fatal` (`TelemetryService.triggerTestCrash()` -> `crashlytics.crash()`) tercatat di Firebase Crashlytics (`Last 7 days Dec 3 – Dec 9`, filter aktif `Event type = "Crashes"` dan `Issue state = "Open"`):
   * **Metrik Konsol:** `Crash-free users: 0%`, `Crash-free sessions: 0%`, `Trends` (`Dec 09`): `Crashes: 1`, `Users: 1`. Nilai `0%` disebabkan seluruh sesi pengujian berasal dari 1 perangkat uji yang sengaja dipicu crash fatal.
   * **Detail Issue:** `Fresh issue` pada versi `1.2.0 – 1.2.0` (`Events: 1`, `Users: 1`), stack trace R8 terobfuskasi **`a2.run`**, subtitle **`io.flutter.plugins.firebase.crashlytics.FirebaseCrashlyticsTestCrash - This is a test crash caused by callin...`**, disertai penanda mapping R8 **`r8-map-id-9edfb60b098b102cb194c17168480b380a...`**.
3. **Status Non-Fatal `BetaTelemetryCheckException`:**  
   Secara kode, [`TelemetryService.recordNonFatalCheck()`](../campus_notify/lib/core/telemetry_service.dart#L45-L55) mengirimkan `BetaTelemetryCheckException` (`reason: 'beta_telemetry_manual_check'`, `fatal: false`) dan perilaku penerusannya telah terverifikasi pada [`telemetry_service_test.dart`](../campus_notify/test/unit/telemetry_service_test.dart#L92-L95). Pada bukti tangkapan layar Crashlytics yang tersedia (`03-crashlytics-dashboard.png`), filter konsol masih berada pada `Event type = "Crashes"`, sehingga entri non-fatal `BetaTelemetryCheckException` **tidak tampak pada tangkapan layar tersebut**.

![Dashboard Firebase Crashlytics](../screenshots/03-crashlytics-dashboard.png)  
*Gambar 5: Firebase Crashlytics menampilkan `FirebaseCrashlyticsTestCrash` (`a2.run`, `r8-map-id-9edfb60b098b102cb194c17168480b380a...`) pada versi `1.2.0` dengan `1` event dan `1` user.*

### D. Verifikasi Kepatuhan Privasi
Berdasarkan inspeksi [`TelemetryService`](../campus_notify/lib/core/telemetry_service.dart), [`main.dart`](../campus_notify/lib/main.dart), dan [`AiService`](../campus_notify/lib/ai/ai_service.dart):
* Tidak ada alamat email mahasiswa/tester, kata sandi, token autentikasi, token FCM utuh, maupun Gemini API Key (`ai_api_key` tersimpan di `FlutterSecureStorage`) yang dikirim ke Analytics atau Crashlytics.
* Parameter event Analytics hanya berupa metadata kategorikal (`screen_name`, `release_track`).

---

## 4. Temuan, Dampak, Keputusan Rilis, & Langkah Berikutnya

### A. Ringkasan Temuan & Dampak

| No | Temuan Aktual | Dampak terhadap Keamanan / Kualitas Rilis |
| :---: | :--- | :--- |
| **1** | `buildTypes.release` masih memakai `signingConfigs.getByName("debug")` | Biner `.apk`/`.aab` akan ditolak oleh Google Play Store dan berisiko terhadap integritas penandatanganan jika keluar dari lingkup uji internal. |
| **2** | Menu `Simulasi Crash Fatal` & `Kirim Error Non-Fatal` masih tersedia di UI `--release` (`HomePage`) | Tester atau pengguna beta dapat memicu *forced crash* secara tidak sengaja, menurunkan *crash-free rate* secara artifisial dan mengganggu alur pakai. |
| **3** | Artefak `app-release.aab` belum diuji via Google Play Console | Validasi bundle dinamis, *App Signing by Google Play*, dan kompatibilitas distribusi toko aplikasi belum teruji. |
| **4** | Stack trace Crashlytics masih tampil terobfuskasi (`a2.run`) dengan `r8-map-id` | Memperlambat analisis *root cause* apabila terjadi crash nyata, sehingga pengelolaan/verifikasi unggah `mapping.txt` R8 dan simbol Dart perlu dipastikan untuk setiap rilis. |
| **5** | Uji fisik baru dilakukan pada 1 perangkat (`1 user`) dan laporan historis Analytics tertunda hingga H-1 | Belum ada bukti stabilitas lintas variasi OS/vendor Android, serta pemantauan pascarilis hari pertama harus bertumpu pada *Analytics Realtime* dan *Crashlytics*. |

### B. Keputusan Rilis
**Keputusan:** **TAHAN (HOLD) perluasan distribusi publik — pertahankan hanya pada pengujian internal terbatas.**

**Dasar Keputusan Berbasis Bukti:**
1. Sertifikat penandatanganan rilis masih menggunakan *debug keystore* (`android/app/build.gradle.kts:39`).
2. Kontrol pemicu crash fatal (`Simulasi Crash Fatal (Perangkat Uji)`) masih terbuka pada menu `AppBar` di build `--release`.
3. Pengujian baru mencakup 1 perangkat (`Crash-free users: 0%` akibat simulasi crash fatal uji), belum mencakup filter *Non-fatals* di konsol Crashlytics, serta belum melalui validasi `.aab` di Play Console.

### C. Langkah Berikutnya (Target Perbaikan: `1.2.1+4` / `1.2.0+4`)
1. Membuat *production upload keystore* (`upload-keystore.jks`), mengamankan kredensial via `key.properties` lokal (di-ignore Git) dan GitHub Secrets untuk pipeline CI/CD, lalu mengonfigurasi `signingConfigs.release` di Gradle.
2. Membatasi menu `Menu Uji Beta` (khususnya `Simulasi Crash Fatal`) hanya untuk mode debug/staging (`kDebugMode` atau flavor khusus) sebelum memperluas ke *closed beta* eksternal.
3. Menguji ulang skenario non-fatal `BetaTelemetryCheckException` dan memverifikasi kemunculannya pada filter `Event type = "Non-fatals"` di Firebase Crashlytics, sekaligus memverifikasi deobfuskasi simbol R8/Dart.
4. Melakukan pengujian pada minimal 2–3 perangkat fisik dengan versi Android berbeda setelah masa agregasi H+1 tab *Events* Analytics tersedia.

---

## 5. Penggunaan AI, Sanitasi Log, & Verifikasi

### A. Pemanfaatan AI
Asisten AI (Gemini & Antigravity) dimanfaatkan selama pengerjaan Modul 14 untuk:
* Menyusun struktur [`TelemetryService`](../campus_notify/lib/core/telemetry_service.dart) yang aman dipanggil pada unit test tanpa inisialisasi Firebase maupun saat runtime.
* Menambahkan handler `FlutterError.onError` dan `PlatformDispatcher.instance.onError` pada [`main.dart`](../campus_notify/lib/main.dart) serta konfigurasi plugin Gradle Crashlytics pada [`settings.gradle.kts`](../campus_notify/android/settings.gradle.kts) dan [`app/build.gradle.kts`](../campus_notify/android/app/build.gradle.kts).
* Mengkurasi tangkapan layar, menyamarkan data sensitif visual, serta menyusun dokumentasi laporan rilis berdasarkan fakta teramati.

### B. Sanitasi Log & Perlindungan Rahasia
* Seluruh berkas sensitif (`android/app/google-services.json`, `android/local.properties`, potensi `key.properties`, `*.jks`, `*.keystore`) tetap dikecualikan dari Git melalui `.gitignore`.
* Alamat email pribadi tester, token FCM utuh, dan Gemini API Key tidak pernah dituliskan ke log dokumentasi, repositori, maupun payload telemetri.
* Email tester yang sempat tampak pada `01-app-distribution-release.png` telah ditutup/disamarkan secara visual sebelum file disiapkan untuk commit.

### C. Verifikasi Saran AI
Setiap konfigurasi yang dibantu AI diverifikasi melalui eksekusi nyata dan pencocokan bukti konsol:
1. Pemeriksaan statis dan tes otomatis (`dart format`, `flutter analyze --fatal-infos` -> `No issues found`, `flutter test` -> `45/45 passed`).
2. Kompilasi penuh `--release` (`app-release.apk` dan `app-release.aab`) tanpa error Gradle/R8.
3. Instalasi APK rilis pada perangkat Android fisik, eksekusi menu beta, dan pengecekan langsung hasil telemetri pada Firebase App Distribution, Crashlytics, dan Analytics Realtime.

---

## 6. Refleksi Pembelajaran Modul 14

1. **Bukti apa yang wajib ada sebelum memperluas distribusi beta ke lebih banyak pengguna?**  
   Build `--release` harus lolos seluruh *quality gate* (`format`, `analyze`, `test`), ditandatangani dengan *production keystore*, bebas dari tombol pemicu crash paksa di UI rilis, telah diuji pada lebih dari satu perangkat fisik pada skenario inti, dan terbukti mengirim telemetri non-PII ke Analytics Realtime serta Crashlytics dengan kondisi sesi normal tanpa crash tak terduga.
2. **Apa dasar keputusan untuk menahan atau melanjutkan rilis?**  
   Keputusan didasarkan pada bukti objektif: nilai *crash-free users/sessions*, daftar *issue* terbuka pada Crashlytics, kesiapan keamanan build (*release signing* dan isolasi fitur debug), serta kelengkapan cakupan perangkat uji. Build yang sekadar berhasil dikompilasi tidak boleh langsung diperluas jika *blocker* keamanan atau stabilitas masih terbuka.
3. **Data apa yang tidak boleh dikirim ke layanan monitoring (Analytics & Crashlytics)?**  
   Seluruh data pengenal pribadi (PII) dan kredensial sensitif: alamat email, NIM/identitas pribadi, kata sandi, token sesi (`access/refresh token`), token FCM utuh, API key (seperti Gemini API Key), serta isi catatan atau percakapan pribadi pengguna di dalam parameter event maupun log error.
