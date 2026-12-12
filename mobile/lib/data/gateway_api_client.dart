import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import 'models/analysis_result.dart';

class GatewayException implements Exception {
  const GatewayException({
    required this.code,
    required this.message,
    this.statusCode,
  });

  final String code;
  final String message;
  final int? statusCode;

  @override
  String toString() => 'GatewayException($code, status=$statusCode): $message';
}

abstract class GatewayApiClient {
  Future<GatewayHealth> checkHealth(String baseUrl);

  Future<GeminiAssessment> analyzeNutrition({
    required String baseUrl,
    required String ocrText,
    Uint8List? cropImageBytes,
  });
}

class HttpGatewayApiClient implements GatewayApiClient {
  HttpGatewayApiClient({http.Client? client})
      : _client = client ?? http.Client();

  final http.Client _client;

  static const Duration _healthTimeout = Duration(seconds: 6);
  static const Duration _analyzeTimeout = Duration(seconds: 60);

  @override
  Future<GatewayHealth> checkHealth(String baseUrl) async {
    final uri = Uri.parse('$baseUrl/health');
    try {
      final response = await _client.get(uri).timeout(_healthTimeout);
      if (response.statusCode != 200) {
        throw _parseError(response.statusCode, response.body);
      }
      final json = jsonDecode(response.body) as Map<String, dynamic>;
      return GatewayHealth.fromJson(json);
    } on TimeoutException {
      throw const GatewayException(
        code: 'timeout',
        message: 'Server Gateway tidak merespons (timeout).',
      );
    } on SocketException {
      throw const GatewayException(
        code: 'unreachable',
        message: 'Tidak dapat terhubung ke server Gateway. Periksa URL & Wi-Fi.',
      );
    } on http.ClientException {
      throw const GatewayException(
        code: 'network_error',
        message: 'Gagal menghubungi server Gateway.',
      );
    }
  }

  @override
  Future<GeminiAssessment> analyzeNutrition({
    required String baseUrl,
    required String ocrText,
    Uint8List? cropImageBytes,
  }) async {
    final uri = Uri.parse('$baseUrl/api/v1/analyze-nutrition');
    final body = <String, dynamic>{
      'ocr_text': ocrText,
      if (cropImageBytes != null && cropImageBytes.isNotEmpty) ...{
        'crop_image_base64': base64Encode(cropImageBytes),
        'crop_mime_type': 'image/jpeg',
      },
    };

    try {
      final response = await _client
          .post(
            uri,
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode(body),
          )
          .timeout(_analyzeTimeout);

      if (response.statusCode != 200) {
        throw _parseError(response.statusCode, response.body);
      }

      final json = jsonDecode(response.body) as Map<String, dynamic>;
      return GeminiAssessment.fromJson(json);
    } on GatewayException {
      rethrow;
    } on TimeoutException {
      throw const GatewayException(
        code: 'timeout',
        message: 'Permintaan ke Gemini Gateway melebihi batas waktu. Coba lagi.',
      );
    } on SocketException {
      throw const GatewayException(
        code: 'unreachable',
        message:
            'Server Gemini Gateway tidak dapat dijangkau. Pastikan backend aktif dan URL benar.',
      );
    } on http.ClientException {
      throw const GatewayException(
        code: 'network_error',
        message: 'Terjadi gangguan jaringan saat menghubungi Gemini Gateway.',
      );
    }
  }

  GatewayException _parseError(int statusCode, String rawBody) {
    try {
      final decoded = jsonDecode(rawBody);
      if (decoded is Map<String, dynamic>) {
        final errorObj = decoded['error'];
        if (errorObj is Map<String, dynamic>) {
          return GatewayException(
            code: (errorObj['code'] ?? 'server_error').toString(),
            message: (errorObj['message'] ?? 'Permintaan ditolak server.').toString(),
            statusCode: statusCode,
          );
        }
      }
    } catch (_) {
      // Fall through to generic message
    }
    return GatewayException(
      code: 'http_$statusCode',
      message: 'Server mengembalikan status error ($statusCode).',
      statusCode: statusCode,
    );
  }
}
