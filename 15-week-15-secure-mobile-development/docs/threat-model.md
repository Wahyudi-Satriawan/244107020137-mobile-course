# Threat Model Aplikasi `campus_notify` (Minggu 15)

**Modul:** #15 | Secure Mobile Development (OWASP Mobile Top 10 2024)  
**Aplikasi:** `campus_notify` (`com.example.campus_notify`, v`1.2.0+3`)  
**Penyusun:** Wahyudi Satriawan Hamid (NIM: `244107020137`)  
**Kelas / Prodi:** TI 3H — D-IV Teknik Informatika, Politeknik Negeri Malang  
**Subdirektori Proyek:** [`campus_notify/`](../campus_notify/)  
**Dokumentasi Induk:** [`README.md`](../README.md)

---

## 1. Konteks Arsitektur & Batas Kepercayaan (*Trust Boundaries*)

Aplikasi `campus_notify` dibangun menggunakan Flutter `3.47.1` / Dart `3.13.1` dengan arsitektur berlapis berbasis Riverpod (`^3.4.3`) dan `go_router` (`^18.0.2`). Alur data utama melibatkan penyimpanan lokal, API eksternal, serta layanan telemetri dan notifikasi cloud:

1. **Presentasi & Navigasi:** `LoginPage`, `HomePage`, `AnnouncementPage`, `NotesPage`, dan `ChatScreen`.
2. **Penyimpanan Lokal Perangkat:**
   * `flutter_secure_storage` (`^11.2.0`) melalui [`SecureTokenStore`](../campus_notify/lib/core/storage/token_store.dart) (`access_token`, `refresh_token`) dan [`AiService`](../campus_notify/lib/ai/ai_service.dart) (`ai_api_key`).
   * SQLite (`sqflite` `^2.4.4+2`) melalui [`NoteLocalDataSourceImpl`](../campus_notify/lib/features/notes/data/datasources/note_local_data_source.dart) untuk database `notes.db` dan cache memori pada [`NoteRepositoryImpl`](../campus_notify/lib/features/notes/data/repositories/note_repository_impl.dart).
3. **Komunikasi Jaringan:**
   * `dio` (`^5.11.1`) pada [`buildApiClient()`](../campus_notify/lib/core/network/api_client.dart) untuk endpoint kampus (`API_BASE_URL` via `--dart-define`).
   * `http` (`^1.6.0`) pada [`AiService`](../campus_notify/lib/ai/ai_service.dart) ke Gemini API (`generativelanguage.googleapis.com`).
   * `cached_network_image` (`^3.4.1`) untuk gambar thumbnail pengumuman publik.
4. **Layanan Cloud & Telemetri:** Firebase Core, Firebase Messaging (FCM), Firebase Analytics, dan Firebase Crashlytics ([`TelemetryService`](../campus_notify/lib/core/telemetry_service.dart)).

```mermaid
flowchart LR
    U["Pengguna / UI Flutter"] -->|"Input Login & API Key"| S["SecureTokenStore (KeyStore/Keychain)"]
    U -->|"Tambah/Baca Catatan"| DB["SQLite notes.db (sqflite)"]
    U -->|"Menu / Aksi Aplikasi"| TEL["TelemetryService (Analytics & Crashlytics)"]
    S -->|"Bearer Token (Header)"| DIO["Dio ApiClient (HTTPS + Timeout)"]
    S -->|"x-goog-api-key (Header)"| AI["AiService (http.Client HTTPS)"]
    DIO -->|"Batas Kepercayaan Jaringan"| API["Backend Kampus (API_BASE_URL)"]
    AI -->|"Batas Kepercayaan Jaringan"| GEM["Gemini API (HTTPS)"]
    TEL -->|"Event & Crash Non-PII"| FB["Firebase Cloud"]
```

---

## 2. Pemodelan Ancaman (*Threat Modeling*) Berbasis 6 Aset Utama

Penilaian mengacu pada **OWASP Mobile Top 10 (2024)**:
* `M1` Improper Credential Usage, `M2` Inadequate Supply Chain Security, `M3` Insecure Authentication/Authorization, `M4` Insufficient Input/Output Validation, `M5` Insecure Communication, `M6` Inadequate Privacy Controls, `M7` Insufficient Binary Protections, `M8` Security Misconfiguration, `M9` Insecure Data Storage, `M10` Insufficient Cryptography.

| No | Aset Utama | Jalur Serangan (*Attack Vector*) | OWASP 2024 | Kontrol Awal (Baseline Week 14) | Kontrol Hardening Baru (Week 15) | Likelihood (Awal → Akhir) | Impact | Risiko (Awal → Akhir) |
| :-: | :--- | :--- | :---: | :--- | :--- | :---: | :---: | :---: |
| **1** | **Token Autentikasi** (`access_token`, `refresh_token`) | Ekstraksi data dari perangkat yang di-root / backup ADB; pengambilalihan sesi; pre-fill kredensial dummy di build release; penghapusan tidak sengaja saat `deleteAll()`. | `M1`, `M3`, `M9` | Menggunakan `FlutterSecureStorage()` tanpa `AndroidOptions` eksplisit; `TokenStore.clear()` memanggil `deleteAll()`; field login pre-filled tanpa guard `kDebugMode`. | Refactor menjadi `TokenStore` interface + `SecureTokenStore`; `AndroidOptions` eksplisit (`RSA_ECB_OAEPwithSHA_256andMGF1Padding` + `AES_GCM_NoPadding`, `resetOnError: true`, `migrateOnAlgorithmChange: true`); `clear()` hanya menghapus key token auth; pre-fill login dibungkus `kDebugMode`. | Tinggi → Rendah | Tinggi | **Tinggi → Rendah** |
| **2** | **Gemini API Key Pengguna** (`ai_api_key`) | Penyadapan atau kebocoran API key lewat URL query string (`?key=...`) pada proxy/HTTP logs; eksposur key dalam pesan exception jaringan/API ke UI & Crashlytics; terhapus oleh `TokenStore.clear()`. | `M1`, `M5`, `M6`, `M9` | Key dikirim melalui query URL `?key=$apiKey`; `catch (e)` meneruskan `$e` mentah ke `AiServiceException`; `TokenStore.clear()` memanggil `deleteAll()`. | Key dipindah ke HTTP header `'x-goog-api-key'`; timeout 20 detik eksplisit; pesan error jaringan tidak mengekspos `$e` mentah; pesan error API disanitasi via `redactSensitive()` & penghapusan key; `AndroidOptions` konsisten. | Tinggi → Rendah | Tinggi | **Tinggi → Rendah** |
| **3** | **Data Catatan Lokal** (`notes.db` di SQLite) | Pengambilan salinan database melalui `adb backup` atau cloud backup perangkat; kebocoran path/struktur SQLite melalui pesan error mentah ke UI. | `M9`, `M8` | Database SQLite `notes.db` tidak terenkripsi; `android:allowBackup` belum diset `false`; `NoteRepositoryImpl` mengembalikan `LocalFailure('...: $e')`. | `android:allowBackup="false"` pada `AndroidManifest.xml`; validasi input judul via `ValidateNote`; pesan error SQLite mentah disaring dari UI dan dicatat teredaksi hanya di debug (`safeDebugLog`). *(SQLCipher dicatat sebagai risiko sisa `RSK-002`)*. | Sedang → Rendah | Sedang | **Sedang → Rendah** |
| **4** | **Konfigurasi Endpoint & Integritas Komunikasi Jaringan** (`API_BASE_URL`, TLS) | Downgrade ke HTTP cleartext; serangan Man-in-the-Middle (MitM) apabila CA tidak tepercaya diizinkan; koneksi menggantung tanpa timeout; URL environment ter-hardcode. | `M5`, `M8` | `baseUrl` hardcoded di `api_client.dart`; tidak ada `network_security_config.xml` maupun `android:usesCleartextTraffic="false"`; tidak ada timeout pada `Dio` dan `http`. | `String.fromEnvironment('API_BASE_URL', ...)` (`--dart-define`); timeout 15 detik pada `Dio` (`connect`, `receive`, `send`); `network_security_config.xml` dengan `cleartextTrafficPermitted="false"` dan `<certificates src="system" />`; `android:usesCleartextTraffic="false"`. *(Pinning dicatat sebagai `RSK-003`)*. | Sedang → Rendah | Tinggi | **Tinggi → Rendah-Sedang** |
| **5** | **Artefak Binary Rilis & Konfigurasi Platform** (`AndroidManifest.xml`, APK/AAB, `google-services.json`) | *Reverse engineering* kode Dart/Java untuk memetakan logika & endpoint; penyertaan debug tools/resource tidak terpakai; kebocoran file `.env`, keystore, atau debug symbols ke Git. | `M7`, `M8`, `M2` | `buildTypes.release` tidak mengatur `isMinifyEnabled`, `isShrinkResources`, maupun `proguardFiles`; APK dibangun tanpa `--obfuscate`; `.gitignore` belum eksplisit menutup `.env*`, `key.properties`, dan `build/symbols/`. | Aktifkan `isMinifyEnabled = true`, `isShrinkResources = true`, dan `proguard-rules.pro` (R8); build `--obfuscate --split-debug-info=build/symbols`; perkuat `.gitignore` untuk `.env*`, `build/symbols/`, `*.jks`, `*.keystore`, `key.properties`, dan `google-services.json`. *(Debug signing dicatat sebagai `RSK-001`)*. | Tinggi → Rendah | Sedang | **Tinggi → Rendah** |
| **6** | **Telemetri, Log Error & Layar Sensitif** (Crashlytics, Analytics, UI Error Dialog) | Pengguna akhir pada build rilis memicu crash fatal sengaja lewat `Menu Uji Beta`; kebocoran token/password/URL melalui log debug atau pesan exception di UI dan Crashlytics. | `M6`, `M8`, `M4` | `PopupMenuButton` "Menu Uji Beta" aktif di build release; `LoginPage` menampilkan `'Error: ${authState.error}'`; tidak ada helper redaksi log. | Menu Uji Beta dan handler-nya dibatasi `kDebugMode || ENABLE_BETA_TOOLS`; `LogRedactor` (`redactSensitive` + `safeDebugLog` berbasis `kDebugMode`); error di `LoginPage`, `ChatNotifier`, `AiService`, dan `NoteRepositoryImpl` disanitasi; FCM token di UI tetap dipotong 12 karakter via `truncateToken()`. | Sedang → Rendah | Sedang | **Sedang → Rendah** |

---

## 3. Kesimpulan Perubahan Postur Risiko

Setelah penerapan 6 paket *hardening* pada Tahap 2:
* Seluruh risiko kategori **Tinggi** yang disebabkan oleh kebocoran API key di URL, penghapusan lintas kunci di secure storage, ketiadaan proteksi cleartext/backup Android, serta ketiadaan obfuscation/R8 pada binary rilis telah diturunkan ke tingkat **Rendah** (atau **Rendah–Sedang** untuk aspek jaringan tanpa *certificate pinning* pada domain placeholder).
* Risiko tersisa yang membutuhkan prasyarat infrastruktur produksi (Production Keystore, SQLCipher, Certificate Pinning CA produksi, dan Backend Auth Server) didokumentasikan secara eksplisit pada [`docs/risk-register.md`](risk-register.md).
