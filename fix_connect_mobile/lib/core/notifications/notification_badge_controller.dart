import 'package:fix_connect_mobile/core/di/injection_container.dart';
import 'package:fix_connect_mobile/features/notifications/data/datasources/notifications_remote_datasource.dart';
import 'package:fix_connect_mobile/features/notifications/data/models/notification_model.dart';
import 'package:flutter/foundation.dart';

/// Tracks unread notification red-dot badges for bottom-navigation tabs.
class NotificationBadgeController extends ChangeNotifier {
  NotificationBadgeController._();

  static final NotificationBadgeController instance =
      NotificationBadgeController._();

  bool _artisanOrders = false;
  bool _artisanEarnings = false;
  bool _customerBookings = false;
  List<NotificationModel> _cached = const [];

  /// Returns the set of tab indices that should display a red dot.
  Set<int> badgeIndices({required bool isArtisan}) {
    if (isArtisan) {
      return {if (_artisanOrders) 0, if (_artisanEarnings) 1};
    }
    return {if (_customerBookings) 2};
  }

  /// Marks the appropriate tab badge based on backend `NotificationType`.
  void onNotificationType(String? type) {
    final normalized = (type ?? '').toUpperCase();
    var changed = false;

    if (normalized == 'BOOKING_COMPLETED' || normalized == 'PAYMENT_SUCCESS') {
      if (!_artisanEarnings) {
        _artisanEarnings = true;
        changed = true;
      }
      if (!_customerBookings) {
        _customerBookings = true;
        changed = true;
      }
    } else if (normalized == 'BOOKING_REQUESTED' ||
        normalized == 'BOOKING_QUOTE_ACCEPTED' ||
        normalized == 'BOOKING_DISPUTED') {
      if (!_artisanOrders) {
        _artisanOrders = true;
        changed = true;
      }
    } else if (normalized == 'BOOKING_QUOTE_SENT' ||
        normalized == 'BOOKING_DECLINED' ||
        normalized == 'BOOKING_PENDING_CONFIRMATION' ||
        normalized == 'BOOKING_CONFIRMED' ||
        normalized == 'PAYMENT_REFUNDED') {
      if (!_customerBookings) {
        _customerBookings = true;
        changed = true;
      }
    } else if (normalized == 'BOOKING_CANCELLED' || normalized.isEmpty) {
      if (!_artisanOrders || !_customerBookings) {
        _artisanOrders = true;
        _customerBookings = true;
        changed = true;
      }
    }

    if (changed) notifyListeners();
  }

  /// Recomputes all tab badges from [list] (only unread notifications light up).
  void syncFromList(List<NotificationModel> list) {
    _cached = list;
    var nextArtisanOrders = false;
    var nextArtisanEarnings = false;
    var nextCustomerBookings = false;

    for (final n in list) {
      if (n.isRead) continue;
      switch (n.type) {
        case NotificationType.payment:
          nextArtisanEarnings = true;
          nextCustomerBookings = true;
        case NotificationType.bookingConfirmed:
        case NotificationType.bookingReminder:
          nextArtisanOrders = true;
          nextCustomerBookings = true;
        case NotificationType.reviewRequest:
        case NotificationType.promo:
          break;
      }
    }

    if (nextArtisanOrders != _artisanOrders ||
        nextArtisanEarnings != _artisanEarnings ||
        nextCustomerBookings != _customerBookings) {
      _artisanOrders = nextArtisanOrders;
      _artisanEarnings = nextArtisanEarnings;
      _customerBookings = nextCustomerBookings;
      notifyListeners();
    }
  }

  /// Fetches notifications from the backend and syncs unread tab badges.
  Future<void> syncFromUnread() async {
    try {
      final list = await sl<NotificationsRemoteDataSource>().getNotifications();
      syncFromList(list);
    } catch (_) {
      // Non-critical UI indicator; ignore network errors.
    }
  }

  /// Clears the badge for [tabIndex] when tapped and marks matching unread
  /// notifications as read on the backend so the dot stays cleared.
  void clearForTab(int tabIndex, {required bool isArtisan}) {
    var changed = false;
    final typesToMark = <NotificationType>{};

    if (isArtisan) {
      if (tabIndex == 0 && _artisanOrders) {
        _artisanOrders = false;
        changed = true;
        typesToMark.addAll([
          NotificationType.bookingConfirmed,
          NotificationType.bookingReminder,
        ]);
      } else if (tabIndex == 1 && _artisanEarnings) {
        _artisanEarnings = false;
        changed = true;
        typesToMark.add(NotificationType.payment);
      }
    } else if (tabIndex == 2 && _customerBookings) {
      _customerBookings = false;
      changed = true;
      typesToMark.addAll([
        NotificationType.bookingConfirmed,
        NotificationType.bookingReminder,
        NotificationType.payment,
      ]);
    }

    if (changed) {
      notifyListeners();
      _markTypesRead(typesToMark);
    }
  }

  Future<void> _markTypesRead(Set<NotificationType> types) async {
    if (types.isEmpty) return;
    final ds = sl<NotificationsRemoteDataSource>();
    final unread = _cached.where((n) => !n.isRead && types.contains(n.type));
    for (final n in unread) {
      n.isRead = true;
      ds.markRead(n.id).catchError((_) {});
    }
  }
}
