import 'dart:ui' as ui;

import 'package:fix_connect_mobile/core/errors/exceptions.dart';
import 'package:fix_connect_mobile/features/bookings/data/datasources/booking_remote_datasource.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

// ── States ────────────────────────────────────────────────────────────────────

sealed class EscrowPaymentState {
  const EscrowPaymentState();
}

class EscrowPaymentIdle extends EscrowPaymentState {
  const EscrowPaymentIdle();
}

class EscrowPaymentCharging extends EscrowPaymentState {
  const EscrowPaymentCharging();
}

/// Backend created a payment record — SDK can now charge with this tx_ref.
class EscrowPaymentInitiated extends EscrowPaymentState {
  const EscrowPaymentInitiated(this.txRef);
  final String txRef;
}

class EscrowPaymentVerifying extends EscrowPaymentState {
  const EscrowPaymentVerifying();
}

class EscrowPaymentSuccess extends EscrowPaymentState {
  const EscrowPaymentSuccess();
}

class EscrowPaymentError extends EscrowPaymentState {
  const EscrowPaymentError(this.message);
  final String message;
}

// ── Cubit ─────────────────────────────────────────────────────────────────────

class EscrowPaymentCubit extends Cubit<EscrowPaymentState> {
  EscrowPaymentCubit(this._dataSource) : super(const EscrowPaymentIdle());

  final BookingRemoteDataSource _dataSource;

  /// Detects the default currency from the device's region setting.
  /// Nigeria → NGN, everything else → USD.
  static String get defaultCurrency {
    final countryCode = ui.PlatformDispatcher.instance.locale.countryCode ?? '';
    return countryCode.toUpperCase() == 'NG' ? 'NGN' : 'USD';
  }

  /// Mark that the SDK charge flow has started (UI indicator).
  void markCharging() => emit(const EscrowPaymentCharging());

  /// After the Flutterwave SDK returns a successful charge, verify with backend.
  /// Polls up to [maxAttempts] times with a delay, giving the webhook time to
  /// update the payment status on the backend.
  Future<void> verifyAfterCharge({
    required String bookingId,
    required String txRef,
    int maxAttempts = 4,
  }) async {
    emit(const EscrowPaymentVerifying());
    debugPrint(
      '[EscrowPaymentCubit] Verifying txRef=$txRef for booking=$bookingId',
    );

    const delays = [
      Duration(seconds: 2),
      Duration(seconds: 3),
      Duration(seconds: 5),
      Duration(seconds: 5),
    ];

    try {
      for (var attempt = 0; attempt < maxAttempts; attempt++) {
        // Wait before checking (gives webhook time to arrive)
        await Future<void>.delayed(
          attempt < delays.length ? delays[attempt] : delays.last,
        );

        final response = await _dataSource.getPaymentStatus(
          bookingId: bookingId,
        );
        final status = (response['status'] as String? ?? '').toUpperCase();
        debugPrint(
          '[EscrowPaymentCubit] Attempt ${attempt + 1}/$maxAttempts — status: $status',
        );

        if (status == 'SUCCESSFUL' ||
            status == 'PAID' ||
            status == 'ESCROWED' ||
            status == 'ESCROW_FUNDED' ||
            status == 'HELD') {
          emit(const EscrowPaymentSuccess());
          return;
        }

        // If not the last attempt and still pending, keep polling
        if (status != 'PENDING' && status != 'PROCESSING') {
          // Unexpected status — stop early
          break;
        }
      }

      // All attempts exhausted — still pending
      emit(
        const EscrowPaymentError(
          'Payment is still processing. Please check back in a moment.',
        ),
      );
    } on UnauthorizedException {
      emit(const EscrowPaymentError('Session expired. Please log in again.'));
    } on ServerException catch (e) {
      emit(EscrowPaymentError(e.message));
    } on NetworkException catch (e) {
      emit(EscrowPaymentError(e.message));
    } catch (e) {
      emit(EscrowPaymentError(e.toString()));
    }
  }

  /// Step 1: Call backend to create payment record and get the tx_ref.
  /// This ensures the SDK and backend use the same transaction reference.
  Future<String?> initiate({
    required String bookingId,
    required String currency,
  }) async {
    emit(const EscrowPaymentCharging());
    try {
      final response = await _dataSource.initiateEscrowPayment(
        bookingId: bookingId,
        currency: currency,
      );
      debugPrint('[EscrowPaymentCubit] Initiate response: $response');

      // Extract tx_ref from the backend response
      final payload = response['data'] is Map<String, dynamic>
          ? response['data'] as Map<String, dynamic>
          : response;
      final txRef =
          (payload['paystackReference'] ??
                  payload['txRef'] ??
                  payload['tx_ref'] ??
                  '')
              as String;

      if (txRef.isEmpty) {
        emit(const EscrowPaymentError('Could not create payment session.'));
        return null;
      }

      debugPrint('[EscrowPaymentCubit] Got tx_ref from backend: $txRef');
      emit(EscrowPaymentInitiated(txRef));
      return txRef;
    } on UnauthorizedException {
      emit(const EscrowPaymentError('Session expired. Please log in again.'));
      return null;
    } on ServerException catch (e) {
      emit(EscrowPaymentError(e.message));
      return null;
    } on NetworkException catch (e) {
      emit(EscrowPaymentError(e.message));
      return null;
    } catch (e) {
      emit(EscrowPaymentError(e.toString()));
      return null;
    }
  }

  void reset() => emit(const EscrowPaymentIdle());
}
