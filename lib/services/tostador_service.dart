import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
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
    debugPrint('[TostadorService] login phone=$phone url=${AppConfig.tostadorBase}/login');
    final res = await _client.post(
      Uri.parse('${AppConfig.tostadorBase}/login'),
      headers: _headers,
      body: jsonEncode({'phone': phone}),
    );
    debugPrint('[TostadorService] login ← ${res.statusCode} body=${res.body}');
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
    debugPrint('[TostadorService] getEvents → $uri');
    final res = await _client.get(uri, headers: _headers);
    debugPrint('[TostadorService] getEvents ← ${res.statusCode} body=${res.body}');
    if (res.statusCode != 200) throw Exception('Error cargando eventos');
    final list = jsonDecode(res.body) as List;
    final events = list.map((e) => RoastEvent.fromJson(e as Map<String, dynamic>)).toList();
    debugPrint('[TostadorService] getEvents parsed ${events.length} events: ${events.map((e) => "${e.id} status=${e.status} isPlanned=${e.isPlanned}").join(", ")}');
    return events;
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
    debugPrint('[TostadorService] startEvent eventId=$eventId profileId=$profileId');
    final res = await _client.post(
      Uri.parse('${AppConfig.tostadorBase}/events/$eventId/start'),
      headers: _headers,
      body: jsonEncode({'profileId': profileId}),
    );
    debugPrint('[TostadorService] startEvent ← ${res.statusCode} body=${res.body}');
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    if (res.statusCode != 200) throw Exception(data['error'] ?? 'Error iniciando tueste');
    return DateTime.parse(data['roasted_at'] as String);
  }

  static Future<Map<String, dynamic>> completeEvent({
    required String eventId,
    required String profileId,
    required double outKg,
    String? notesText,
  }) async {
    final res = await _client.post(
      Uri.parse('${AppConfig.tostadorBase}/events/$eventId/complete'),
      headers: _headers,
      body: jsonEncode({
        'profileId': profileId,
        'outKg': outKg,
        'notesText': notesText ?? '',
      }),
    );
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    if (res.statusCode != 200) throw Exception(data['error'] ?? 'Error finalizando tueste');
    return data;
  }

  static Future<List<Map<String, dynamic>>> getPreventas(String eventId) async {
    final uri = Uri.parse('${AppConfig.tostadorBase}/events/$eventId/preventas');
    final res = await _client.get(uri, headers: _headers);
    if (res.statusCode != 200) throw Exception('Error cargando pre-ventas');
    final list = jsonDecode(res.body) as List;
    return list.map((e) => e as Map<String, dynamic>).toList();
  }

  static Future<String> uploadMedia({
    required String eventId,
    required String profileId,
    required File file,
  }) async {
    final bytes = await file.readAsBytes();
    final ext   = file.path.split('.').last.toLowerCase();
    final mime  = ext == 'mp4' || ext == 'mov' ? 'video/$ext' : 'image/$ext';
    final fname = '${DateTime.now().millisecondsSinceEpoch}.$ext';

    // Paso 1 — obtener URL firmada del backend
    final signRes = await _client.post(
      Uri.parse('${AppConfig.tostadorBase}/events/$eventId/media/sign'),
      headers: _headers,
      body: jsonEncode({'profileId': profileId, 'filename': fname, 'mimeType': mime}),
    );
    final signData = jsonDecode(signRes.body) as Map<String, dynamic>;
    if (signRes.statusCode != 200) {
      throw Exception(signData['error'] ?? 'Error obteniendo URL firmada');
    }
    final signedUrl = signData['signedUrl'] as String;
    final publicUrl = signData['publicUrl'] as String;

    // Paso 2 — subir bytes directamente a Supabase Storage (sin base64)
    final putRes = await _client.put(
      Uri.parse(signedUrl),
      headers: {'Content-Type': mime},
      body: bytes,
    );
    if (putRes.statusCode != 200 && putRes.statusCode != 204) {
      throw Exception('Error subiendo archivo (${putRes.statusCode})');
    }

    // Paso 3 — registrar la URL pública en el evento
    final regRes = await _client.post(
      Uri.parse('${AppConfig.tostadorBase}/events/$eventId/media/register'),
      headers: _headers,
      body: jsonEncode({'profileId': profileId, 'url': publicUrl}),
    );
    final regData = jsonDecode(regRes.body) as Map<String, dynamic>;
    if (regRes.statusCode != 200) {
      throw Exception(regData['error'] ?? 'Error registrando media');
    }
    return publicUrl;
  }

  static Future<List<String>> deleteMedia({
    required String eventId,
    required String profileId,
    required String url,
  }) async {
    final req = http.Request(
      'DELETE',
      Uri.parse('${AppConfig.tostadorBase}/events/$eventId/media'),
    );
    req.headers.addAll(_headers);
    req.body = jsonEncode({'profileId': profileId, 'url': url});
    final streamed = await _client.send(req);
    final body     = await streamed.stream.bytesToString();
    final data     = jsonDecode(body) as Map<String, dynamic>;
    if (streamed.statusCode != 200) {
      throw Exception(data['error'] ?? 'Error eliminando media');
    }
    return (data['media_urls'] as List).map((e) => e.toString()).toList();
  }
}
