import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'api.dart';
import 'types.dart';
import 'ui/checkout_widget.dart';
import 'ui/modal_route.dart';
import 'ui/page_route.dart';

VendyError _toVendyError(Object err) {
  if (err is VendyError) return err;
  return VendyError(message: err.toString(), raw: err);
}

class VendyPopup {
  VendyPopup({
    this.presentationMode = PresentationMode.modal,
    this.slideDirection = SlideDirection.up,
    this.theme = VendyTheme.system,
    VendyApiClient? apiClient,
  }) : _api = apiClient ?? VendyApiClient();

  final PresentationMode presentationMode;
  final SlideDirection slideDirection;
  final VendyTheme theme;
  final VendyApiClient _api;

  bool _pending = false;
  VoidCallback? _dismissCallback;

  bool get isOpen => _dismissCallback != null;

  Future<void> newTransaction(
      BuildContext context, NewTransactionOptions options) async {
    if (_pending || isOpen) return;
    _pending = true;
    try {
      final response = await _api.createPaymentUrl(options);
      if (!context.mounted) return;
      _openCheckout(
        context,
        url: _applyTheme(response.data.paymentLink),
        onSuccess: options.onSuccess ?? (_) {},
        onCancel: options.onCancel ?? () {},
        onError: options.onError ?? (_) {},
        onLoad: options.onLoad ?? () {},
      );
    } catch (err) {
      options.onError?.call(_toVendyError(err));
    } finally {
      _pending = false;
    }
  }

  void resumeTransaction(
    BuildContext context,
    String paymentLinkOrRef,
    ResumeTransactionOptions options,
  ) {
    if (_pending || isOpen) return;
    final String url;
    if (paymentLinkOrRef.contains('://')) {
      final parsed = Uri.tryParse(paymentLinkOrRef);
      if (parsed == null || parsed.scheme != 'https') {
        options.onError
            ?.call(VendyError(message: 'Invalid payment URL: $paymentLinkOrRef'));
        return;
      }
      url = paymentLinkOrRef;
    } else {
      url = 'https://checkout.myvendy.com/$paymentLinkOrRef';
    }

    _openCheckout(
      context,
      url: _applyTheme(url),
      onSuccess: options.onSuccess ?? (_) {},
      onCancel: options.onCancel ?? () {},
      onError: options.onError ?? (_) {},
      onLoad: options.onLoad ?? () {},
    );
  }

  /// Programmatically closes the checkout. Does NOT fire [onCancel].
  void cancelTransaction() {
    final dismiss = _dismissCallback;
    _dismissCallback = null;
    dismiss?.call();
  }

  String _applyTheme(String url) {
    final sep = url.contains('?') ? '&' : '?';
    return switch (theme) {
      VendyTheme.light => '$url${sep}theme=light',
      VendyTheme.dark => '$url${sep}theme=dark',
      VendyTheme.system => url,
    };
  }

  void _openCheckout(
    BuildContext context, {
    required String url,
    required void Function(VendyPaymentData) onSuccess,
    required void Function() onCancel,
    required void Function(VendyError) onError,
    required void Function() onLoad,
  }) {
    if (isOpen) return;

    // Called by the checkout widget when it finishes (any outcome).
    // Triggers the platform dismiss (pop navigator / remove OverlayEntry)
    // and clears _dismissCallback so cancelTransaction() becomes a no-op.
    void onDismiss() {
      final dismiss = _dismissCallback;
      _dismissCallback = null;
      dismiss?.call();
    }

    final checkoutWidget = buildCheckoutWidget(
      url: url,
      onSuccess: onSuccess,
      onCancel: onCancel,
      onError: onError,
      onLoad: onLoad,
      onDismiss: onDismiss,
    );

    if (kIsWeb) {
      // Web: OverlayEntry is a zero-size lifecycle anchor; actual UI is in DOM.
      late OverlayEntry entry;
      entry = OverlayEntry(builder: (_) => checkoutWidget);
      _dismissCallback = () {
        _dismissCallback = null;
        entry.remove();
      };
      Overlay.of(context).insert(entry);
    } else if (presentationMode == PresentationMode.modal) {
      _dismissCallback = () {
        _dismissCallback = null;
        Navigator.of(context).maybePop();
      };
      showVendyModal(context, checkoutWidget)
          .then((_) => _dismissCallback = null);
    } else {
      _dismissCallback = () {
        _dismissCallback = null;
        Navigator.of(context).maybePop();
      };
      Navigator.of(context)
          .push(VendyFullscreenRoute(
              child: checkoutWidget, direction: slideDirection))
          .then((_) => _dismissCallback = null);
    }
  }

  void dispose() => _api.close();
}
