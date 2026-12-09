# Modul 15 — Secure Mobile Development (OWASP Mobile Top 10 2024)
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
| **Modul Praktikum** | #15 \| Secure Mobile Development (OWASP Mobile Top 10 2024) |
| **Repositori GitHub** | [244107020137-mobile-course](https://github.com/Wahyudi-Satriawan/244107020137-mobile-course) |
| **Direktori Kerja** | `15-week-15-secure-mobile-development/` |
| **Proyek Flutter** | [`campus_notify/`](campus_notify/) |
| **Baseline Sebelumnya** | Modul 14 — `campus_notify` v`1.2.0+3` |

---

## 🎯 1. Tujuan, Ruang Lingkup, & Etika Pengujian

Praktikum Modul 15 berfokus pada **audit keamanan aplikasi mobile berbasis OWASP Mobile Top 10 (2024)**, pemodelan ancaman (*threat modeling*), penerapan *security hardening* pada sisi klien Flutter & konfigurasi Android, serta verifikasi melalui *negative unit testing* dan build rilis ter-obfuscate.

* **Ruang Lingkup Pengujian:** Seluruh inspeksi statis, audit dependensi (`flutter pub outdated`), perbaikan kode, pengujian unit/negatif, serta kompilasi APK rilis dilakukan pada proyek [`campus_notify/`](campus_notify/) (salinan baseline dari Modul 14).
* **Etika Pengujian:** Pengujian keamanan dijalankan **hanya pada proyek milik sendiri di lingkungan lokal** dengan mock/fake client dan tanpa melakukan probing, scanning, ataupun eksploitasi terhadap layanan pihak ketiga maupun infrastruktur kampus eksternal. Tidak ada nilai kredensial, API key asli, maupun data pribadi yang disimpan atau ditulis ke dokumentasi maupun kontrol versi Git.

---

## 📂 2. Struktur Direktori Modul 15

```text
15-week-15-secure-mobile-development/
├── README.md
├── docs/
│   ├── threat-model.md                         # Pemodelan ancaman 6 aset utama (OWASP Mobile Top 10 2024)
│   ├── security-review.md                      # Audit dependensi, temuan SEC-001..SEC-006, & AI Challenge
│   └── risk-register.md                        # Risk Register (Mitigated vs Accepted), Mini Project, & Refleksi
├── screenshots/
│   ├── 01-flutter-analyze-fatal-infos.png      # Bukti flutter analyze --fatal-infos (No issues found!)
│   ├── 02-flutter-test-52-passed.png           # Bukti 52/52 unit & widget test lulus
│   └── 03-build-symbols-obfuscation.png        # Bukti 3 file split debug symbols di build/symbols/
└── campus_notify/                              # Proyek Flutter hardened (berbasis v1.2.0+3)
    ├── .gitignore                              # Diperkuat: .env*, build/symbols/, *.jks, key.properties, google-services.json
    ├── android/
    │   └── app/
    │       ├── build.gradle.kts                # R8 minify + shrinkResources + proguardFiles aktif di release
    │       ├── proguard-rules.pro              # Aturan R8/ProGuard Flutter & Play Core -dontwarn
    │       └── src/main/
    │           ├── AndroidManifest.xml         # allowBackup=false, usesCleartextTraffic=false, networkSecurityConfig
    │           └── res/xml/network_security_config.xml
    ├── lib/
    │   ├── ai/ai_service.dart                  # Header x-goog-api-key, timeout 20s, sanitasi error
    │   └── core/
    │       ├── network/api_client.dart         # --dart-define API_BASE_URL + timeout 15s
    │       ├── security/log_redactor.dart      # redactSensitive() & safeDebugLog() (kDebugMode)
    │       └── storage/token_store.dart        # Interface TokenStore + SecureTokenStore (AndroidOptions v11.2.0)
    └── test/
        ├── ai_service_test.dart                # Diperbarui ke header x-goog-api-key
        └── unit/security_hardening_test.dart   # 7 unit & negative test hardening keamanan
```

---

## 🛡️ 3. Ringkasan 6 Perbaikan *Security Hardening*

| No | Area & Perubahan Utama | Dampak Keamanan |
| :-: | :--- | :--- |
| **1** | **Hardening Secure Storage & Token Lifecycle** ([`token_store.dart`](campus_notify/lib/core/storage/token_store.dart), [`injection.dart`](campus_notify/lib/core/di/injection.dart)) | Memisahkan kontrak `TokenStore` (`SecureTokenStore`), menerapkan `AndroidOptions` v11.2.0 (`RSA_ECB_OAEPwithSHA_256andMGF1Padding` + `AES_GCM_NoPadding`), serta mengubah `clear()` agar hanya menghapus `access_token` dan `refresh_token` tanpa menghapus `ai_api_key`. |
| **2** | **Proteksi API Key & Redaksi Error** ([`ai_service.dart`](campus_notify/lib/ai/ai_service.dart), [`log_redactor.dart`](campus_notify/lib/core/security/log_redactor.dart), [`note_repository_impl.dart`](campus_notify/lib/features/notes/data/repositories/note_repository_impl.dart), [`login_page.dart`](campus_notify/lib/features/auth/presentation/pages/login_page.dart)) | Memindahkan Gemini API key dari URL query `?key=` ke HTTP header `'x-goog-api-key'`, menambah helper `redactSensitive()`/`safeDebugLog()`, serta mengganti raw `$e` di UI/exception dengan pesan aman agar URL, API key, dan detail internal tidak bocor. |
| **3** | **Konfigurasi `--dart-define` & Guard Kredensial Dummy** ([`api_client.dart`](campus_notify/lib/core/network/api_client.dart), [`login_page.dart`](campus_notify/lib/features/auth/presentation/pages/login_page.dart)) | Mengonfigurasi `API_BASE_URL` melalui `String.fromEnvironment`, menambah timeout 15 detik (`connect`, `receive`, `send`) pada `Dio`, dan membatasi pre-fill login dummy hanya saat `kDebugMode`. |
| **4** | **Guard Menu Uji Beta di Build Rilis** ([`home_page.dart`](campus_notify/lib/features/announcements/presentation/pages/home_page.dart)) | Melindungi tampilan dan handler `Menu Uji Beta` (termasuk `Simulasi Crash Fatal`) dengan guard `kDebugMode \|\| bool.fromEnvironment('ENABLE_BETA_TOOLS', defaultValue: false)` agar tidak dapat diakses di rilis produksi. |
| **5** | **Android Manifest, Network Security, & Release Hardening** ([`network_security_config.xml`](campus_notify/android/app/src/main/res/xml/network_security_config.xml), [`AndroidManifest.xml`](campus_notify/android/app/src/main/AndroidManifest.xml), [`build.gradle.kts`](campus_notify/android/app/build.gradle.kts), [`proguard-rules.pro`](campus_notify/android/app/proguard-rules.pro)) | Menolak lalu lintas cleartext (`cleartextTrafficPermitted="false"`, hanya trust CA sistem), menonaktifkan backup (`android:allowBackup="false"`), serta mengaktifkan R8 (`isMinifyEnabled`, `isShrinkResources`, `proguard-rules.pro`) dan obfuscation Dart. |
| **6** | **Higiene `.gitignore` & Negative Security Testing** ([`.gitignore`](campus_notify/.gitignore), [`security_hardening_test.dart`](campus_notify/test/unit/security_hardening_test.dart)) | Menutup celah tracking `.env*`, `build/symbols/`, `*.jks`, `*.keystore`, `key.properties`, dan `google-services.json`, serta menambah 7 test negatif untuk penyimpanan token, header/error `AiService`, `LogRedactor`, dan `ApiClient`. |

---

## ✅ 4. Ringkasan Hasil Verifikasi (`campus_notify`)

Seluruh pemeriksaan dijalankan pada direktori [`15-week-15-secure-mobile-development/campus_notify/`](campus_notify/):

| Tahap Verifikasi | Perintah | Hasil Aktual |
| :--- | :--- | :--- |
| **Analisis Statis Ketat** | `flutter analyze --fatal-infos` | ✅ **`No issues found!`** (0 error, 0 warning, 0 info) |
| **Pengujian Unit, Widget & Negatif** | `flutter test` | ✅ **`52/52` test lulus (`All tests passed!`)** — 45 test baseline + 7 test baru pada [`security_hardening_test.dart`](campus_notify/test/unit/security_hardening_test.dart) |
| **Build Rilis Ter-Obfuscate** | `flutter build apk --release --obfuscate --split-debug-info=build/symbols` | ✅ **`app-release.apk` (`49.6 MB` / `52,052,377` bytes)** & 3 file simbol terbentuk di `build/symbols/` (`app.android-arm.symbols`, `app.android-arm64.symbols`, `app.android-x64.symbols`) |
| **Higiene Kontrol Versi** | `git status --ignored -s` | ✅ `build/` (termasuk `build/symbols/`), `.dart_tool/`, dan `android/app/google-services.json` aman ter-ignore (`!!`) |

---

## 🖼️ 5. Galeri Bukti Pengujian & Keterbatasan Verifikasi

| No | Bukti Verifikasi | Tangkapan Layar |
| :---: | :--- | :--- |
| **1** | **`flutter analyze --fatal-infos`** — `Analyzing campus_notify... No issues found! (ran in 98.7s)` | ![Flutter Analyze Fatal Infos](screenshots/01-flutter-analyze-fatal-infos.png) |
| **2** | **`flutter test`** — `00:26 +52: All tests passed!` (45 test baseline + 7 test hardening keamanan) | ![Flutter Test 52 Passed](screenshots/02-flutter-test-52-passed.png) |
| **3** | **Split Debug Symbols (`build/symbols/`)** — Terbentuk `app.android-arm.symbols` (`2,561,276` B), `app.android-arm64.symbols` (`2,991,984` B), dan `app.android-x64.symbols` (`2,992,216` B) dari build `--release --obfuscate --split-debug-info=build/symbols` | ![Build Symbols Obfuscation](screenshots/03-build-symbols-obfuscation.png) |

> [!NOTE]
> **Keterbatasan Verifikasi:** Pada Modul 15 ini tidak diambil tangkapan layar eksekusi UI langsung di perangkat fisik maupun emulator; sebagai gantinya, perilaku UI, logika keamanan, dan artefak rilis diverifikasi melalui `flutter analyze --fatal-infos`, 52/52 unit & widget test (termasuk [`notes_page_test.dart`](campus_notify/test/widget/notes_page_test.dart) dan [`security_hardening_test.dart`](campus_notify/test/unit/security_hardening_test.dart)), serta kompilasi APK rilis ter-obfuscate (`app-release.apk`, `49.6 MB`).

---

## 📚 6. Indeks Dokumentasi & Bukti

| Dokumen / Direktori | Deskripsi |
| :--- | :--- |
| [**`docs/threat-model.md`**](docs/threat-model.md) | Arsitektur & batas kepercayaan serta tabel *Threat Modeling* untuk 6 aset utama aplikasi berdasarkan OWASP Mobile Top 10 (2024). |
| [**`docs/security-review.md`**](docs/security-review.md) | Metodologi review, hasil `flutter pub outdated` & grep sensitif (beserta pemisahan *false positive*), rincian temuan `SEC-001`–`SEC-006`, serta *AI Challenge* & *Refactoring Challenge*. |
| [**`docs/risk-register.md`**](docs/risk-register.md) | Risk Register lengkap (*Mitigated* vs 4 *Accepted Risks* `RSK-001`–`RSK-004`), studi kasus *Mini Project / Industry Challenge*, serta 4 refleksi kritis akhir modul. |
| [**`screenshots/`**](screenshots/) | Berisi 3 bukti tangkapan layar verifikasi lokal (`01-flutter-analyze-fatal-infos.png`, `02-flutter-test-52-passed.png`, dan `03-build-symbols-obfuscation.png`). |
