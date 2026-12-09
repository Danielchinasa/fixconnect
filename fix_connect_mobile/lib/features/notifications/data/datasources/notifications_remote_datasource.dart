import 'package:fix_connect_mobile/core/constants/api_constants.dart';
import 'package:fix_connect_mobile/core/network/api_client.dart';
import 'package:fix_connect_mobile/features/notifications/data/models/notification_model.dart';

abstract interface class NotificationsRemoteDataSource {
  Future<List<NotificationModel>> getNotifications();
  Future<void> markRead(String id);
  Future<void> markAllRead();
  Future<void> registerDeviceToken({
    required String token,
    required String platform,
  });
}

class NotificationsRemoteDataSourceImpl
    implements NotificationsRemoteDataSource {
  const NotificationsRemoteDataSourceImpl(this._api);

  final ApiClient _api;

  @override
  Future<List<NotificationModel>> getNotifications() async {
    final response = await _api.get<dynamic>(ApiConstants.notifications);
    final body = response.data;
    List<dynamic> items;
    if (body is List) {
      items = body;
    } else if (body is Map<String, dynamic>) {
      final inner = body['data'] ?? body['notifications'];
      items = inner is List ? inner : const [];
    } else {
      items = const [];
    }
    return items
        .whereType<Map<String, dynamic>>()
        .map(NotificationModel.fromJson)
        .toList();
  }

  @override
  Future<void> markRead(String id) async {
    await _api.patch<dynamic>('${ApiConstants.notifications}/$id/read');
  }

  @override
  Future<void> markAllRead() async {
    await _api.patch<dynamic>('${ApiConstants.notifications}/read-all');
  }

  @override
  Future<void> registerDeviceToken({
    required String token,
    required String platform,
  }) async {
    await _api.post<dynamic>(
      ApiConstants.deviceToken,
      data: {'token': token, 'platform': platform},
    );
  }
}
