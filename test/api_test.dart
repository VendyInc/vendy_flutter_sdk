import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:mocktail/mocktail.dart';
import 'package:vendy/src/api.dart';
import 'package:vendy/src/types.dart';

class MockHttpClient extends Mock implements http.Client {}

void main() {
  late MockHttpClient mockClient;
  late VendyApiClient api;

  setUpAll(() => registerFallbackValue(Uri()));

  setUp(() {
    mockClient = MockHttpClient();
    api = VendyApiClient(client: mockClient);
  });

  final opts = NewTransactionOptions(
    key: 'Bearer test',
    amount: 1000,
    msisdn: '2348000000000',
    currency: 'NGN',
    product: VendyProduct.transactions,
  );

  final successBody = jsonEncode({
    'status': true, 'code': 200, 'msg': 'ok',
    'data': {
      'id': 1, 'businessId': 2, 'msisdn': '2348000000000',
      'requestamount': 1000, 'amount': 1000, 'method': 'card',
      'currency': 'NGN', 'refid': 'pyr_abc', 'businessName': 'Acme',
      'payment_link': 'https://checkout.myvendy.com/pyr_abc',
    },
  });

  test('returns VendyApiResponse on 200', () async {
    when(() => mockClient.post(any(),
            headers: any(named: 'headers'), body: any(named: 'body')))
        .thenAnswer((_) async => http.Response(successBody, 200));
    final result = await api.createPaymentUrl(opts);
    expect(result.data.refId, 'pyr_abc');
  });

  test('sends Authorization header', () async {
    when(() => mockClient.post(any(),
            headers: any(named: 'headers'), body: any(named: 'body')))
        .thenAnswer((_) async => http.Response(successBody, 200));
    await api.createPaymentUrl(opts);
    final captured = verify(() => mockClient.post(any(),
            headers: captureAny(named: 'headers'), body: any(named: 'body')))
        .captured;
    expect((captured.first as Map<String, String>)['Authorization'],
        'Bearer test');
  });

  test('maps chargeCustomer to charge_customer in body', () async {
    when(() => mockClient.post(any(),
            headers: any(named: 'headers'), body: any(named: 'body')))
        .thenAnswer((_) async => http.Response(successBody, 200));
    await api.createPaymentUrl(NewTransactionOptions(
      key: 'Bearer test', amount: 100, msisdn: '234',
      currency: 'NGN', product: VendyProduct.transactions,
      chargeCustomer: true,
    ));
    final captured = verify(() => mockClient.post(any(),
            headers: any(named: 'headers'),
            body: captureAny(named: 'body')))
        .captured;
    final body =
        jsonDecode(captured.first as String) as Map<String, dynamic>;
    expect(body['charge_customer'], true);
  });

  test('throws VendyError on non-2xx', () async {
    when(() => mockClient.post(any(),
            headers: any(named: 'headers'), body: any(named: 'body')))
        .thenAnswer((_) async => http.Response(
            jsonEncode({'msg': 'Unauthorized', 'code': 401}), 401));
    expect(() => api.createPaymentUrl(opts), throwsA(isA<VendyError>()));
  });

  test('throws VendyError on network exception', () async {
    when(() => mockClient.post(any(),
            headers: any(named: 'headers'), body: any(named: 'body')))
        .thenThrow(Exception('No internet'));
    expect(() => api.createPaymentUrl(opts), throwsA(isA<VendyError>()));
  });
}
