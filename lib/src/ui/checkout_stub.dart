// Analyzer stub only — never compiled into a real app.
import 'package:flutter/material.dart';
import '../types.dart';

Widget buildCheckoutWidget({
  required String url,
  required void Function(VendyPaymentData) onSuccess,
  required void Function() onCancel,
  required void Function(VendyError) onError,
  required void Function() onLoad,
  required void Function() onDismiss,
}) =>
    throw UnsupportedError('Unsupported platform');
