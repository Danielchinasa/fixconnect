import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:fix_connect_mobile/core/errors/exceptions.dart';
import 'package:fix_connect_mobile/core/errors/failures.dart';

/// Extracts a clean, user-visible error message from any backend exception,
/// [Failure], or [DioException], stripping raw Dart exception prefixes like
/// `ServerException(400): ` or `Exception: `.
class ErrorMessage {
  ErrorMessage._();

  /// Parses an error message from a raw backend response body.
  ///
  /// Handles common NestJS / Express / gateway error shapes:
  /// - `{ "message": "Invalid account number" }`
  /// - `{ "message": ["accountNumber must be 10 digits", "..."] }`
  /// - `{ "data": { "message": "..." } }`
  /// - `{ "errors": ["..."] }` or `{ "error": "..." }` or `{ "detail": "..." }`
  /// - Raw JSON-encoded string or plain text error string
  static String? extractFromResponseData(dynamic data) {
    if (data == null) return null;

    if (data is String) {
      final trimmed = data.trim();
      if (trimmed.isEmpty) return null;
      if (trimmed.startsWith('{') || trimmed.startsWith('[')) {
        try {
          return extractFromResponseData(jsonDecode(trimmed));
        } catch (_) {
          // Fall through to plain-text handling.
        }
      }
      // Avoid dumping raw HTML error pages to users.
      if (trimmed.startsWith('<!DOCTYPE') || trimmed.startsWith('<html')) {
        return null;
      }
      return trimmed;
    }

    if (data is List) {
      final parts = data
          .map(extractFromResponseData)
          .whereType<String>()
          .where((s) => s.isNotEmpty)
          .toList();
      return parts.isEmpty ? null : parts.join('\n');
    }

    if (data is Map) {
      for (final key in const ['message', 'detail', 'errors', 'error']) {
        if (data.containsKey(key) && data[key] != null) {
          final extracted = extractFromResponseData(data[key]);
          if (extracted != null && extracted.isNotEmpty) return extracted;
        }
      }
      if (data['data'] != null) {
        final nested = extractFromResponseData(data['data']);
        if (nested != null && nested.isNotEmpty) return nested;
      }
    }

    return null;
  }

  /// Returns the clean backend/user-readable message for any thrown [error].
  static String from(
    Object error, {
    String fallback = 'Something went wrong. Please try again.',
  }) {
    if (error is ServerException) {
      return error.message.trim().isNotEmpty ? error.message.trim() : fallback;
    }
    if (error is NetworkException) {
      final msg = error.message.trim();
      if (msg.isEmpty ||
          msg.toLowerCase().contains('socketexception') ||
          msg.toLowerCase().contains('connection failed')) {
        return 'No internet connection. Please check your network and try again.';
      }
      return msg;
    }
    if (error is Failure) {
      return error.message.trim().isNotEmpty ? error.message.trim() : fallback;
    }
    if (error is DioException) {
      final fromBody = extractFromResponseData(error.response?.data);
      if (fromBody != null && fromBody.isNotEmpty) return fromBody;
      final msg = error.message?.trim();
      if (msg != null && msg.isNotEmpty) return msg;
      return fallback;
    }

    var raw = error.toString().trim();
    raw = raw.replaceFirst(RegExp(r'^ServerException\([^)]*\):\s*'), '');
    raw = raw.replaceFirst(RegExp(r'^NetworkException:\s*'), '');
    raw = raw.replaceFirst(RegExp(r'^DioException[^:]*:\s*'), '');
    raw = raw.replaceFirst(RegExp(r'^Exception:\s*'), '');
    raw = raw.trim();

    return raw.isNotEmpty ? raw : fallback;
  }
}
