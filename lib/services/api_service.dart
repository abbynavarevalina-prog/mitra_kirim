import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

/// Service untuk komunikasi dengan backend FastAPI Mitra Kirim.
///
/// Base URL default mengarah ke backend Railway (production).
/// Untuk development lokal jalankan dengan:
///   flutter run --dart-define=API_URL=http://127.0.0.1:8000
/// Untuk Android emulator:
///   flutter run --dart-define=API_URL=http://10.0.2.2:8000
/// Untuk HP fisik, isi IP laptop, misal:
///   flutter run --dart-define=API_URL=http://192.168.1.10:8000
class ApiService {
  ApiService._();

  static const String baseUrl = String.fromEnvironment(
    'API_URL',
    defaultValue: 'https://backend-mitrakirim-production.up.railway.app',
  );

  static const String _tokenKey = 'mitra_kirim_token';
  static String? _token;

  /// Token JWT aktif, null kalau belum login.
  static String? get token => _token;

  /// Muat token yang tersimpan (panggil sekali di awal app).
  static Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    _token = prefs.getString(_tokenKey);
  }

  static Future<void> _saveToken(String value) async {
    _token = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenKey, value);
  }

  static Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
    _token = null;
  }

  // ---------- Auth ----------

  /// POST /api/auth/register — formulir pendaftaran lengkap.
  static Future<({bool ok, String message})> register(
    Map<String, dynamic> form,
  ) async {
    final res = await _send('POST', '/api/auth/register', body: form);
    return (
      ok: res.statusCode == 200,
      message: _message(res, fallback: 'Registrasi berhasil'),
    );
  }

  /// POST /api/auth/login — return token atau pesan error.
  static Future<({bool ok, String? token, String message})> login(
    String username,
    String password,
  ) async {
    final res = await _send(
      'POST',
      '/api/auth/login',
      body: {'username': username, 'password': password},
    );
    if (res.statusCode == 200) {
      final token = jsonDecode(res.body)['access_token'] as String;
      await _saveToken(token);
      return (ok: true, token: token, message: 'Login berhasil');
    }
    return (
      ok: false,
      token: null,
      message: res.statusCode == 0 || res.statusCode == 400
          ? 'Tampilan siap. Autentikasi belum aktif karena backend FastAPI belum terhubung.'
          : _message(res),
    );
  }

  /// GET /api/auth/me — data profil user yang sedang login.
  static Future<Map<String, dynamic>?> me() async {
    final res = await _send('GET', '/api/auth/me');
    if (res.statusCode == 200) {
      return jsonDecode(res.body) as Map<String, dynamic>;
    }
    return null;
  }

  /// POST /api/auth/forgot-password — minta kode OTP.
  /// Mode demo: backend ikut mengembalikan OTP di response.
  static Future<({bool ok, String? otp, String message})> forgotPassword(
    String email,
  ) async {
    final res = await _send(
      'POST',
      '/api/auth/forgot-password',
      body: {'email': email},
    );
    if (res.statusCode == 200) {
      final body = jsonDecode(res.body) as Map<String, dynamic>;
      return (
        ok: true,
        otp: body['otp'] as String?,
        message: body['pesan']?.toString() ?? 'Kode OTP dibuat',
      );
    }
    return (ok: false, otp: null, message: _message(res));
  }

  /// POST /api/auth/reset-password — ganti password dengan verifikasi OTP.
  static Future<({bool ok, String message})> resetPassword(
    String email,
    String otp,
    String passwordBaru,
  ) async {
    final res = await _send(
      'POST',
      '/api/auth/reset-password',
      body: {
        'email': email,
        'otp': otp,
        'password_baru': passwordBaru,
      },
    );
    return (
      ok: res.statusCode == 200,
      message: res.statusCode == 200
          ? 'Kata sandi berhasil diubah'
          : _message(res, fallback: 'Gagal mengubah kata sandi'),
    );
  }

  // ---------- Endpoint data (semua butuh token) ----------

  static Future<http.Response> _send(
    String method,
    String path, {
    Map<String, dynamic>? body,
    Map<String, String>? query,
  }) async {
    final uri = Uri.parse('$baseUrl$path').replace(queryParameters: query);
    final headers = <String, String>{
      'Content-Type': 'application/json',
      if (_token != null) 'Authorization': 'Bearer $_token',
    };
    final encoded = body == null ? null : jsonEncode(body);

    try {
      return await switch (method) {
        'GET' => http.get(uri, headers: headers),
        'POST' => http.post(uri, headers: headers, body: encoded),
        _ => throw ArgumentError('Method tidak didukung: $method'),
      }.timeout(const Duration(seconds: 10));
    } catch (_) {
      return http.Response(
        jsonEncode({'detail': 'Tidak bisa terhubung ke server ($baseUrl)'}),
        0,
      );
    }
  }

  static String _message(http.Response res, {String fallback = 'Terjadi kesalahan'}) {
    try {
      final body = jsonDecode(res.body);
      if (body is Map && body['detail'] != null) {
        final detail = body['detail'];
        if (detail is String) return detail;
        if (detail is List && detail.isNotEmpty) {
          return detail.first['msg']?.toString() ?? fallback;
        }
      }
    } catch (_) {}
    return fallback;
  }

  // ---------- Endpoint data ----------

  static Future<http.Response> health() => _send('GET', '/api/health');
  static Future<http.Response> summary() => _send('GET', '/api/stats/summary');
  static Future<http.Response> charts([Map<String, String>? filter]) =>
      _send('GET', '/api/stats/charts', query: filter);
  static Future<http.Response> filterOptions() =>
      _send('GET', '/api/meta/filters');
  static Future<http.Response> provinsiAsal() =>
      _send('GET', '/api/meta/provinsi-asal');
  static Future<http.Response> provinsiTujuan(String asal) =>
      _send('GET', '/api/meta/provinsi-tujuan', query: {'asal': asal});
  static Future<http.Response> reviews([Map<String, String>? query]) =>
      _send('GET', '/api/reviews', query: query);
  static Future<http.Response> transactions([Map<String, String>? query]) =>
      _send('GET', '/api/transactions', query: query);
  static Future<http.Response> routeStats(
    String asal,
    String tujuan,
  ) =>
      _send(
        'GET',
        '/api/routes/stats',
        query: {'asal': asal, 'tujuan': tujuan},
      );
  static Future<http.Response> predictChurn(Map<String, dynamic> fitur) =>
      _send('POST', '/api/predict/churn', body: fitur);
  static Future<http.Response> predictNetto(Map<String, dynamic> fitur) =>
      _send('POST', '/api/predict/netto', body: fitur);
  static Future<http.Response> chat(String pertanyaan) =>
      _send('POST', '/api/chat', body: {'pertanyaan': pertanyaan});
}
