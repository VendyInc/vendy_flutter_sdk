import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vendy/src/api.dart';
import 'package:vendy/src/types.dart';
import 'package:vendy/src/vendy_popup.dart';
import 'package:flutter/material.dart';

class MockVendyApiClient extends Mock implements VendyApiClient {}

class _FakeNewTransactionOptions extends Fake implements NewTransactionOptions {}

void main() {
  setUpAll(() {
    registerFallbackValue(_FakeNewTransactionOptions());
  });

  group('resumeTransaction URL validation', () {
    test('rejects http:// URL — calls onError, does not navigate', () {
      final popup = VendyPopup();
      VendyError? captured;
      popup.resumeTransaction(
        _FakeContext(),
        'http://evil.com/pyr_x',
        ResumeTransactionOptions(onError: (e) => captured = e),
      );
      expect(captured, isNotNull);
      expect(captured!.message, contains('Invalid payment URL'));
    });

    test('accepts bare reference without calling onError', () {
      final popup = VendyPopup();
      VendyError? captured;
      try {
        popup.resumeTransaction(
          _FakeContext(),
          'pyr_abc123',
          ResumeTransactionOptions(onError: (e) => captured = e),
        );
      } catch (_) {
        // Navigator.of throws on fake context — expected; error was not the cause
      }
      expect(captured, isNull);
    });
  });

  group('cancelTransaction', () {
    test('does not throw when no checkout is open', () {
      expect(() => VendyPopup().cancelTransaction(), returnsNormally);
    });

    test('isOpen is false after cancelTransaction', () {
      final popup = VendyPopup();
      popup.cancelTransaction();
      expect(popup.isOpen, isFalse);
    });

    test('does not fire onCancel', () {
      // cancelTransaction() is a programmatic close — onCancel must NOT fire.
      // onCancel is reserved for user-initiated closes (e.g., tapping the × button).
      final popup = VendyPopup();
      var cancelFired = false;

      // Open a checkout so _dismissCallback is populated, then cancel.
      // Both calls may throw on the fake context (Navigator.of), but that is
      // expected — the only assertion is that onCancel was never invoked.
      try {
        popup.resumeTransaction(
          _FakeContext(),
          'https://checkout.myvendy.com/pyr_test',
          ResumeTransactionOptions(onCancel: () => cancelFired = true),
        );
      } catch (_) {
        // Navigator.of throws on fake context — expected
      }
      try {
        popup.cancelTransaction();
      } catch (_) {
        // _dismissCallback calls Navigator.maybePop which also throws — expected
      }
      expect(cancelFired, isFalse);
    });
  });

  group('newTransaction', () {
    test('calls onError when API throws VendyError', () async {
      final mockApi = MockVendyApiClient();
      when(() => mockApi.createPaymentUrl(any()))
          .thenThrow(const VendyError(message: 'Unauthorized', code: 401));

      final popup = VendyPopup(apiClient: mockApi);
      VendyError? captured;

      await popup.newTransaction(
        _FakeContext(),
        NewTransactionOptions(
          key: 'Bearer bad',
          amount: 100,
          msisdn: '234',
          currency: 'NGN',
          product: VendyProduct.transactions,
          onError: (e) => captured = e,
        ),
      );

      expect(captured?.message, 'Unauthorized');
    });

    test('ignores second call while first is pending', () async {
      final mockApi = MockVendyApiClient();
      when(() => mockApi.createPaymentUrl(any()))
          .thenAnswer((_) => Future.value(
                VendyApiResponse(
                  status: true, code: 200, msg: 'ok',
                  data: VendyTransactionData(
                    id: 1, businessId: 1, msisdn: '234',
                    requestAmount: 100, amount: 100, method: 'card',
                    currency: 'NGN', refId: 'pyr_abc',
                    businessName: 'Acme',
                    paymentLink: 'https://checkout.myvendy.com/pyr_abc',
                  ),
                ),
              ));

      final popup = VendyPopup(apiClient: mockApi);
      final ctx = _FakeContext();

      final opts = NewTransactionOptions(
        key: 'Bearer tok', amount: 100, msisdn: '234',
        currency: 'NGN', product: VendyProduct.transactions,
      );

      final f1 = popup.newTransaction(ctx, opts);
      final f2 = popup.newTransaction(ctx, opts);
      await Future.wait([f1, f2]);

      verify(() => mockApi.createPaymentUrl(any())).called(1);
    });
  });
}

class _FakeContext extends Fake implements BuildContext {
  @override
  bool get mounted => true;
}
