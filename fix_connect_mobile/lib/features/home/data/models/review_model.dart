import 'package:flutter/material.dart';

class ReviewModel {
  final String id;
  final String reviewerName;
  final String reviewerInitials;
  final Color avatarColor;
  final double rating;
  final String comment;
  final String timeAgo;
  final String reviewerRole;

  const ReviewModel({
    required this.id,
    required this.reviewerName,
    required this.reviewerInitials,
    required this.avatarColor,
    required this.rating,
    required this.comment,
    required this.timeAgo,
    this.reviewerRole = 'Customer',
  });

  // ── Helpers ───────────────────────────────────────────────────────────────

  static const _palette = [
    Color(0xFF6366F1),
    Color(0xFF22C55E),
    Color(0xFFF59E0B),
    Color(0xFFEC4899),
    Color(0xFF0EA5E9),
    Color(0xFFFF9500),
  ];

  static Color _colorFromString(String s) {
    final hash = s.codeUnits.fold(0, (a, b) => a + b);
    return _palette[hash.abs() % _palette.length];
  }

  static String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  static String _timeAgo(String? iso) {
    if (iso == null) return '';
    final dt = DateTime.tryParse(iso);
    if (dt == null) return '';
    final diff = DateTime.now().difference(dt);
    if (diff.inDays >= 365) return '${diff.inDays ~/ 365}y ago';
    if (diff.inDays >= 30) return '${diff.inDays ~/ 30}mo ago';
    if (diff.inDays >= 7) return '${diff.inDays ~/ 7}w ago';
    if (diff.inDays >= 1) return '${diff.inDays}d ago';
    if (diff.inHours >= 1) return '${diff.inHours}h ago';
    return 'Just now';
  }

  factory ReviewModel.fromJson(Map<String, dynamic> json) {
    // The API may nest the reviewer under various keys.
    Map<String, dynamic>? reviewerMap;
    for (final key in ['reviewer', 'user', 'customer', 'booking']) {
      if (json[key] is Map<String, dynamic>) {
        reviewerMap = json[key] as Map<String, dynamic>;
        // If we hit 'booking', look for a nested 'customer' or 'user' inside.
        if (key == 'booking') {
          final inner = reviewerMap['customer'] ?? reviewerMap['user'];
          if (inner is Map<String, dynamic>) {
            reviewerMap = inner;
          } else {
            reviewerMap = null;
            continue;
          }
        }
        break;
      }
    }
    final firstName = (reviewerMap?['firstName'] as String? ?? '').trim();
    final lastName = (reviewerMap?['lastName'] as String? ?? '').trim();
    final fullName =
        (reviewerMap?['name'] as String?)?.trim() ??
        [firstName, lastName].where((s) => s.isNotEmpty).join(' ');
    final reviewerName = fullName.isNotEmpty ? fullName : 'Customer';

    // Parse the reviewer's role from the nested map or top-level field.
    final rawRole =
        (reviewerMap?['role'] as String? ??
                json['reviewerRole'] as String? ??
                '')
            .toLowerCase();
    final reviewerRole = switch (rawRole) {
      'artisan' => 'Artisan',
      'customer' => 'Customer',
      _ => 'Customer',
    };

    return ReviewModel(
      id: json['id'] as String? ?? '',
      reviewerName: reviewerName,
      reviewerInitials: _initials(reviewerName),
      avatarColor: _colorFromString(reviewerName),
      rating: (json['rating'] as num?)?.toDouble() ?? 0.0,
      comment: json['comment'] as String? ?? '',
      timeAgo: _timeAgo(json['createdAt'] as String?),
      reviewerRole: reviewerRole,
    );
  }
}
