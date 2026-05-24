import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import '../config/app_config.dart';
import '../models/roast_event.dart';

class TostadorService {
  static final _client = http.Client();

  static Map<String, String> get _headers => {
    'Content-Type': 'application/json',
    'Accept': 'application/json',
  };

  static Future<Map<String, dynamic>> login(String phone) async {
    final res = await _client.post(
      Uri.parse('${AppConfig.tostadorBase}/login'),
      headers: _headers,
      body: jsonEncode({'phone': phone}),
    );
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    if (res.statusCode != 200) {
      throw Exception(data['error'] ?? 'Error de acceso');
    }
    return data;
  }

  static Future<List<RoastEvent>> getEvents({
    required String profileId,
    List<String> statuses = const ['planned', 'in_progress'],
  }) async {
    final uri = Uri.parse('${AppConfig.tostadorBase}/events').replace(
      queryParameters: {
        'profileId': profileId,
        'statuses': statuses.join(','),
      },
    );
    final res = await _client.get(uri, headers: _headers);
    if (res.statusCode != 200) throw Exception('Error cargando eventos');
    final list = jsonDecode(res.body) as List;
    return list.map((e) => RoastEvent.fromJson(e as Map<String, dynamic>)).toList();
  }

  static Future<List<RoastEvent>> getHistory({
    required String profileId,
    int page = 0,
  }) async {
    final uri = Uri.parse('${AppConfig.tostadorBase}/history').replace(
      queryParameters: {'profileId': profileId, 'page': page.toString()},
    );
    final res = await _client.get(uri, headers: _headers);
    if (res.statusCode != 200) throw Exception('Error cargando historial');
    final list = jsonDecode(res.body) as List;
    return list.map((e) => RoastEvent.fromJson(e as Map<String, dynamic>)).toList();
  }

  static Future<DateTime> startEvent({
    required String eventId,
    required String profileId,
  }) async {
    final res = await _client.post(
      Uri.parse('${AppConfig.tostadorBase}/events/$eventId/start'),
      headers: _headers,
      body: jsonEncode({'profileId': profileId}),
    );
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    if (res.statusCode != 200) throw Exception(data['error'] ?? 'Error iniciando tueste');
    return DateTime.parse(data['roasted_at'] as String);
  }

  static Future<void> completeEvent({
    required String eventId,
    required String profileId,
    String? notesText,
  }) async {
    final res = await _client.post(
      Uri.parse('${AppConfig.tostadorBase}/events/$eventId/complete'),
      headers: _headers,
      body: jsonEncode({'profileId': profileId, 'notesText': notesText ?? ''}),
    );
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    if (res.statusCode != 200) throw Exception(data['error'] ?? 'Error finalizando tueste');
  }

  static Future<String> uploadMedia({
    required String eventId,
    required String profileId,
    required File file,
  }) async {
    final bytes = await file.readAsBytes();
    final ext   = file.path.split('.').last.toLowerCase();
    final mime  = ext == 'mp4' || ext == 'mov' ? 'video/$ext' : 'image/$ext';
    final b64   = 'data:$mime;base64,${base64Encode(bytes)}';
    final fname = '${DateTime.now().millisecondsSinceEpoch}.$ext';

    final res = await _client.post(
      Uri.parse('${AppConfig.tostadorBase}/events/$eventId/media'),
      headers: _headers,
      body: jsonEncode({'profileId': profileId, 'base64': b64, 'filename': fname}),
    );
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    if (res.statusCode != 200) throw Exception(data['error'] ?? 'Error subiendo media');
    return data['url'] as String;
  }
}
