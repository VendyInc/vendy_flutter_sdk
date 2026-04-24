import 'dart:convert';
import 'package:http/http.dart' as http;
import 'types.dart';

const _apiUrl = 'https://api.myvendy.com/public/transactions/payment-url';
const _testApiUrl = 'https://api.staging.myvendy.com/public/transactions/payment-url';

class VendyApiClient {
  VendyApiClient({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  Future<VendyApiResponse> createPaymentUrl(NewTransactionOptions opts) async {
    final body = <String, dynamic>{
      'amount': opts.amount,
      'msisdn': opts.msisdn,
      'currency': opts.currency,
      'product': opts.product.name,
    };
    if (opts.channel != null) body['channel'] = opts.channel!.name;
    if (opts.device != null) body['device'] = opts.device!.name;
    if (opts.meta != null) body['meta'] = opts.meta!.toJson();
    if (opts.chargeCustomer != null) {
      body['charge_customer'] = opts.chargeCustomer;
    }

    final http.Response response;
    try {
      response = await _client.post(
        Uri.parse(opts.test ? _testApiUrl : _apiUrl),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': opts.key,
        },
        body: jsonEncode(body),
      );
    } catch (err) {
      throw VendyError(
        message: 'Network request failed: ${err.toString()}',
        code: 0,
        raw: err,
      );
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      Map<String, dynamic>? errJson;
      try {
        final decoded = jsonDecode(response.body);
        if (decoded is Map<String, dynamic>) errJson = decoded;
      } catch (_) {}
      throw VendyError(
        message: errJson?['msg']?.toString() ?? 'Unknown API error',
        code: errJson?['code'] ?? response.statusCode,
        raw: errJson,
      );
    }

    try {
      final json = jsonDecode(response.body) as Map<String, dynamic>;
      return VendyApiResponse.fromJson(json);
    } catch (err) {
      throw VendyError(
        message: 'Failed to parse API response',
        code: response.statusCode,
        raw: err,
      );
    }
  }

  void close() => _client.close();
}
