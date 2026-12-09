# Risk Register, Tantangan Industri, & Refleksi Akhir (Minggu 15)

**Modul:** #15 | Secure Mobile Development (OWASP Mobile Top 10 2024)  
**Aplikasi:** `campus_notify` (`com.example.campus_notify`, v`1.2.0+3`)  
**Penyusun:** Wahyudi Satriawan Hamid (NIM: `244107020137`)  
**Kelas / Prodi:** TI 3H — D-IV Teknik Informatika, Politeknik Negeri Malang  
**Subdirektori Proyek:** [`campus_notify/`](../campus_notify/)  
**Dokumentasi Induk:** [`README.md`](../README.md)

---

## 1. Risk Register Keamanan Aplikasi

Tabel berikut merangkum seluruh risiko yang telah ditutup melalui perbaikan Tahap 2 (*Closed / Mitigated*) serta **4 risiko sisa yang secara sadar diterima** (*Accepted*) dalam konteks proyek praktikum beserta justifikasi teknis dan kontrol kompensasinya.

| Risk ID | Deskripsi Risiko | Kategori OWASP | Tingkat Risiko | Status | Justifikasi Teknis & Kontrol Kompensasi / Rencana Lanjut |
| :--- | :--- | :---: | :---: | :---: | :--- |
| **`SEC-001`** | Gemini API key terkirim di URL query string & error mentah bocor ke UI | `M1`, `M5`, `M6` | Rendah *(pasca-mitigasi)* | **Closed / Mitigated** | Key dipindah ke header `x-goog-api-key`, timeout 20s, error disanitasi via `redactSensitive()` & pesan aman (`ai_service.dart`, `chat_providers.dart`). |
| **`SEC-002`** | `TokenStore.clear()` menghapus seluruh storage (`ai_api_key` ikut hilang) & opsi Android Keystore belum eksplisit | `M1`, `M9` | Rendah *(pasca-mitigasi)* | **Closed / Mitigated** | Refaktor `TokenStore` interface + `SecureTokenStore` dengan `AndroidOptions` v11.2.0 & `clear()` selektif per key. |
| **`SEC-003`** | Pre-fill kredensial dummy di login release & eksposur raw error di UI | `M1`, `M6`, `M8` | Rendah *(pasca-mitigasi)* | **Closed / Mitigated** | Pre-fill dibungkus `kDebugMode`; pesan error UI disaring di `LoginPage` & `NoteRepositoryImpl`. |
| **`SEC-004`** | Menu Simulasi Crash Fatal terbuka di release & `API_BASE_URL` hardcoded tanpa timeout | `M5`, `M8` | Rendah *(pasca-mitigasi)* | **Closed / Mitigated** | Guard `kDebugMode \|\| ENABLE_BETA_TOOLS` pada `HomePage`; `--dart-define` `API_BASE_URL` dan timeout 15s pada `Dio`. |
| **`SEC-005`** | Celah backup/cleartext Android & APK rilis belum di-minify/obfuscate | `M5`, `M7`, `M8`, `M9` | Rendah *(pasca-mitigasi)* | **Closed / Mitigated** | `network_security_config.xml`, `allowBackup="false"`, `usesCleartextTraffic="false"`, R8 + ProGuard, dan `--obfuscate --split-debug-info=build/symbols`. |
| **`SEC-006`** | Celah `.gitignore` untuk `.env*`/`build/symbols/` & ketiadaan redaksi log | `M1`, `M6`, `M8` | Rendah *(pasca-mitigasi)* | **Closed / Mitigated** | Aturan `.gitignore` diperkuat dan modul `LogRedactor` (`redactSensitive` & `safeDebugLog`) diterapkan. |
| **`RSK-001`** | **Release APK masih menggunakan `debug` `signingConfig`** pada `android/app/build.gradle.kts` | `M7`, `M8` | **Sedang** | **Accepted** *(Lingkungan Praktikum)* | **Justifikasi:** Aplikasi saat ini hanya diuji secara lokal dan belum dipublikasikan ke Google Play Store (belum memiliki akun Google Play Console & release keystore institusi).<br>**Kompensasi:** `.gitignore` telah memblokir `*.jks`, `*.keystore`, dan `key.properties`; untuk rilis produksi, keystore wajib dibuat di luar repo dan disuntikkan melalui CI/CD secrets + `key.properties`. |
| **`RSK-002`** | **Database lokal `notes.db` (`sqflite`) belum dienkripsi menggunakan SQLCipher** | `M9`, `M10` | **Rendah** | **Accepted** *(Tahap 15)* | **Justifikasi:** Tabel `notes` saat ini hanya menyimpan judul dan isi catatan non-kredensial (tidak ada token, password, maupun API key). Menambahkan SQLCipher meningkatkan ukuran APK secara signifikan (native C/C++ `.so` per ABI) dan menambah kompleksitas manajemen kunci serta migrasi skema.<br>**Kompensasi:** `android:allowBackup="false"` diaktifkan agar `notes.db` tidak disalin via backup sistem, sementara kredensial sensitif diisolasi di `flutter_secure_storage`. |
| **`RSK-003`** | **Certificate Pinning belum diaktifkan pada `ApiClient` (`Dio`) dan `AiService` (`http`)** | `M5` | **Sedang** | **Accepted** *(Pra-Backend Produksi)* | **Justifikasi:** Base URL masih berupa placeholder (`https://example-kampus-api.test`) tanpa sertifikat/CA produksi tetap yang dikendalikan tim. Menerapkan *hardcoded pin* tanpa sertifikat backup dan strategi rotasi berisiko menyebabkan *lockout* total pada pengguna saat sertifikat server diperbarui.<br>**Kompensasi:** `network_security_config.xml` memaksa `cleartextTrafficPermitted="false"` dan hanya memercayai `<certificates src="system" />`, ditambah `android:usesCleartextTraffic="false"`. |
| **`RSK-004`** | **Autentikasi masih berupa simulasi/mock lokal tanpa validasi sesi & otorisasi sisi server** | `M3` | **Sedang–Tinggi** *(Bila ke Produksi)* | **Accepted** *(Scope Klien Flutter)* | **Justifikasi:** Fokus praktikum berada pada keamanan sisi klien mobile; belum ada server backend kampus riil untuk menerbitkan JWT bertanda tangan, rotasi refresh token, maupun kontrol akses berbasis peran (RBAC).<br>**Kompensasi:** Kontrak `TokenStore`, `AuthRepository`, dan interceptor 401 refresh di `ApiClient` telah siap dihubungkan ke endpoint HTTPS produksi sebagai syarat mutlak sebelum peluncuran nyata. |

---

## 2. Mini Project / Industry Challenge (Skenario Aplikasi Kampus `campus_notify`)

### A. Tiga Aset Paling Kritis & Ancamannya
1. **Token Sesi Autentikasi (`access_token` & `refresh_token`):** Ancaman utama adalah *session hijacking* apabila token bocor melalui penyimpanan tidak terenkripsi, log error, atau pencurian perangkat yang tidak terkunci.
2. **Gemini API Key Pengguna (`ai_api_key`):** Ancaman utama adalah penyalahgunaan kuota/tagihan API pihak ketiga jika kunci bocor melalui URL query string, pesan exception UI, atau file ter-commit ke repositori publik.
3. **Integritas Sesi & Privasi Pengumuman/Catatan Kampus:** Ancaman berupa manipulasi komunikasi jaringan (MitM), ekstraksi data aplikasi lewat `adb backup`, maupun *denial of service* pada pengguna akibat fitur uji (`triggerTestCrash`) yang bocor ke build rilis.

### B. Dua Kontrol Wajib vs Dua Risiko yang Secara Sadar Diterima
* **2 Kontrol Wajib Diterapkan:**
  1. Isolasi kredensial di `flutter_secure_storage` (`SecureTokenStore`) dengan opsi enkripsi Android Keystore modern (RSA-OAEP + AES-GCM) dan penghapusan selektif per key saat logout.
  2. Proteksi jalur komunikasi & konfigurasi rilis: header `'x-goog-api-key'`, `network_security_config.xml` anti-cleartext, guard `kDebugMode` pada menu uji crash serta kredensial dummy, dan R8 + Dart `--obfuscate`.
* **2 Risiko yang Secara Sadar Diterima (Sementara):**
  1. Penundaan enkripsi SQLCipher pada `notes.db` (`RSK-002`) karena catatan bersifat non-kredensial dan telah dilindungi `allowBackup="false"`.
  2. Penundaan *certificate pinning* (`RSK-003`) hingga domain backend produksi dan prosedur rotasi pin cadangan ditetapkan.

### C. Rencana Verifikasi Keamanan dalam 1 Sprint (7 Hari)

| Hari | Fokus Aktivitas | Keluaran / Gerbang Verifikasi |
| :---: | :--- | :--- |
| **Hari 1–2** | Inventaris aset, threat modeling, audit `.gitignore`, dan pemeriksaan `flutter pub outdated` | Dokumen `threat-model.md` awal & daftar temuan statis (`SEC-*`) |
| **Hari 3–4** | Implementasi *hardening* kode Dart, konfigurasi Android Manifest/Network Security, dan unit/negative tests | `flutter analyze --fatal-infos` (`0` isu) & seluruh test keamanan lulus |
| **Hari 5** | Kompilasi rilis ter-obfuscate (`--obfuscate --split-debug-info`) dan verifikasi ProGuard/R8 | `app-release.apk` terbentuk & debug symbols tersimpan lokal (ter-ignore Git) |
| **Hari 6–7** | Audit ulang *false positive*, peninjauan risiko sisa, dan penyusunan dokumen pelaporan | Finalisasi `security-review.md`, `risk-register.md`, dan sign-off rilis internal |

### D. Analisis *Trade-off*: Keamanan vs Kegunaan (UX) vs Jadwal
* **Keamanan vs UX:** Penggunaan `AndroidOptions` standar KeyStore (`enforceBiometrics: false` pada default) menjaga agar pengguna tidak selalu diminta biometrik setiap membuka daftar pengumuman publik, sementara token tetap terenkripsi hardware-backed. Penundaan *certificate pinning* (`RSK-003`) juga mencegah pengguna terblokir massal (*app lockout*) bila sertifikat SSL kampus diperbarui sebelum mekanisme rotasi pin siap.
* **Keamanan vs Jadwal & Ukuran Binary:** Mengaktifkan R8 (`isMinifyEnabled` + `isShrinkResources`) serta `--obfuscate` justru **memperkecil** ukuran APK dari `52.73 MB` (Week 14) menjadi `49.6 MB` sekaligus menaikkan biaya *reverse engineering* dengan tambahan waktu implementasi minimal (`missing_rules.txt` selesai dalam 1 iterasi). Sebaliknya, integrasi SQLCipher dan backend OAuth2 penuh ditunda ke fase integrasi server agar jadwal sprint 1 minggu tetap fokus pada celah risiko tertinggi di klien.

---

## 3. Refleksi Akhir

1. **Mengapa pendekatan *threat modeling* berbasis aset dan *defense-in-depth* lebih efektif dibanding memasang library keamanan secara reaktif?**  
   Pada `campus_notify`, penggunaan `flutter_secure_storage` saja ternyata tidak cukup jika `clear()` masih memanggil `deleteAll()` (menghapus `ai_api_key`), atau jika API key yang sudah aman di Keystore malah dikirim melalui URL query `?key=` lalu terbawa dalam `ClientException` ke layar UI. Pemetaan aset di `threat-model.md` membantu menutup seluruh siklus hidup data—dari input UI, penyimpanan, transport, hingga penanganan error dan artefak build.

2. **Apa pembelajaran terpenting dari verifikasi manual terhadap temuan otomatis dan rekomendasi AI?**  
   Pencarian pola statis menghasilkan *false positive* seperti `hintText: 'AIzaSy...'` di `chat_screen.dart`, sedangkan saran AI untuk `flutter_secure_storage` ternyata masih merujuk API `encryptedSharedPreferences: true` yang sudah dihapus pada versi `^11.2.0`. Selain itu, penambahan `proguard-rules.pro` sempat memicu error R8 pada kelas opsional Play Core sehingga harus diverifikasi lewat build nyata. Artinya, verifikasi manual terhadap kode terpasang dan hasil kompilasi tetap wajib sebelum perubahan dinyatakan aman.

3. **Bagaimana menentukan batas antara kontrol yang wajib diterapkan sekarang dengan risiko yang dapat diterima (*accepted risk*)?**  
   Risiko yang berdampak langsung pada kebocoran secret, paparan menu berbahaya (`triggerTestCrash`) ke pengguna rilis, atau cleartext traffic harus ditutup segera karena perbaikannya berbiaya rendah dan berdampak tinggi. Sebaliknya, risiko yang membutuhkan prasyarat eksternal atau berdampak besar ke arsitektur—seperti `signingConfig` Play Store (`RSK-001`), SQLCipher (`RSK-002`), certificate pinning (`RSK-003`), dan backend auth (`RSK-004`)—dapat diterima sementara secara transparan selama ada kontrol kompensasi dan jadwal tindak lanjut yang jelas.

4. **Gerbang kesiapan (*security gate*) apa yang wajib dipenuhi sebelum `campus_notify` benar-benar dirilis ke publik?**  
   Sebelum distribusi publik, proyek wajib mengganti `applicationId` `com.example.campus_notify` ke domain resmi institusi, beralih ke *production keystore* melalui CI/CD secrets (`RSK-001`), menghubungkan `AuthRepositoryImpl` ke backend otorisasi nyata (`RSK-004`), mengaktifkan *certificate pinning* dengan minimal 1 backup pin jika backend produksi sudah tetap (`RSK-003`), serta mengintegrasikan upload file simbol `build/symbols/` dan `mapping.txt` ke Crashlytics secara otomatis.
