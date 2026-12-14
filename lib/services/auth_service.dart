import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;

class AuthService {
  static const String _baseUrl = 'https://reqres.in/api';
  static const String _apiKey = 'reqres-free-v1';
  static const Duration _timeout = Duration(seconds: 15);

  Map<String, String> get _defaultHeaders => {
    'Content-Type': 'application/json',
    'x-api-key': _apiKey,
  };

  Future<String> login(String email, String password) {
    return _authenticate(
      endpoint: 'login',
      email: email,
      password: password,
      fallbackError: 'Email atau password salah',
    );
  }

  Future<String> register(String email, String password) {
    return _authenticate(
      endpoint: 'register',
      email: email,
      password: password,
      fallbackError: 'Registrasi gagal',
    );
  }

  Future<String> _authenticate({
    required String endpoint,
    required String email,
    required String password,
    required String fallbackError,
  }) async {
    try {
      final response = await http
          .post(
        Uri.parse('$_baseUrl/$endpoint'),
        headers: _defaultHeaders,
        body: jsonEncode({
          'email': email.trim(),
          'password': password,
        }),
      )
          .timeout(_timeout);

      final data = _tryDecode(response.body);
      final token = data?['token'];

      if (response.statusCode == 200 && token != null) {
        return token.toString();
      }
      throw Exception(data?['error'] ?? fallbackError);
    } on TimeoutException {
      throw Exception('Koneksi timeout, coba lagi');
    } on http.ClientException {
      throw Exception('Tidak dapat terhubung ke server');
    }
  }

  Future<Map<String, dynamic>> fetchProtectedProfile(
      String token, {
        int userId = 2,
      }) async {
    try {
      final response = await http
          .get(
        Uri.parse('$_baseUrl/users/$userId'),
        headers: {
          ..._defaultHeaders,
          'Authorization': 'Bearer $token',
        },
      )
          .timeout(_timeout);

      final data = _tryDecode(response.body);
      if (response.statusCode == 200 && data != null) {
        return data;
      }
      throw Exception('Sesi tidak valid atau akses ditolak');
    } on TimeoutException {
      throw Exception('Koneksi timeout, coba lagi');
    } on http.ClientException {
      throw Exception('Tidak dapat terhubung ke server');
    }
  }

  /// Decode aman: mengembalikan null jika body bukan JSON object.
  Map<String, dynamic>? _tryDecode(String body) {
    try {
      final decoded = jsonDecode(body);
      return decoded is Map<String, dynamic> ? decoded : null;
    } on FormatException {
      return null;
    }
  }
}