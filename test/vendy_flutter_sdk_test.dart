import 'package:flutter_test/flutter_test.dart';

import 'package:vendy/vendy.dart';

void main() {
  test('barrel export is importable', () {
    // Smoke test: verifies the barrel export compiles and key types are
    // accessible.
    final options = NewTransactionOptions(
      key: 'test_key',
      amount: 100,
      msisdn: '08000000000',
      currency: 'NGN',
      product: VendyProduct.retail,
    );
    expect(options.amount, 100);
    expect(options.product, VendyProduct.retail);
  });
}
