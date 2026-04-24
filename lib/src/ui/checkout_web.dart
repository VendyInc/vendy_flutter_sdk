// ignore: avoid_web_libraries_in_flutter
import 'dart:html' as html;
import 'dart:convert';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../types.dart';

const _checkoutOrigin = 'https://checkout.myvendy.com';

Widget buildCheckoutWidget({
  required String url,
  required void Function(VendyPaymentData) onSuccess,
  required void Function() onCancel,
  required void Function(VendyError) onError,
  required void Function() onLoad,
  required void Function() onDismiss,
}) =>
    _CheckoutWeb(
      url: url,
      onSuccess: onSuccess,
      onCancel: onCancel,
      onError: onError,
      onLoad: onLoad,
      onDismiss: onDismiss,
    );

class _CheckoutWeb extends StatefulWidget {
  const _CheckoutWeb({
    required this.url,
    required this.onSuccess,
    required this.onCancel,
    required this.onError,
    required this.onLoad,
    required this.onDismiss,
  });

  final String url;
  final void Function(VendyPaymentData) onSuccess;
  final void Function() onCancel;
  final void Function(VendyError) onError;
  final void Function() onLoad;
  final void Function() onDismiss;

  @override
  State<_CheckoutWeb> createState() => _CheckoutWebState();
}

class _CheckoutWebState extends State<_CheckoutWeb> {
  html.DivElement? _backdrop;
  StreamSubscription<html.MessageEvent>? _msgSub;

  @override
  void initState() {
    super.initState();
    _mount();
  }

  void _mount() {
    final backdrop = html.DivElement()
      ..setAttribute('data-vendy-backdrop', '')
      ..style.cssText =
          'position:fixed;top:0;left:0;width:100%;height:100%;'
          'background:rgba(0,0,0,0.6);z-index:2147483647;'
          'display:flex;align-items:center;justify-content:center;';

    final iframe = html.IFrameElement()
      ..setAttribute('data-vendy-iframe', '')
      ..setAttribute(
          'sandbox',
          'allow-scripts allow-forms allow-same-origin '
          'allow-popups allow-popups-to-escape-sandbox')
      ..src = widget.url
      ..style.cssText =
          'width:100%;height:100%;border:none;'
          'max-width:480px;max-height:700px;border-radius:8px;background:#fff;';
    iframe.onLoad.listen((_) => widget.onLoad());

    final closeBtn = html.ButtonElement()
      ..text = '×'
      ..style.cssText =
          'position:absolute;top:16px;right:16px;background:transparent;'
          'border:none;color:#fff;font-size:28px;cursor:pointer;line-height:1;z-index:1;';
    closeBtn.onClick.listen((_) {
      final dismiss = widget.onDismiss; // snapshot before unmount
      final cancel = widget.onCancel;   // snapshot before unmount
      _unmount();
      dismiss();
      cancel();
    });

    backdrop
      ..append(iframe)
      ..append(closeBtn);
    html.document.body!.append(backdrop);
    _backdrop = backdrop;

    _msgSub = html.window.onMessage.listen(_handleMessage);
  }

  void _handleMessage(html.MessageEvent event) {
    if (event.origin != _checkoutOrigin) return;
    final raw = event.data;
    if (raw == null) return;

    Map<String, dynamic> msg;
    try {
      msg = jsonDecode(jsonEncode(raw)) as Map<String, dynamic>;
    } catch (_) {
      return;
    }

    final msgType = checkoutMessageTypeFromString(
        (msg['type'] as String?) ?? (msg['action'] as String?) ?? '');
    if (msgType == null) return;

    switch (msgType) {
      case CheckoutMessageType.close:
        final data = msg['data'];
        if (data is Map<String, dynamic>) {
          final txn = VendyPaymentData.fromJson(data);
          final cb = widget.onSuccess; // snapshot before dismiss
          widget.onDismiss();
          cb(txn);
        } else {
          final cb = widget.onCancel;
          widget.onDismiss();
          cb();
        }
        break;
      case CheckoutMessageType.openInNewTab:
        if(msg["url"]) {
          final uri = Uri.parse(msg["url"] as String);
          canLaunchUrl(uri).then((value) {
            if(value) launchUrl(uri, mode: LaunchMode.platformDefault);
          });
        }
        break;
      case CheckoutMessageType.success:
        final data = msg['data'];
        final successCb = widget.onSuccess; // snapshot before dismiss
        final errorCb = widget.onError;     // snapshot before dismiss
        _unmount();
        widget.onDismiss();
        if (data is Map<String, dynamic>) {
          successCb(VendyPaymentData.fromJson(data));
        } else {
          errorCb(const VendyError(message: 'Success without transaction data'));
        }
      case CheckoutMessageType.cancel:
        final cb = widget.onCancel;
        _unmount();
        widget.onDismiss();
        cb();
      case CheckoutMessageType.error:
        final err = msg['error'];
        final vendyErr = err is Map<String, dynamic>
            ? VendyError(
                message: err['message']?.toString() ?? 'Checkout error',
                code: err['code'],
                raw: err,
              )
            : const VendyError(message: 'Unknown checkout error');
        final cb = widget.onError;
        _unmount();
        widget.onDismiss();
        cb(vendyErr);
    }
  }

  void _unmount() {
    _msgSub?.cancel();
    _msgSub = null;
    _backdrop?.remove();
    _backdrop = null;
  }

  @override
  void dispose() {
    _unmount();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
