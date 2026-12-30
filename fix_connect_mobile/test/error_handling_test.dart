import 'package:dio/dio.dart';
import 'package:fix_connect_mobile/core/errors/error_message.dart';
import 'package:fix_connect_mobile/core/errors/exceptions.dart';
import 'package:fix_connect_mobile/core/errors/failures.dart';
import 'package:fix_connect_mobile/core/utils/screen_util.dart';
import 'package:fix_connect_mobile/core/widgets/inline_error_banner.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ErrorMessage extraction', () {
    test('extracts NestJS single message string cleanly', () {
      expect(
        ErrorMessage.extractFromResponseData({
          'statusCode': 400,
          'message': 'Could not verify bank account with Paystack',
          'error': 'Bad Request',
        }),
        'Could not verify bank account with Paystack',
      );
    });

    test('extracts NestJS validation message array joined by newline', () {
      expect(
        ErrorMessage.extractFromResponseData({
          'statusCode': 400,
          'message': [
            'accountNumber must be 10 digits',
            'bankName should not be empty',
          ],
        }),
        'accountNumber must be 10 digits\nbankName should not be empty',
      );
    });

    test('extracts message from JSON-encoded string response', () {
      expect(
        ErrorMessage.extractFromResponseData(
          '{"message":"Account name does not match KYC profile"}',
        ),
        'Account name does not match KYC profile',
      );
    });

    test('extracts nested data.message when top-level message is absent', () {
      expect(
        ErrorMessage.extractFromResponseData({
          'data': {'message': 'Bank code not supported'},
        }),
        'Bank code not supported',
      );
    });

    test('ignores raw HTML error pages', () {
      expect(
        ErrorMessage.extractFromResponseData(
          '<!DOCTYPE html><html><body>502 Bad Gateway</body></html>',
        ),
        isNull,
      );
    });

    test('strips ServerException and Exception prefixes cleanly', () {
      const serverErr = ServerException(
        message: 'Payout account rejected by bank',
        statusCode: 422,
      );
      expect(ErrorMessage.from(serverErr), 'Payout account rejected by bank');

      const failure = ServerFailure('Insufficient wallet balance');
      expect(ErrorMessage.from(failure), 'Insufficient wallet balance');

      final dioErr = DioException(
        requestOptions: RequestOptions(path: '/artisans/payout-account'),
        response: Response(
          requestOptions: RequestOptions(path: '/artisans/payout-account'),
          statusCode: 400,
          data: {'message': 'Invalid NUBAN account number'},
        ),
        type: DioExceptionType.badResponse,
      );
      expect(ErrorMessage.from(dioErr), 'Invalid NUBAN account number');
    });
  });

  group('InlineErrorBanner widget', () {
    testWidgets('displays backend error message and supports Retry & Dismiss', (
      tester,
    ) async {
      var retried = false;
      var dismissed = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) {
              ScreenUtil.init(context);
              return Scaffold(
                body: InlineErrorBanner(
                  message: 'Account number could not be resolved',
                  onRetry: () => retried = true,
                  onDismiss: () => dismissed = true,
                ),
              );
            },
          ),
        ),
      );

      expect(
        find.text('Account number could not be resolved'),
        findsOneWidget,
      );
      await tester.tap(find.text('Retry'));
      expect(retried, isTrue);

      await tester.tap(find.byIcon(Icons.close_rounded));
      expect(dismissed, isTrue);
    });
  });
}
