import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../types.dart';
import 'error_view.dart';

const _bridgeScript = r"""
(function() {
  if (window.__vendyBridgeAttached) return;
  window.__vendyBridgeAttached = true;
  window.addEventListener('message', function(event) {
    if (event.origin !== 'https://checkout.myvendy.com') return;
    var msg = event.data;
    if (typeof msg !== 'object' || msg === null) return;
    if (typeof msg.type !== 'string') return;
    VendyChannel.postMessage(JSON.stringify(msg));
  });
})();
""";

Widget buildCheckoutWidget({
  required String url,
  required void Function(VendyPaymentData) onSuccess,
  required void Function() onCancel,
  required void Function(VendyError) onError,
  required void Function() onLoad,
  required void Function() onDismiss,
}) => _CheckoutNative(
  url: url,
  onSuccess: onSuccess,
  onCancel: onCancel,
  onError: onError,
  onLoad: onLoad,
  onDismiss: onDismiss,
);

class _CheckoutNative extends StatefulWidget {
  const _CheckoutNative({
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
  State<_CheckoutNative> createState() => _CheckoutNativeState();
}

class _CheckoutNativeState extends State<_CheckoutNative> {
  late final WebViewController _controller;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..addJavaScriptChannel('jsChannelInterface', onMessageReceived: _handleMessage)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageFinished: (url) {
            if (!mounted) return;
            widget.onLoad();
            _controller.runJavaScript(_bridgeScript);
          },
          onWebResourceError: (error) {
            debugPrint(error.description);
            debugPrint(error.errorCode.toString());
            debugPrint(error.errorType.toString());
            debugPrint(error.url.toString());
            // Only surface errors for the main frame — sub-resource failures
            // (images, analytics, etc.) should not block the whole page.
            if (!(error.isForMainFrame ?? false) || !mounted) return;
            setState(() => _errorMessage = error.description);
            widget.onError(
              VendyError(message: error.description, code: error.errorCode),
            );
          },
        ),
      )
      ..loadRequest(Uri.parse(widget.url));
  }

  void _handleMessage(JavaScriptMessage message) {
    if (!mounted) return;
    final Map<String, dynamic> decoded;
    try {
      decoded = jsonDecode(message.message) as Map<String, dynamic>;
    } catch (_) {
      return;
    }
    final msgType = checkoutMessageTypeFromString(
      (decoded['type'] as String?) ?? (decoded['action'] as String?) ?? '',
    );
    if (msgType == null) return;

    if(decoded.containsKey('data') && decoded['data'].runtimeType.toString() == 'String') {
      try {
        decoded['data'] = jsonDecode(decoded['data']);
      } catch (_) {}
    }

    switch (msgType) {
      case CheckoutMessageType.close:
        final data = decoded['data'];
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
        if(decoded["url"]) {
          final uri = Uri.parse(decoded["url"] as String);
          canLaunchUrl(uri).then((value) {
            if(value) launchUrl(uri, mode: LaunchMode.platformDefault);
          });
        }
        break;
      case CheckoutMessageType.success:
        final data = decoded['data'];
        if (data is Map<String, dynamic>) {
          final txn = VendyPaymentData.fromJson(data);
          final cb = widget.onSuccess; // snapshot before dismiss
          widget.onDismiss();
          cb(txn);
        } else {
          widget.onError(
            const VendyError(message: 'Success without transaction data'),
          );
        }
      case CheckoutMessageType.cancel:
        final cb = widget.onCancel;
        widget.onDismiss();
        cb();
      case CheckoutMessageType.error:
        final err = decoded['error'];
        final vendyErr = err is Map<String, dynamic>
            ? VendyError(
                message: err['message']?.toString() ?? 'Checkout error',
                code: err['code'],
                raw: err,
              )
            : const VendyError(message: 'Unknown checkout error');
        final cb = widget.onError;
        widget.onDismiss();
        cb(vendyErr);
    }
  }

  void _retry() {
    setState(() => _errorMessage = null);
    _controller.reload();
  }

  @override
  Widget build(BuildContext context) {
    if (_errorMessage != null) {
      debugPrint(_errorMessage);
      return CheckoutErrorView(
        message: _errorMessage!,
        onRetry: _retry,
        onClose: widget.onDismiss,
      );
    }
    return WebViewWidget(controller: _controller);
  }
}
