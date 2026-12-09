# Laporan Security Review & Verifikasi Kode (Minggu 15)

**Modul:** #15 | Secure Mobile Development (OWASP Mobile Top 10 2024)  
**Aplikasi:** `campus_notify` (`com.example.campus_notify`, v`1.2.0+3`)  
**Penyusun:** Wahyudi Satriawan Hamid (NIM: `244107020137`)  
**Kelas / Prodi:** TI 3H — D-IV Teknik Informatika, Politeknik Negeri Malang  
**Subdirektori Proyek:** [`campus_notify/`](../campus_notify/)  
**Dokumentasi Induk:** [`README.md`](../README.md)

---

## 1. Metodologi Review Keamanan

Audit dilakukan secara bertahap dan berbasis bukti pada salinan baseline proyek Week 14 di `15-week-15-secure-mobile-development/campus_notify/`:
1. **Inventaris Aset & Higiene Repositori:** Pemeriksaan struktur direktori, `.gitignore`, serta status pelacakan Git (`git ls-files` dan `git status --ignored`).
2. **Audit Dependensi (*Supply Chain* / OWASP M2):** Pemeriksaan `pubspec.yaml` dan eksekusi `flutter pub outdated`.
3. **Review Statis Kode & Pola Sensitif:** Pencarian pola case-insensitive di `lib/` (`api_key`, `apikey`, `secret`, `password`, `token`, `http://`, `https://`, `bearer`, `firebase`, `String.fromEnvironment`), disertai inspeksi manual untuk memisahkan temuan valid dari *false positive*.
4. **Inspeksi Konfigurasi Android & Build:** Pemeriksaan `AndroidManifest.xml`, `build.gradle.kts`, konfigurasi jaringan, dan aturan ProGuard/R8.
5. **Implementasi *Hardening* & Pengujian Negatif:** Perbaikan terukur dan penambahan unit test keamanan serta regresi (`flutter analyze --fatal-infos`, `flutter test`, dan `flutter build apk --release --obfuscate --split-debug-info=build/symbols`).

---

## 2. Ringkasan Audit Dependensi & Pola Sensitif

### A. Hasil Audit Dependensi (`flutter pub outdated`)
* **Paket *Discontinued*:** **`0`** paket (tidak ada dependensi langsung maupun transitif yang berstatus discontinued).
* **Paket *Up-to-Date*:** `dio` (`^5.11.1`), `flutter_secure_storage` (`^11.2.0`), `path` (`^1.9.1`), `http` (`^1.6.0`), dan `flutter_lints` (`^6.0.0`).
* **Paket *Outdated* (`10` dari `14` direct dependencies, `33` total termasuk transitif di `pubspec.lock`, `20` tertahan constraint):**
  * Pembaruan *major* tersedia pada `cached_network_image` (`3.4.1` → `4.1.1`), `cupertino_icons` (`1.0.9` → `2.0.0`), `firebase_core` (`4.15.2` → `5.2.0`), `firebase_crashlytics` (`5.4.1` → `6.1.0`), `firebase_analytics` (`12.6.1` → `13.1.0`), `firebase_messaging` (`16.7.0` → `17.1.0`), dan `flutter_local_notifications` (`22.3.1` → `23.0.4`).
  * Pembaruan *minor/patch* tersedia pada `flutter_riverpod` (`3.4.3` → `3.5.0`), `go_router` (`18.0.2` → `18.2.0`), dan `sqflite` (`2.4.4+2` → `2.4.6`).
  * **Keputusan:** Versi paket dipertahankan sesuai constraint `pubspec.yaml` demi menjaga kompatibilitas API lintas modul (termasuk integrasi plugin Firebase dan Kotlin Gradle Plugin) tanpa breaking changes pada sprint hardening ini.

### B. Hasil Audit Pola Sensitif & Pemisahan *False Positive*
* **Tidak ditemukan API key atau secret produksi asli** yang ter-hardcode di dalam `lib/`.
* **Penggunaan `print()`, `debugPrint()`, `developer.log()` sebelum hardening:** `0` hasil di `lib/`.
* **Pemisahan *False Positive* dari hasil pencarian pola:**
  * `lib/ai/ai_service.dart`: konstanta nama key `apiKeyStorageKey = 'ai_api_key'` serta method `saveApiKey`/`getApiKey`/`deleteApiKey` (bukan nilai rahasia).
  * `lib/features/ai_chat/presentation/pages/chat_screen.dart`: `hintText: 'AIzaSy...'` pada `InputDecoration` hanyalah placeholder UI untuk format input pengguna, bukan kunci API valid.
  * `lib/core/storage/token_store.dart` & `lib/features/announcements/presentation/widgets/fcm_token_card.dart`: nama kelas, key konstan (`_accessKey`, `_refreshKey`), dan UI penampil token FCM terpotong (`truncateToken`, 12 karakter).
  * `lib/features/auth/domain/...` & `lib/features/auth/presentation/pages/login_page.dart`: nama parameter `password` dan label input `'Password'`.
  * `lib/main.dart` & `lib/core/telemetry_service.dart`: import SDK Firebase dan label snackbar `'Feedback beta terkirim ke Firebase Analytics.'`.
* *(Catatan temuan higiene repo di luar Week 15: hasil `git ls-files` pada root mencatat file `11-week-11-performance-optimization/android/app/google-services.json` sempat ter-track pada modul minggu ke-11, sehingga di Week 15 aturan `.gitignore` diperkuat dan folder week lain dibiarkan utuh sesuai batasan ruang lingkup).*

---

## 3. Daftar Temuan Keamanan (`SEC-001` s.d. `SEC-006`)

### Ringkasan Tabel Temuan

| ID | Temuan | Kategori OWASP 2024 | Severity | Status |
| :--- | :--- | :---: | :---: | :---: |
| **`SEC-001`** | Gemini API Key dikirim lewat query URL (`?key=...`) & raw error dibocorkan ke exception/UI | `M1`, `M5`, `M6` | **High** | Diperbaiki |
| **`SEC-002`** | `TokenStore.clear()` memanggil `deleteAll()` & `AndroidOptions` tidak dikonfigurasi eksplisit | `M1`, `M9` | **High** | Diperbaiki |
| **`SEC-003`** | Pre-fill email/password dummy di `LoginPage` tanpa guard & eksposur raw `$e` di UI | `M1`, `M6`, `M8` | **Medium** | Diperbaiki |
| **`SEC-004`** | Menu Uji Beta (Simulasi Crash Fatal) terbuka di release & `API_BASE_URL` tanpa `--dart-define`/timeout | `M5`, `M8` | **Medium** | Diperbaiki |
| **`SEC-005`** | AndroidManifest mengizinkan backup default & `build.gradle.kts` belum mengaktifkan R8/ProGuard & obfuscation | `M5`, `M7`, `M8`, `M9` | **High** | Diperbaiki |
| **`SEC-006`** | `.gitignore` belum eksplisit menutup `.env*`/`build/symbols/`/`key.properties` & ketiadaan `LogRedactor` | `M1`, `M6`, `M8` | **Medium** | Diperbaiki |

### Rincian Setiap Temuan

#### `SEC-001` — Pengiriman API Key di URL Query & Eksposur Error Mentah pada Layanan AI
* **Kategori OWASP:** `M1` (Improper Credential Usage), `M5` (Insecure Communication), `M6` (Inadequate Privacy Controls)
* **Bukti (Baseline):** `lib/ai/ai_service.dart` (semula baris 49 & 114) membangun endpoint `Uri.parse('$_apiUrl?key=$apiKey')` dan menangkap error dengan `throw AiServiceException('Koneksi gagal atau offline: $e')`, sementara `lib/features/ai_chat/presentation/providers/chat_providers.dart` (semula baris 84) meneruskan `e.toString()` ke UI dialog error.
* **Dampak:** API key Gemini pengguna berisiko tercatat dalam log server/proxy atau terbaca oleh pengguna melalui dialog error `ClientException` yang memuat URL lengkap.
* **Kemungkinan:** Tinggi (setiap kegagalan jaringan atau HTTP client memicu pesan error ke UI).
* **Severity:** **High**
* **Mitigasi yang Diterapkan:** Pada [`ai_service.dart`](../campus_notify/lib/ai/ai_service.dart#L58-L136), API key dipindahkan ke header `'x-goog-api-key': trimmedKey`, ditambahkan `.timeout(defaultTimeout)` (20 detik), detail respons error API disaring via `redactSensitive()` dan `.replaceAll(trimmedKey, '[REDACTED]')`, serta `catch (e)` mencatat log aman melalui `safeDebugLog()` dan melempar pesan statis aman bagi pengguna. [`chat_providers.dart`](../campus_notify/lib/features/ai_chat/presentation/providers/chat_providers.dart#L83-L94) juga memblokir penerusan `e.toString()` untuk exception tak dikenal.
* **Cara Verifikasi:** Unit & negative test pada [`security_hardening_test.dart`](../campus_notify/test/unit/security_hardening_test.dart) dan [`ai_service_test.dart`](../campus_notify/test/ai_service_test.dart) memastikan header `x-goog-api-key` terisi, parameter `key` absen dari URL, dan error jaringan/API tidak mengandung nilai key.
* **Status:** **Diperbaiki**

#### `SEC-002` — Penghapusan Lintas Kunci pada `TokenStore.clear()` & Opsi `AndroidOptions`
* **Kategori OWASP:** `M1` (Improper Credential Usage), `M9` (Insecure Data Storage)
* **Bukti (Baseline):** `lib/core/storage/token_store.dart` (semula baris 7 & 20) menginstansiasi `FlutterSecureStorage()` tanpa konfigurasi `AndroidOptions` eksplisit dan memanggil `_storage.deleteAll()` pada `clear()`.
* **Dampak:** Saat pengguna logout atau sesi gagal di-refresh, `deleteAll()` ikut menghapus `ai_api_key` milik pengguna; selain itu, ketergantungan pada class konkret menyulitkan isolasi test.
* **Kemungkinan:** Tinggi (terjadi pada setiap aksi logout atau kegagalan refresh token 401).
* **Severity:** **High**
* **Mitigasi yang Diterapkan:** Pada [`token_store.dart`](../campus_notify/lib/core/storage/token_store.dart#L3-L46), `TokenStore` direfaktor menjadi `abstract interface class TokenStore` dengan implementasi `SecureTokenStore`; ditambahkan `defaultAndroidOptions` yang valid untuk `flutter_secure_storage` `^11.2.0` (`RSA_ECB_OAEPwithSHA_256andMGF1Padding`, `AES_GCM_NoPadding`, `resetOnError: true`, `migrateOnAlgorithmChange: true`), dan `clear()` diganti menjadi `_storage.delete(key: _accessKey)` dan `_storage.delete(key: _refreshKey)`. DI pada [`injection.dart`](../campus_notify/lib/core/di/injection.dart#L15-L17) dan [`auth_repository_impl.dart`](../campus_notify/lib/features/auth/data/repositories/auth_repository_impl.dart#L8-L9) disesuaikan ke `SecureTokenStore()`.
* **Cara Verifikasi:** Test pada [`security_hardening_test.dart`](../campus_notify/test/unit/security_hardening_test.dart) memverifikasi `deleteAllCalled == false`, token auth terhapus (`null`), sementara `ai_api_key` tetap utuh.
* **Status:** **Diperbaiki**

#### `SEC-003` — Kredensial Dummy Pre-filled di UI Login & Kebocoran Detail Error ke UI
* **Kategori OWASP:** `M1` (Improper Credential Usage), `M6` (Inadequate Privacy Controls), `M8` (Security Misconfiguration)
* **Bukti (Baseline):** `lib/features/auth/presentation/pages/login_page.dart` (semula baris 16–19 & 63) mengisi `_emailController` (`mah******@polinema.ac.id`) dan `_passwordController` (`pas*****123`) tanpa guard serta menampilkan `'Error: ${authState.error}'`; `lib/features/notes/data/repositories/note_repository_impl.dart` (semula baris 49 & 85) meneruskan `'...: $e'` ke `LocalFailure`.
* **Dampak:** Pengguna build release melihat kredensial uji terisi otomatis di layar login dan berpotensi melihat stack/exception internal SQLite atau autentikasi di UI.
* **Kemungkinan:** Tinggi (terlihat setiap layar login dibuka atau operasi SQLite gagal).
* **Severity:** **Medium**
* **Mitigasi yang Diterapkan:** Pada [`login_page.dart`](../campus_notify/lib/features/auth/presentation/pages/login_page.dart#L17-L30,L71-L77), pre-fill controller dibungkus `kDebugMode` dan ditambahkan `_safeErrorMessage()` untuk memetakan pesan error aman. Pada [`note_repository_impl.dart`](../campus_notify/lib/features/notes/data/repositories/note_repository_impl.dart#L50-L54,L90-L94), raw `$e` dicatat via `safeDebugLog()` dan UI hanya menerima pesan `LocalFailure` generik yang aman.
* **Cara Verifikasi:** Analisis statis (`flutter analyze --fatal-infos`) serta inspeksi kode [`login_page.dart`](../campus_notify/lib/features/auth/presentation/pages/login_page.dart) dan [`note_repository_impl.dart`](../campus_notify/lib/features/notes/data/repositories/note_repository_impl.dart).
* **Status:** **Diperbaiki**

#### `SEC-004` — Menu Uji Crash Terbuka di Release & Konfigurasi API Hardcoded Tanpa Timeout
* **Kategori OWASP:** `M5` (Insecure Communication), `M8` (Security Misconfiguration)
* **Bukti (Baseline):** `lib/features/announcements/presentation/pages/home_page.dart` (semula baris 86–103) menampilkan `PopupMenuButton` "Menu Uji Beta" (termasuk aksi `Simulasi Crash Fatal`) pada semua mode build; `lib/core/network/api_client.dart` (semula baris 7) melakukan hardcode `baseUrl` tanpa `--dart-define` maupun `connectTimeout`/`receiveTimeout`.
* **Dampak:** Pengguna akhir pada rilis produksi dapat memicu crash aplikasi secara sengaja/tidak sengaja dan mencemari metrik Crashlytics; selain itu konfigurasi URL antar environment tidak terpisah dan koneksi dapat menggantung tanpa batas waktu.
* **Kemungkinan:** Sedang (opsi menu tampak langsung di AppBar dan setiap panggilan Dio tanpa timeout berisiko hang).
* **Severity:** **Medium**
* **Mitigasi yang Diterapkan:** Pada [`home_page.dart`](../campus_notify/lib/features/announcements/presentation/pages/home_page.dart#L11-L12,L26,L92-L111), UI menu dan `_handleBetaMenuAction` dilindungi guard `_enableBetaTools = kDebugMode || bool.fromEnvironment('ENABLE_BETA_TOOLS', defaultValue: false)`. Pada [`api_client.dart`](../campus_notify/lib/core/network/api_client.dart#L6-L21), `baseUrl` dikonfigurasi melalui `String.fromEnvironment('API_BASE_URL', defaultValue: 'https://example-kampus-api.test')` dengan `connectTimeout`, `receiveTimeout`, dan `sendTimeout` sebesar 15 detik.
* **Cara Verifikasi:** Test `ApiClient Configuration` pada [`security_hardening_test.dart`](../campus_notify/test/unit/security_hardening_test.dart) dan verifikasi build APK `--release`.
* **Status:** **Diperbaiki**

#### `SEC-005` — Kurangnya Hardening Manifest Android, Network Security, & Binary Rilis
* **Kategori OWASP:** `M5` (Insecure Communication), `M7` (Insufficient Binary Protections), `M8` (Security Misconfiguration), `M9` (Insecure Data Storage)
* **Bukti (Baseline):** `android/app/src/main/AndroidManifest.xml` tidak mengatur `android:allowBackup="false"`, `android:usesCleartextTraffic="false"`, maupun `android:networkSecurityConfig`; tidak ada `network_security_config.xml`; `android/app/build.gradle.kts` tidak mengaktifkan `isMinifyEnabled`, `isShrinkResources`, maupun `proguardFiles` pada blok `release`.
* **Dampak:** Data lokal (`notes.db`, shared preferences) berisiko tersalin melalui backup sistem Android; komunikasi cleartext atau CA non-sistem tidak diblokir secara eksplisit oleh konfigurasi network security; simbol kode Dart/Java pada APK rilis lebih mudah di-reverse-engineer.
* **Kemungkinan:** Sedang–Tinggi (default build rilis tanpa flag obfuscation & konfigurasi eksplisit).
* **Severity:** **High**
* **Mitigasi yang Diterapkan:** Dibuat [`network_security_config.xml`](../campus_notify/android/app/src/main/res/xml/network_security_config.xml) (`cleartextTrafficPermitted="false"`, `<certificates src="system" />`); diperbarui [`AndroidManifest.xml`](../campus_notify/android/app/src/main/AndroidManifest.xml#L6-L8) (`allowBackup="false"`, `usesCleartextTraffic="false"`, `networkSecurityConfig`); diaktifkan `isMinifyEnabled = true`, `isShrinkResources = true`, dan `proguardFiles` pada [`build.gradle.kts`](../campus_notify/android/app/build.gradle.kts#L36-L42) disertai [`proguard-rules.pro`](../campus_notify/android/app/proguard-rules.pro); APK rilis dikompilasi dengan `--obfuscate --split-debug-info=build/symbols`.
* **Cara Verifikasi:** `flutter build apk --release --obfuscate --split-debug-info=build/symbols` berhasil membangun `app-release.apk` (`49.6 MB` / `52,052,377` bytes, turun dari `52.73 MB` di Week 14) serta menghasilkan 3 file simbol di `build/symbols/`.
* **Status:** **Diperbaiki**

#### `SEC-006` — Celah Higiene `.gitignore` Proyek & Ketiadaan Utilitas Redaksi Log
* **Kategori OWASP:** `M1` (Improper Credential Usage), `M6` (Inadequate Privacy Controls), `M8` (Security Misconfiguration)
* **Bukti (Baseline):** `.gitignore` proyek belum mencantumkan aturan eksplisit untuk `.env`, `.env.*`, `build/symbols/`, dan `key.properties` di level generik; proyek juga belum memiliki utilitas terpusat untuk menyamarkan pola token/API key sebelum logging debug.
* **Dampak:** File `.env` atau simbol debug berisiko ikut ter-commit ke repositori bila dibuat saat pengembangan, serta pesan log debug di masa depan berisiko mencetak `Bearer ...` atau `AIza...` secara utuh.
* **Kemungkinan:** Sedang.
* **Severity:** **Medium**
* **Mitigasi yang Diterapkan:** Penambahan aturan eksplisit `.env`, `.env.*`, `build/symbols/`, `key.properties`, `*.jks`, `*.keystore`, dan `android/app/google-services.json` pada [`.gitignore`](../campus_notify/.gitignore#L36-L61), serta pembuatan [`log_redactor.dart`](../campus_notify/lib/core/security/log_redactor.dart) (`redactSensitive()` dan `safeDebugLog()`).
* **Cara Verifikasi:** `git status --ignored -s` mengonfirmasi `google-services.json` dan `build/` (termasuk `build/symbols/`) berstatus `!!` (ignored); unit test `LogRedactor` pada [`security_hardening_test.dart`](../campus_notify/test/unit/security_hardening_test.dart) lulus.
* **Status:** **Diperbaiki**

---

## 4. AI Challenge: Review Keamanan dengan Verifikasi

### A. Prompt Review & Konteks yang Dianalisis
* **Prompt Review (Tersamarkan):**
  > *"Audit implementasi keamanan klien Flutter `campus_notify` (OWASP Mobile Top 10 2024) pada file `token_store.dart`, `ai_service.dart`, `api_client.dart`, `note_repository_impl.dart`, `login_page.dart`, `home_page.dart`, `AndroidManifest.xml`, dan `build.gradle.kts`. Identifikasi risiko penyimpanan kredensial, kebocoran API key/error, konfigurasi jaringan/Android, dan beri saran perbaikan yang kompatibel dengan `flutter_secure_storage: ^11.2.0` serta `AGP 9.1.0` (tanpa menuliskan secret asli)."*
* **Konteks Kode:** Seluruh file sumber Week 14 yang disalin ke `15-week-15-secure-mobile-development/campus_notify/` disertai hasil pemeriksaan `pubspec.yaml`, `flutter pub outdated`, dan pencarian pola sensitif di `lib/`.

### B. Checklist Verifikasi Manual terhadap Hasil AI & Koreksi Nyata

- [x] **Menolak *False Positive* Hasil Grep Otomatis:** Hasil pencarian pola mendeteksi `'AIzaSy...'` pada `chat_screen.dart:80` serta `'ai_api_key'` pada `ai_service.dart:25`. Setelah verifikasi kode manual, keduanya dipastikan hanya berupa `hintText` contoh format di dialog UI dan nama kunci storage, sehingga **tidak** ditandai sebagai kebocoran API key ter-hardcode.
- [x] **Mengoreksi Opsi Deprecated `flutter_secure_storage`:** Rekomendasi generik AI sering menyarankan `AndroidOptions(encryptedSharedPreferences: true)`. Setelah membaca kode sumber terpasang `flutter_secure_storage-11.2.0/lib/options/android_options.dart`, parameter `encryptedSharedPreferences` ternyata **sudah dihapus/deprecated pada v11**. Implementasi dikoreksi menggunakan API v11.2.0 yang sah: `KeyCipherAlgorithm.RSA_ECB_OAEPwithSHA_256andMGF1Padding`, `StorageCipherAlgorithm.AES_GCM_NoPadding`, `resetOnError: true`, dan `migrateOnAlgorithmChange: true`.
- [x] **Menangani Kegagalan R8 Missing Classes pada Build Release:** Saat pertama kali mengaktifkan `isMinifyEnabled = true` dan `proguardFiles(...)` di `build.gradle.kts`, task `:app:minifyReleaseWithR8` gagal karena Flutter embedding (`FlutterPlayStoreSplitApplication` & `PlayStoreDeferredComponentManager`) mereferensikan kelas opsional `com.google.android.play.core.*`. Aturan `missing_rules.txt` diverifikasi manual dan ditambahkan ke [`android/app/proguard-rules.pro`](../campus_notify/android/app/proguard-rules.pro#L10-L16) (`-dontwarn com.google.android.play.core.splitcompat.**`, `splitinstall.**`, `tasks.**`, serta keep `FlutterPlugin`), hingga build APK rilis obfuscated berhasil (`49.6 MB`).
- [x] **Menjaga Kompatibilitas Kontrak Test Lama:** Pembaruan pesan exception pada `AiService` tetap mempertahankan frasa `'Koneksi gagal atau offline'` agar test fallback UI lama pada `test/ai_service_test.dart` tetap valid sembari menghapus variabel `$e` mentah yang berisiko membocorkan URL/key.

### C. Refactoring Challenge (`SEC-001` & `SEC-002`)
1. **Fokus Refactor:** Pemindahan Gemini API key dari URL query `?key=` ke HTTP header `'x-goog-api-key'` serta redaksi detail error (`SEC-001`), dipadukan dengan refaktor `TokenStore` menjadi kontrak interface + `SecureTokenStore.clear()` selektif (`SEC-002`).
2. **Perubahan Utama:**
   * `AiService.ask()` mengirim `headers: {'Content-Type': 'application/json', 'x-goog-api-key': trimmedKey}` ke `Uri.parse(_apiUrl)` dengan timeout 20 detik dan redaksi error respons/exception.
   * `TokenStore` menjadi `abstract interface class` dengan `SecureTokenStore` yang hanya menghapus `'access_token'` dan `'refresh_token'` pada `clear()`.
3. **Bukti Test:** Seluruh 7 kasus uji baru pada [`test/unit/security_hardening_test.dart`](../campus_notify/test/unit/security_hardening_test.dart) bersama 45 test lainnya (`52/52` test) lulus tanpa error maupun warning (`flutter analyze --fatal-infos` → `No issues found!`).

---

## 5. Bukti Verifikasi Lokal & Keterbatasan Pengujian

| No | Bukti Pengujian | Tangkapan Layar |
| :---: | :--- | :--- |
| **1** | **Static Analysis (`flutter analyze --fatal-infos`)** — `No issues found! (ran in 98.7s)` | ![Flutter Analyze Fatal Infos](../screenshots/01-flutter-analyze-fatal-infos.png) |
| **2** | **Unit, Widget, & Security Tests (`flutter test`)** — `00:26 +52: All tests passed!` | ![Flutter Test 52 Passed](../screenshots/02-flutter-test-52-passed.png) |
| **3** | **Split Debug Symbols (`build/symbols/`)** — Output `Get-ChildItem build\symbols`: `app.android-arm.symbols` (`2,561,276` B), `app.android-arm64.symbols` (`2,991,984` B), dan `app.android-x64.symbols` (`2,992,216` B) | ![Build Symbols Obfuscation](../screenshots/03-build-symbols-obfuscation.png) |

> [!NOTE]
> **Keterbatasan Verifikasi:** Tangkapan layar eksekusi UI pada perangkat fisik atau emulator Android tidak diambil pada tahap ini; verifikasi perilaku UI, logika keamanan, dan kesiapan rilis dibuktikan melalui `flutter analyze --fatal-infos`, 52/52 test otomatis (`test/`), serta keberhasilan kompilasi release APK ter-obfuscate (`app-release.apk`, `49.6 MB`).
