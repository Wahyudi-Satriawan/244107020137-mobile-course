import 'dart:convert';

import 'package:campus_notify/ai/ai_service.dart';
import 'package:campus_notify/core/network/api_client.dart';
import 'package:campus_notify/core/security/log_redactor.dart';
import 'package:campus_notify/core/storage/token_store.dart';
import 'package:campus_notify/features/auth/domain/entities/auth_session.dart';
import 'package:campus_notify/features/auth/domain/repositories/auth_repository.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

class _FakeSecureStorage extends Fake implements FlutterSecureStorage {
  final Map<String, String> data;
  bool deleteAllCalled = false;

  _FakeSecureStorage([Map<String, String>? initial])
    : data = Map<String, String>.from(initial ?? {});

  @override
  Future<String?> read({
    required String key,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    return data[key];
  }

  @override
  Future<void> write({
    required String key,
    required String? value,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    if (value == null) {
      data.remove(key);
    } else {
      data[key] = value;
    }
  }

  @override
  Future<void> delete({
    required String key,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    data.remove(key);
  }

  @override
  Future<void> deleteAll({
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    deleteAllCalled = true;
    data.clear();
  }
}

class _FakeTokenStore implements TokenStore {
  String? _access;
  String? _refresh;

  @override
  Future<void> save({required String access, required String refresh}) async {
    _access = access;
    _refresh = refresh;
  }

  @override
  Future<String?> readAccess() async => _access;

  @override
  Future<String?> readRefresh() async => _refresh;

  @override
  Future<void> clear() async {
    _access = null;
    _refresh = null;
  }
}

class _FakeAuthRepository implements AuthRepository {
  @override
  Future<bool> isLoggedIn() async => false;

  @override
  Future<AuthSession> login({
    required String email,
    required String password,
  }) async {
    return const AuthSession(access: 'a', refresh: 'r');
  }

  @override
  Future<void> logout() async {}

  @override
  Future<String> refresh(String refreshToken) async => 'renewed';
}

class _MockHttpClient extends http.BaseClient {
  final Future<http.StreamedResponse> Function(http.BaseRequest request)
  _handler;

  _MockHttpClient(this._handler);

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) =>
      _handler(request);
}

void main() {
  group('TokenStore Security Hardening', () {
    test('save, readAccess, dan clear hanya menghapus token auth tanpa menghapus ai_api_key', () async {
      final fakeStorage = _FakeSecureStorage({
        AiService.apiKeyStorageKey: 'AIzaSyUserPersonalKey123',
      });
      final TokenStore store = SecureTokenStore(storage: fakeStorage);

      await store.save(access: 'access-123', refresh: 'refresh-456');
      expect(await store.readAccess(), equals('access-123'));
      expect(await store.readRefresh(), equals('refresh-456'));

      await store.clear();

      expect(fakeStorage.deleteAllCalled, isFalse);
      expect(await store.readAccess(), isNull);
      expect(await store.readRefresh(), isNull);
      expect(
        fakeStorage.data[AiService.apiKeyStorageKey],
        equals('AIzaSyUserPersonalKey123'),
      );
    });

    test('FakeTokenStore mengimplementasikan kontrak interface TokenStore', () async {
      final TokenStore store = _FakeTokenStore();
      await store.save(access: 'tok-a', refresh: 'tok-r');
      expect(await store.readAccess(), equals('tok-a'));
      await store.clear();
      expect(await store.readAccess(), isNull);
      expect(await store.readRefresh(), isNull);
    });
  });

  group('AiService API Key & Error Redaction', () {
    const secretKey = 'AIzaSyTestSecretKey987654';

    test('Mengirim API key di header x-goog-api-key dan TIDAK di URL request', () async {
      final fakeStorage = _FakeSecureStorage({
        AiService.apiKeyStorageKey: secretKey,
      });

      late http.BaseRequest capturedRequest;
      final mockClient = _MockHttpClient((request) async {
        capturedRequest = request;
        final body = jsonEncode({
          'candidates': [
            {
              'content': {
                'parts': [
                  {'text': 'Halo mahasiswa!'},
                ],
              },
            },
          ],
        });
        return http.StreamedResponse(Stream.value(utf8.encode(body)), 200);
      });

      final service = AiService(storage: fakeStorage, client: mockClient);
      final answer = await service.ask('Halo');

      expect(answer, equals('Halo mahasiswa!'));
      expect(capturedRequest.headers['x-goog-api-key'], equals(secretKey));
      expect(capturedRequest.url.queryParameters.containsKey('key'), isFalse);
      expect(capturedRequest.url.toString(), isNot(contains(secretKey)));
    });

    test('Negative test: exception jaringan dan error API tidak membocorkan API key', () async {
      final fakeStorage = _FakeSecureStorage({
        AiService.apiKeyStorageKey: secretKey,
      });

      final networkFailClient = _MockHttpClient((request) async {
        throw http.ClientException(
          'Socket failure for https://generativelanguage.googleapis.com?key=$secretKey',
        );
      });

      final serviceOnNetworkError = AiService(
        storage: fakeStorage,
        client: networkFailClient,
      );

      await expectLater(
        serviceOnNetworkError.ask('Tes jaringan'),
        throwsA(
          isA<AiServiceException>().having(
            (e) => e.message,
            'message',
            allOf(
              contains('Koneksi gagal atau offline'),
              isNot(contains(secretKey)),
              isNot(contains('https://')),
            ),
          ),
        ),
      );

      final apiErrorClient = _MockHttpClient((request) async {
        final errorPayload = jsonEncode({
          'error': {
            'code': 400,
            'message': 'API key not valid: $secretKey',
          },
        });
        return http.StreamedResponse(
          Stream.value(utf8.encode(errorPayload)),
          400,
        );
      });

      final serviceOnApiError = AiService(
        storage: fakeStorage,
        client: apiErrorClient,
      );

      await expectLater(
        serviceOnApiError.ask('Tes error API'),
        throwsA(
          isA<AiServiceException>().having(
            (e) => e.message,
            'message',
            allOf(
              contains('[REDACTED]'),
              isNot(contains(secretKey)),
            ),
          ),
        ),
      );
    });
  });

  group('LogRedactor', () {
    test('Menyamarkan pola Bearer, AIza..., key=..., password, dan token', () {
      const raw =
          'Authorization: Bearer eyJhbGciOi.payload.sig '
          'url=https://api.test/v1?key=rahasia123&mode=fast '
          'gemini=AIzaSySecretKeyABCDEF '
          'password=MyPass123 token=tok_xyz_999';

      final redacted = redactSensitive(raw);

      expect(redacted, contains('Bearer [REDACTED]'));
      expect(redacted, contains('key=[REDACTED]&mode=fast'));
      expect(redacted, contains('AIza[REDACTED]'));
      expect(redacted, contains('password=[REDACTED]'));
      expect(redacted, contains('token=[REDACTED]'));
      expect(redacted, isNot(contains('eyJhbGciOi')));
      expect(redacted, isNot(contains('rahasia123')));
      expect(redacted, isNot(contains('AIzaSySecretKeyABCDEF')));
      expect(redacted, isNot(contains('MyPass123')));
      expect(redacted, isNot(contains('tok_xyz_999')));
    });

    test('Tidak mengubah teks non-sensitif dan safeDebugLog berjalan aman', () {
      const safeText = 'Pengumuman akademik semester 5 tersedia.';
      expect(redactSensitive(safeText), equals(safeText));
      expect(() => safeDebugLog('Debug Bearer secret_tok'), returnsNormally);
    });
  });

  group('ApiClient Configuration', () {
    test('Menggunakan baseUrl HTTPS default dan timeout eksplisit', () {
      final dio = buildApiClient(_FakeTokenStore(), _FakeAuthRepository());

      expect(dio.options.baseUrl, equals(defaultApiBaseUrl));
      expect(dio.options.baseUrl, startsWith('https://'));
      expect(dio.options.connectTimeout, equals(const Duration(seconds: 15)));
      expect(dio.options.receiveTimeout, equals(const Duration(seconds: 15)));
      expect(dio.options.sendTimeout, equals(const Duration(seconds: 15)));
    });
  });
}
