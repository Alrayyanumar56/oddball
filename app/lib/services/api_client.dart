import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

/// A failed API call, with a message fit to show the player.
class ApiException implements Exception {
  const ApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}

/// Talks to the Oddball API (ASP.NET Core). Every call has a timeout, and
/// every failure becomes an [ApiException] so screens can show one clear line.
class ApiClient {
  ApiClient({required String baseUrl, required this.installId, http.Client? client})
      : _baseUrl = baseUrl,
        _client = client ?? http.Client();

  /// The deployed API on Azure App Service. For a local API on the Android
  /// emulator run with --dart-define=API_BASE_URL=http://10.0.2.2:5080
  static const String defaultBaseUrl = String.fromEnvironment('API_BASE_URL',
      defaultValue: 'https://oddball-api-hma0cwarcyf5dtbg.uaenorth-01.azurewebsites.net');

  String _baseUrl;
  final String installId;
  final http.Client _client;
  /// Long enough for the free Azure plan to wake from sleep (often 20-40 s).
  static const Duration _timeout = Duration(seconds: 45);

  String get baseUrl => _baseUrl;
  set baseUrl(String value) => _baseUrl = value.endsWith('/') ? value.substring(0, value.length - 1) : value;

  Map<String, String> get _headers => {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        'X-Install-Id': installId,
      };

  Future<dynamic> get(String path) => _send(() => _client.get(Uri.parse('$_baseUrl$path'), headers: _headers));

  Future<dynamic> post(String path, Object body) =>
      _send(() => _client.post(Uri.parse('$_baseUrl$path'), headers: _headers, body: jsonEncode(body)));

  Future<dynamic> put(String path, Object body) =>
      _send(() => _client.put(Uri.parse('$_baseUrl$path'), headers: _headers, body: jsonEncode(body)));

  Future<dynamic> delete(String path) => _send(() => _client.delete(Uri.parse('$_baseUrl$path'), headers: _headers));

  Future<dynamic> _send(Future<http.Response> Function() request) async {
    final http.Response response;
    try {
      response = await request().timeout(_timeout);
    } on TimeoutException {
      throw const ApiException('The server took too long to answer.');
    } catch (_) {
      throw const ApiException('No connection to the server.');
    }
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return response.body.isEmpty ? null : jsonDecode(response.body);
    }
    throw ApiException(_problemMessage(response), statusCode: response.statusCode);
  }

  /// Reads ASP.NET Core ProblemDetails ("title" and "errors") into one sentence.
  static String _problemMessage(http.Response response) {
    try {
      final body = jsonDecode(response.body);
      if (body is Map) {
        final errors = body['errors'];
        if (errors is Map && errors.isNotEmpty) {
          return errors.values.expand((v) => v is List ? v : [v]).join(' ');
        }
        if (body['title'] is String) return body['title'] as String;
      }
    } catch (_) {
      // Not JSON: fall through to a generic message.
    }
    return 'The server answered with an error (${response.statusCode}).';
  }

  // Endpoint helpers -----------------------------------------------------------

  Future<Map<String, dynamic>> catalog() async => Map<String, dynamic>.from(await get('/api/v1/catalog') as Map);

  Future<Map<String, dynamic>> deck(String key, int since) async =>
      Map<String, dynamic>.from(await get('/api/v1/decks/$key?since=$since') as Map);

  /// [kind] is word-pairs, phrases or prompts.
  Future<Map<String, dynamic>> list(String kind, int since) async =>
      Map<String, dynamic>.from(await get('/api/v1/$kind?since=$since') as Map);

  Future<List<dynamic>> numberThemes(String region) async => await get('/api/v1/number-themes?region=$region') as List;

  Future<List<dynamic>> itemWeights(String deck) async => await get('/api/v1/item-weights?deck=$deck') as List;

  Future<Map<String, dynamic>> postEvents(List<Map<String, dynamic>> events) async =>
      Map<String, dynamic>.from(await post('/api/v1/events', {'installId': installId, 'events': events}) as Map);

  Future<Map<String, dynamic>> createPack(String name, List<String> items) async =>
      Map<String, dynamic>.from(await post('/api/v1/custom-packs', {'name': name, 'items': items}) as Map);

  Future<Map<String, dynamic>> updatePack(String id, String name, List<String> items) async =>
      Map<String, dynamic>.from(await put('/api/v1/custom-packs/$id', {'name': name, 'items': items}) as Map);

  Future<void> deletePack(String id) => delete('/api/v1/custom-packs/$id');

  Future<Map<String, dynamic>> packByCode(String code) async =>
      Map<String, dynamic>.from(await get('/api/v1/custom-packs/code/${Uri.encodeComponent(code.trim().toUpperCase())}') as Map);
}
