enum VendyProduct { transactions, events, foods, retail, services, vending, reservations }
enum VendyChannel { whatsapp, web }
enum VendyDevice { ios, android, web }

/// Controls checkout page theme. [system] lets the checkout page auto-detect via media query.
enum VendyTheme { light, dark, system }

/// How the checkout is presented on native platforms.
enum PresentationMode { modal, fullscreen }

/// Slide-in direction for [PresentationMode.fullscreen].
enum SlideDirection { up, down, left, right }

class VendyMeta {
  const VendyMeta({this.narration, this.transactionId, this.extra = const {}});
  final String? narration;
  final String? transactionId;
  final Map<String, dynamic> extra;

  Map<String, dynamic> toJson() => {
        if (narration != null) 'narration': narration,
        if (transactionId != null) 'transactionId': transactionId,
        ...extra,
      };
}

class VendyTransactionData {
  const VendyTransactionData({
    required this.id,
    required this.businessId,
    required this.msisdn,
    required this.requestAmount,
    required this.amount,
    required this.method,
    required this.currency,
    required this.refId,
    required this.businessName,
    required this.paymentLink,
    this.meta,
  });

  final int id;
  final int businessId;
  final String msisdn;
  final num requestAmount;
  final num amount;
  final String method;
  final String currency;
  final String refId;
  final VendyMeta? meta;
  final String businessName;
  final String paymentLink;

  factory VendyTransactionData.fromJson(Map<String, dynamic> json) =>
      VendyTransactionData(
        id: (json['id'] as num).toInt(),
        businessId: (json['businessId'] as num).toInt(),
        msisdn: json['msisdn'] as String,
        requestAmount: json['requestamount'] as num,
        amount: json['amount'] as num,
        method: json['method'] as String,
        currency: json['currency'] as String,
        refId: json['refid'] as String,
        businessName: json['businessName'] as String,
        paymentLink: json['payment_link'] as String,
        meta: json['meta'] == null
            ? null
            : VendyMeta(extra: Map<String, dynamic>.from(json['meta'] as Map)),
      );
}

class VendyPaymentData {
  const VendyPaymentData({
    required this.refId,
    required this.msisdn,
    required this.amount,
    required this.currency,
    required this.description,
    required this.requestAmount,
    required this.billRate,
    required this.billAmount,
    required this.billRequestAmount,
    required this.billCurrency,
    required this.prefixSymbol,
    required this.billPrefixSymbol,
    required this.suffixSymbol,
    required this.billSuffixSymbol,
    required this.fees,
    required this.method,
    required this.brand,
    required this.status,
    required this.reason,
    required this.rawReason,
    required this.createdAt,
    required this.updatedAt,
    this.metadata
  });

  final String refId;
  final String msisdn;
  final num amount;
  final String currency;
  final String description;
  final num requestAmount;
  final num billRate;
  final num billAmount;
  final num billRequestAmount;
  final String billCurrency;
  final String prefixSymbol;
  final String billPrefixSymbol;
  final String suffixSymbol;
  final String billSuffixSymbol;
  final num fees;
  final Map<String, dynamic> method;
  final Map<String, dynamic> brand;
  final String status;
  final String reason;
  final String rawReason;
  final String createdAt;
  final String updatedAt;
  final Map<String, dynamic>? metadata;

  factory VendyPaymentData.fromJson(Map<String, dynamic> json) =>
      VendyPaymentData(
        refId: json['refId'] as String,
        msisdn: json['msisdn'] as String,
        amount: json['amount'] as num,
        currency: json['currency'],
        description: json['description'],
        requestAmount: json['requestAmount'] as num,
        billRate: json['billRate'] as num,
        billAmount: json['billAmount'] as num,
        billRequestAmount: json['billRequestAmount'] as num,
        billCurrency: json['billCurrency'],
        prefixSymbol: json['prefixSymbol'],
        billPrefixSymbol: json['billPrefixSymbol'],
        suffixSymbol: json['suffixSymbol'],
        billSuffixSymbol: json['billSuffixSymbol'],
        fees: json['fees'] as num,
        method: json['method'],
        brand: json['brand'],
        status: json['status'],
        reason: json['reason'],
        rawReason: json['rawReason'],
        createdAt: json['createdAt'],
        updatedAt: json['updatedAt'],
        metadata: json['metadata']
      );
}

class VendyError {
  const VendyError({required this.message, this.code, this.raw});
  final String message;
  final Object? code;
  final Object? raw;

  @override
  String toString() => 'VendyError(code: $code, message: $message)';
}

class VendyApiResponse {
  const VendyApiResponse({
    required this.status,
    required this.code,
    required this.msg,
    required this.data,
  });

  final bool status;
  final int code;
  final String msg;
  final VendyTransactionData data;

  factory VendyApiResponse.fromJson(Map<String, dynamic> json) =>
      VendyApiResponse(
        status: json['status'] as bool,
        code: (json['code'] as num).toInt(),
        msg: json['msg'] as String,
        data: VendyTransactionData.fromJson(
            Map<String, dynamic>.from((json['data'] as Map?) ?? {})),
      );
}

enum CheckoutMessageType { close, openInNewTab, success, cancel, error }

CheckoutMessageType? checkoutMessageTypeFromString(String type) =>
    switch (type) {
      'close' => CheckoutMessageType.close,
      'closeApp' => CheckoutMessageType.close,
      'openInNewTab' => CheckoutMessageType.openInNewTab,
      'vendy:success' => CheckoutMessageType.success,
      'vendy:cancel' => CheckoutMessageType.cancel,
      'vendy:error' => CheckoutMessageType.error,
      _ => null,
    };

class NewTransactionOptions {
  NewTransactionOptions({
    required this.key,
    required this.amount,
    required this.msisdn,
    required this.currency,
    required this.product,
    this.test = false,
    this.channel,
    this.device,
    this.meta,
    this.chargeCustomer,
    this.onSuccess,
    this.onLoad,
    this.onCancel,
    this.onError,
  });

  final String key;
  final num amount;
  final String msisdn;
  final String currency;
  final VendyProduct product;
  final VendyChannel? channel;
  final VendyDevice? device;
  final VendyMeta? meta;
  final bool? chargeCustomer;
  final bool test;
  final void Function(VendyPaymentData)? onSuccess;
  final void Function()? onLoad;
  final void Function()? onCancel;
  final void Function(VendyError)? onError;
}

class ResumeTransactionOptions {
  ResumeTransactionOptions({
    this.onSuccess,
    this.onLoad,
    this.onCancel,
    this.onError,
  });

  final void Function(VendyPaymentData)? onSuccess;
  final void Function()? onLoad;
  final void Function()? onCancel;
  final void Function(VendyError)? onError;
}
