import 'package:dio/dio.dart';
import 'package:fix_connect_mobile/core/constants/api_constants.dart';
import 'package:fix_connect_mobile/core/network/api_client.dart';
import 'package:fix_connect_mobile/features/bookings/data/models/booking_model.dart';

abstract interface class BookingRemoteDataSource {
  /// Returns all bookings for the authenticated customer.
  Future<List<BookingModel>> getMyBookings();

  /// Returns all booking orders assigned to the authenticated artisan.
  Future<List<BookingModel>> getArtisanBookings();

  /// Creates a new booking request.
  /// No price is submitted — the artisan will respond with a quote.
  Future<void> createBooking({
    required String artisanProfileId,
    required String categoryId,
    required String serviceDescription,
    required String scheduledDate,
    required String timeSlot,
    required String address,
    String? notes,
    List<String> imagePaths = const [],
  });

  /// Sends a price quote for a pending booking.
  /// `PATCH /bookings/{id}/quote` — body: `{ "quotedAmount": <number> }`
  Future<void> sendQuote({required String bookingId, required num amount});

  /// Customer accepts the artisan's quote.
  /// `PATCH /bookings/{id}/accept-quote`
  Future<void> acceptQuote({required String bookingId});

  /// Artisan declines an order.
  /// `PATCH /bookings/{id}/status` — body: `{ "status": "DECLINED" }`
  Future<void> declineOrder({required String bookingId});

  /// Artisan starts a confirmed booking.
  /// `PATCH /bookings/{id}/status` — body: `{ "status": "IN_PROGRESS" }`
  Future<void> startJob({required String bookingId});

  /// Initiates an escrow payment for a confirmed booking.
  /// `POST /payments/initiate/{bookingId}`
  /// Returns the full payment response map (contains `paymentUrl`, `status`, etc.).
  Future<Map<String, dynamic>> initiateEscrowPayment({
    required String bookingId,
    required String currency,
  });

  /// Checks the current payment status for a booking.
  /// `GET /payments/booking/{bookingId}`
  Future<Map<String, dynamic>> getPaymentStatus({required String bookingId});

  /// Artisan marks a booking as complete with proof-of-work photos.
  /// `POST /bookings/{bookingId}/complete` (multipart/form-data)
  Future<void> markComplete({
    required String bookingId,
    required List<String> photoPaths,
    String? note,
  });

  /// Customer confirms the job is done and releases escrow funds.
  /// `PATCH /bookings/{bookingId}/status` — body: `{ "status": "RELEASED" }`
  Future<void> confirmCompletion({required String bookingId});

  /// Customer cancels a booking.
  /// `PATCH /bookings/{bookingId}/status` — body: `{ "status": "CANCELLED" }`
  Future<void> cancelBooking({required String bookingId, String? reason});

  /// Customer raises a dispute on a completed booking.
  /// `PATCH /bookings/{bookingId}/status` — body: `{ "status": "DISPUTED" }`
  Future<void> raiseDispute({required String bookingId, String? reason});

  /// Customer submits a star rating and optional comment for a completed booking.
  /// `POST /reviews` — body: `{ "bookingId", "rating", "comment" }`
  Future<void> submitReview({
    required String bookingId,
    required int rating,
    String? comment,
  });
}

class BookingRemoteDataSourceImpl implements BookingRemoteDataSource {
  const BookingRemoteDataSourceImpl(this._api);

  final ApiClient _api;

  @override
  Future<List<BookingModel>> getMyBookings() async {
    final response = await _api.get<dynamic>('${ApiConstants.bookings}/my');
    final data = response.data;
    List<dynamic> list;
    if (data is List) {
      list = data;
    } else if (data is Map) {
      list = (data['data'] ?? data['bookings'] ?? []) as List<dynamic>;
    } else {
      list = [];
    }
    return list
        .cast<Map<String, dynamic>>()
        .map(BookingModel.fromJson)
        .toList();
  }

  @override
  Future<List<BookingModel>> getArtisanBookings() async {
    final response = await _api.get<dynamic>(
      '${ApiConstants.bookings}/artisan',
    );
    final data = response.data;
    List<dynamic> list;
    if (data is List) {
      list = data;
    } else if (data is Map) {
      list = (data['data'] ?? data['bookings'] ?? []) as List<dynamic>;
    } else {
      list = [];
    }
    return list
        .cast<Map<String, dynamic>>()
        .map(BookingModel.fromJson)
        .toList();
  }

  @override
  Future<void> createBooking({
    required String artisanProfileId,
    required String categoryId,
    required String serviceDescription,
    required String scheduledDate,
    required String timeSlot,
    required String address,
    String? notes,
    List<String> imagePaths = const [],
  }) async {
    final fields = <String, dynamic>{
      'artisanProfileId': artisanProfileId,
      'categoryId': categoryId,
      'serviceDescription': serviceDescription,
      'scheduledDate': scheduledDate,
      'timeSlot': timeSlot,
      'address': address,
      if (notes != null && notes.isNotEmpty) 'notes': notes,
    };

    if (imagePaths.isEmpty) {
      await _api.post<dynamic>(ApiConstants.bookings, data: fields);
      return;
    }

    final files = await Future.wait(
      imagePaths.map((p) => MultipartFile.fromFile(p)),
    );
    final formData = FormData.fromMap({
      ...fields,
      'images': files,
    });
    await _api.post<dynamic>(ApiConstants.bookings, data: formData);
  }

  @override
  Future<void> sendQuote({
    required String bookingId,
    required num amount,
  }) async {
    await _api.patch<dynamic>(
      '${ApiConstants.bookings}/$bookingId/quote',
      data: {'quotedAmount': amount},
    );
  }

  @override
  Future<void> acceptQuote({required String bookingId}) async {
    await _api.patch<dynamic>(
      '${ApiConstants.bookings}/$bookingId/accept-quote',
    );
  }

  @override
  Future<void> declineOrder({required String bookingId}) async {
    await _api.patch<dynamic>(
      '${ApiConstants.bookings}/$bookingId/status',
      data: {'status': 'DECLINED'},
    );
  }

  @override
  Future<void> startJob({required String bookingId}) async {
    await _api.patch<dynamic>(
      '${ApiConstants.bookings}/$bookingId/status',
      data: {'status': 'IN_PROGRESS'},
    );
  }

  @override
  Future<Map<String, dynamic>> initiateEscrowPayment({
    required String bookingId,
    required String currency,
  }) async {
    final response = await _api.post<dynamic>(
      '${ApiConstants.payments}/initiate/$bookingId',
      data: {
        'currency': currency,
        'gateway': 'FLUTTERWAVE',
        'callbackUrl': 'fixconnect://payment/callback',
      },
    );
    final data = response.data;
    if (data is Map<String, dynamic>) return data;
    return <String, dynamic>{};
  }

  @override
  Future<Map<String, dynamic>> getPaymentStatus({
    required String bookingId,
  }) async {
    final response = await _api.get<dynamic>(
      '${ApiConstants.payments}/booking/$bookingId',
    );
    final data = response.data;
    if (data is Map<String, dynamic>) return data;
    return <String, dynamic>{};
  }

  @override
  Future<void> markComplete({
    required String bookingId,
    required List<String> photoPaths,
    String? note,
  }) async {
    final files = await Future.wait(
      photoPaths.map((p) => MultipartFile.fromFile(p)),
    );
    final formData = FormData.fromMap({
      if (files.isNotEmpty) 'images': files,
      if (note != null && note.trim().isNotEmpty) 'note': note.trim(),
    });
    await _api.post<dynamic>(
      '${ApiConstants.bookings}/$bookingId/complete',
      data: formData,
    );
  }

  @override
  Future<void> confirmCompletion({required String bookingId}) async {
    await _api.patch<dynamic>(
      '${ApiConstants.bookings}/$bookingId/status',
      data: {'status': 'COMPLETED'},
    );
  }

  @override
  Future<void> cancelBooking({
    required String bookingId,
    String? reason,
  }) async {
    await _api.patch<dynamic>(
      '${ApiConstants.bookings}/$bookingId/status',
      data: {
        'status': 'CANCELLED',
        if (reason != null && reason.trim().isNotEmpty) 'reason': reason.trim(),
      },
    );
  }

  @override
  Future<void> raiseDispute({required String bookingId, String? reason}) async {
    await _api.patch<dynamic>(
      '${ApiConstants.bookings}/$bookingId/status',
      data: {
        'status': 'DISPUTED',
        if (reason != null && reason.trim().isNotEmpty) 'reason': reason.trim(),
      },
    );
  }

  @override
  Future<void> submitReview({
    required String bookingId,
    required int rating,
    String? comment,
  }) async {
    await _api.post<dynamic>(
      ApiConstants.reviews,
      data: {
        'bookingId': bookingId,
        'rating': rating,
        if (comment != null && comment.trim().isNotEmpty)
          'comment': comment.trim(),
      },
    );
  }
}
