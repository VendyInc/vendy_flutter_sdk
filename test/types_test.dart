import 'package:flutter_test/flutter_test.dart';
import 'package:vendy/src/types.dart';

void main() {
  group('VendyTransactionData.fromJson', () {
    final json = {
      'id': 1, 'businessId': 2, 'msisdn': '2348000000000',
      'requestamount': 1000, 'amount': 1000, 'method': 'card',
      'currency': 'NGN', 'refid': 'pyr_abc', 'businessName': 'Acme',
      'payment_link': 'https://checkout.myvendy.com/pyr_abc',
    };

    test('parses all required fields', () {
      final txn = VendyTransactionData.fromJson(json);
      expect(txn.refId, 'pyr_abc');
      expect(txn.paymentLink, 'https://checkout.myvendy.com/pyr_abc');
      expect(txn.amount, 1000);
    });

    test('meta is null when absent', () {
      expect(VendyTransactionData.fromJson(json).meta, isNull);
    });
  });

  group('VendyMeta.toJson', () {
    test('empty when no fields set', () =>
        expect(const VendyMeta().toJson(), isEmpty));
    test('includes narration and extra fields', () {
      final m = VendyMeta(narration: 'test', extra: {'x': 1});
      expect(m.toJson(), {'narration': 'test', 'x': 1});
    });
  });

  group('checkoutMessageTypeFromString', () {
    test('maps vendy:success', () => expect(
        checkoutMessageTypeFromString('vendy:success'),
        CheckoutMessageType.success));
    test('maps vendy:cancel', () => expect(
        checkoutMessageTypeFromString('vendy:cancel'),
        CheckoutMessageType.cancel));
    test('maps vendy:error', () => expect(
        checkoutMessageTypeFromString('vendy:error'),
        CheckoutMessageType.error));
    test('returns null for unknown', () =>
        expect(checkoutMessageTypeFromString('vendy:foo'), isNull));
  });
}
