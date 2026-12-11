import 'package:flutter/material.dart';

enum NotificationType {
  bookingConfirmed,
  bookingReminder,
  payment,
  promo,
  reviewRequest,
}

extension NotificationTypeX on NotificationType {
  IconData get icon {
    switch (this) {
      case NotificationType.bookingConfirmed: return Icons.check_circle_rounded;
      case NotificationType.bookingReminder:  return Icons.schedule_rounded;
      case NotificationType.payment:          return Icons.payments_rounded;
      case NotificationType.promo:            return Icons.local_offer_rounded;
      case NotificationType.reviewRequest:    return Icons.star_rounded;
    }
  }

  Color get color {
    switch (this) {
      case NotificationType.bookingConfirmed: return const Color(0xFF22C55E);
      case NotificationType.bookingReminder:  return const Color(0xFF004741);
      case NotificationType.payment:          return const Color(0xFF8B5CF6);
      case NotificationType.promo:            return const Color(0xFFFF9500);
      case NotificationType.reviewRequest:    return const Color(0xFFFFB800);
    }
  }
}

class NotificationModel {
  final String id;
  final NotificationType type;
  final String title;
  final String body;
  final String? bookingId;
  final DateTime time;
  bool isRead;

  NotificationModel({
    required this.id,
    required this.type,
    required this.title,
    required this.body,
    this.bookingId,
    required this.time,
    this.isRead = false,
  });

  factory NotificationModel.fromJson(Map<String, dynamic> json) {
    final rawType = (json['type'] as String? ?? '').toLowerCase();
    final type = switch (rawType) {
      'payment' => NotificationType.payment,
      'promo' => NotificationType.promo,
      'review' || 'review_request' || 'reviewrequest' =>
        NotificationType.reviewRequest,
      'reminder' || 'booking_reminder' || 'bookingreminder' =>
        NotificationType.bookingReminder,
      _ => NotificationType.bookingConfirmed,
    };

    return NotificationModel(
      id: json['id'] as String? ?? '',
      type: type,
      title: json['title'] as String? ?? '',
      body: json['body'] as String? ?? '',
      bookingId: json['bookingId'] as String?,
      time: DateTime.tryParse(
            (json['createdAt'] ?? json['sentAt']) as String? ?? '',
          ) ??
          DateTime.now(),
      isRead: json['isRead'] as bool? ?? false,
    );
  }
}
