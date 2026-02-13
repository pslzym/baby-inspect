import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class ApiClient {
  static const String baseUrl = 'http://localhost:8000/api/v1';
  
  String? accessToken;
  String? refreshToken;

  final _client = http.Client();

  ApiClient() {
    _loadToken();
  }

  Future<void> _loadToken() async {
    final prefs = await SharedPreferences.getInstance();
    accessToken = prefs.getString('access_token');
    refreshToken = prefs.getString('refresh_token');
  }

  Future<void> _saveToken(String access, String refresh) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('access_token', access);
    await prefs.setString('refresh_token', refresh);
    accessToken = access;
    refreshToken = refresh;
  }

  Future<void> clearToken() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('access_token');
    await prefs.remove('refresh_token');
    accessToken = null;
    refreshToken = null;
  }

  Map<String, String> get _headers {
    final headers = {
      'Content-Type': 'application/json',
    };
    if (accessToken != null) {
      headers['Authorization'] = 'Bearer $accessToken';
    }
    return headers;
  }

  Future<http.Response> _request(
    String method,
    String endpoint, {
    dynamic body,
    bool withAuth = true,
  }) async {
    final url = Uri.parse('$baseUrl$endpoint');
    
    http.Response response;
    
    switch (method.toUpperCase()) {
      case 'GET':
        response = await _client.get(url, headers: _headers);
        break;
      case 'POST':
        response = await _client.post(
          url,
          headers: _headers,
          body: body != null ? jsonEncode(body) : null,
        );
        break;
      case 'PUT':
        response = await _client.put(
          url,
          headers: _headers,
          body: body != null ? jsonEncode(body) : null,
        );
        break;
      case 'DELETE':
        response = await _client.delete(url, headers: _headers);
        break;
      default:
        throw Exception('Unsupported HTTP method: $method');
    }

    if (response.statusCode == 401 && withAuth) {
      final refreshed = await _refreshToken();
      if (refreshed) {
        return _request(method, endpoint, body: body, withAuth: false);
      }
    }

    return response;
  }

  Future<bool> _refreshToken() async {
    if (refreshToken == null) return false;

    try {
      final response = await _client.post(
        Uri.parse('$baseUrl/auth/refresh'),
        body: jsonEncode({'refresh_token': refreshToken}),
        headers: {'Content-Type': 'application/json'},
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        await _saveToken(data['access_token'], data['refresh_token']);
        return true;
      }
    } catch (e) {
      print('Token refresh failed: $e');
    }

    await clearToken();
    return false;
  }

  Future<http.Response> get(String endpoint, {bool withAuth = true}) {
    return _request('GET', endpoint, withAuth: withAuth);
  }

  Future<http.Response> post(String endpoint, dynamic body, {bool withAuth = true}) {
    return _request('POST', endpoint, body: body, withAuth: withAuth);
  }

  Future<http.Response> put(String endpoint, dynamic body, {bool withAuth = true}) {
    return _request('PUT', endpoint, body: body, withAuth: withAuth);
  }

  Future<http.Response> delete(String endpoint, {bool withAuth = true}) {
    return _request('DELETE', endpoint, withAuth: withAuth);
  }

  Future<http.Response> uploadFile(
    String endpoint,
    File file,
    String fieldName,
  ) async {
    final url = Uri.parse('$baseUrl$endpoint');
    final request = http.MultipartRequest('POST', url);
    
    request.headers['Authorization'] = 'Bearer $accessToken';
    request.files.add(
      await http.MultipartFile.fromPath(fieldName, file.path),
    );

    final streamedResponse = await _client.send(request);
    return await http.Response.fromStream(streamedResponse);
  }
}

final apiClient = ApiClient();