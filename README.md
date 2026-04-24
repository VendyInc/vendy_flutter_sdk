# vendy

Vendy payment checkout popup for Flutter — Android, iOS, macOS, and Web.

## Installation

Add to your `pubspec.yaml`:

```yaml
dependencies:
  vendy: ^1.x.x
```

Then run:

```bash
flutter pub get
```

### Platform setup

**Android** — set `minSdkVersion` to at least 19 in `android/app/build.gradle`:
```gradle
defaultConfig {
    minSdkVersion 19
}
```

**macOS** — add the network client entitlement to `macos/Runner/DebugProfile.entitlements` and `macos/Runner/Release.entitlements`:
```xml
<key>com.apple.security.network.client</key>
<true/>
```

## Quick Start

```dart
import 'package:vendy/vendy.dart';

final popup = VendyPopup();

await popup.newTransaction(
  context,
  NewTransactionOptions(
    key: 'Bearer YOUR_API_TOKEN',
    test: true,
    amount: 5000,
    msisdn: '2348012345678',
    currency: 'NGN',
    product: VendyProduct.transactions,
    onLoad:    () => debugPrint('Checkout loaded'),
    onSuccess: (tx) => debugPrint('Payment successful: ${tx.refId}'),
    onCancel:  () => debugPrint('User cancelled'),
    onError:   (err) => debugPrint('Error: ${err.message}'),
  ),
);
```

## API

### `VendyPopup({...})`

```dart
final popup = VendyPopup(
  presentationMode: PresentationMode.modal,      // or .fullscreen
  slideDirection:   SlideDirection.up,            // used with .fullscreen
  theme:            VendyTheme.system,            // .light | .dark | .system
);
```

| Parameter | Type | Default | Description |
|---|---|---|---|
| `presentationMode` | `PresentationMode` | `.modal` | How the checkout is presented on native platforms |
| `slideDirection` | `SlideDirection` | `.up` | Slide-in direction for fullscreen mode |
| `theme` | `VendyTheme` | `.system` | Checkout page colour scheme |

**Theme behaviour:**
- `.light` / `.dark` — appends `?theme=light` or `?theme=dark` to the checkout URL
- `.system` — omits the param; the checkout page auto-detects via `prefers-color-scheme`

Call `popup.dispose()` when the owning widget is disposed to release the HTTP client.

---

### `popup.newTransaction(context, options)`

Creates a new payment session via the Vendy API, then opens the checkout.

Returns a `Future<void>` that resolves once the API call completes. Use the callbacks for payment outcomes.

```dart
await popup.newTransaction(
  context,
  NewTransactionOptions(
    key: 'Bearer YOUR_API_TOKEN',  // required
    amount: 10000,                  // required
    msisdn: '2348012345678',        // required
    currency: 'NGN',                // required
    product: VendyProduct.retail,   // required

    // optional
    test: false,
    channel: VendyChannel.web,
    device: VendyDevice.android,
    chargeCustomer: false,
    meta: VendyMeta(
      narration: 'Order #1042',
      transactionId: 'internal_id',
      extra: {'orderId': 42},
    ),

    onLoad:    () { /* iframe finished loading */ },
    onSuccess: (tx) { /* payment completed */ },
    onCancel:  () { /* user closed the popup */ },
    onError:   (err) { /* API or checkout error */ },
  ),
);
```

---

### `popup.resumeTransaction(context, paymentLinkOrRef, options)`

Opens the checkout for an existing payment. Accepts a full `https://` URL or a bare payment reference (e.g. `pyr_abc123`).

```dart
// Using a full URL
popup.resumeTransaction(
  context,
  'https://checkout.myvendy.com/pyr_abc123',
  ResumeTransactionOptions(
    onSuccess: (tx) => debugPrint('Paid: ${tx.refId}'),
    onCancel:  () => debugPrint('Cancelled'),
    onError:   (err) => debugPrint(err.message),
  ),
);

// Using a bare reference
popup.resumeTransaction(
  context,
  'pyr_abc123',
  ResumeTransactionOptions(
    onSuccess: (tx) => debugPrint('Paid: ${tx.refId}'),
  ),
);
```

Non-HTTPS URLs are rejected immediately via `onError`.

---

### `popup.cancelTransaction()`

Closes the checkout programmatically. Does **not** fire `onCancel` — that callback is reserved for user-initiated closes (tapping the × button or swiping away the sheet).

```dart
// e.g. close after a timeout
Future.delayed(const Duration(minutes: 5), popup.cancelTransaction);
```

---

### `popup.isOpen`

Returns `true` if a checkout is currently visible.

---

## Types

### `NewTransactionOptions`

| Property         | Type                                | Required | Description                            |
|------------------|-------------------------------------|----------|----------------------------------------|
| `key`            | `String`                            | ✓        | `"Bearer <token>"`                     |
| `amount`         | `num`                               | ✓        | Amount in smallest currency unit       |
| `msisdn`         | `String`                            | ✓        | Customer phone number                  |
| `currency`       | `String`                            | ✓        | ISO currency code, e.g. `"NGN"`        |
| `test`           | `bool`                              |          | Switch between test mode and live mode |
| `product`        | `VendyProduct`                      | ✓        | See below                              |
| `channel`        | `VendyChannel?`                     |          | `whatsapp` \| `web`                    |
| `device`         | `VendyDevice?`                      |          | `ios` \| `android` \| `web`            |
| `meta`           | `VendyMeta?`                        |          | Extra metadata                         |
| `chargeCustomer` | `bool?`                             |          | Whether to charge the customer         |
| `onSuccess`      | `void Function(VendyPaymentData)?`  |          |                                        |
| `onLoad`         | `void Function()?`                  |          |                                        |
| `onCancel`       | `void Function()?`                  |          |                                        |
| `onError`        | `void Function(VendyError)?`        |          |                                        |

### `VendyProduct`

```dart
enum VendyProduct { transactions, events, foods, retail, services }
```

### `VendyTheme`

```dart
enum VendyTheme { light, dark, system }
```

### `PresentationMode` / `SlideDirection`

```dart
enum PresentationMode { modal, fullscreen }
enum SlideDirection   { up, down, left, right }
```

### `VendyTransactionData`

```dart
class VendyTransactionData {
  final int    id;
  final int    businessId;
  final String msisdn;
  final num    requestAmount;
  final num    amount;
  final String method;
  final String currency;
  final String refId;          // payment reference
  final String businessName;
  final String paymentLink;
  final VendyMeta? meta;
}
```

### `VendyPaymentData`

```dart
class VendyPaymentData {
  final String refId;
  final String msisdn;
  final num amount;
  final num requestAmount;
  final String currency;
  final String description;
  final num requestAmount;
  final num billRate;
  final num billAmount;
  final num billRequestAmount;
  final String billCurrency;
  final num fees;
  final Map<String, dynamic> method;
  final Map<String, dynamic> brand;
  final String status;
  final String reason;
  final String rawReason;
  final String createdAt;
  final String updatedAt;
  final Map<String, dynamic>? metadata;
}
```

### `VendyError`

```dart
class VendyError {
  final String  message;
  final Object? code;
  final Object? raw;   // original exception or API response body
}
```

### `VendyMeta`

```dart
class VendyMeta {
  final String? narration;
  final String? transactionId;
  final Map<String, dynamic> extra;  // any additional fields
}
```

---

## Examples

### StatefulWidget

```dart
import 'package:flutter/material.dart';
import 'package:vendy/vendy.dart';

class PaymentScreen extends StatefulWidget {
  const PaymentScreen({super.key});

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  final _popup = VendyPopup(
    presentationMode: PresentationMode.modal,
    theme: VendyTheme.system,
  );

  @override
  void dispose() {
    _popup.dispose();
    super.dispose();
  }

  Future<void> _startPayment() async {
    await _popup.newTransaction(
      context,
      NewTransactionOptions(
        key: 'Bearer YOUR_API_TOKEN',
        amount: 15000,
        msisdn: '2348012345678',
        test: false,
        currency: 'NGN',
        product: VendyProduct.events,
        onSuccess: (tx) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Payment successful: ${tx.refId}')),
          );
        },
        onError: (err) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error: ${err.message}')),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Checkout')),
      body: Center(
        child: ElevatedButton(
          onPressed: _startPayment,
          child: const Text('Pay NGN 150.00'),
        ),
      ),
    );
  }
}
```

### Fullscreen with slide-up transition

```dart
final popup = VendyPopup(
  presentationMode: PresentationMode.fullscreen,
  slideDirection: SlideDirection.up,
  theme: VendyTheme.dark,
);
```

### Resume an existing payment

```dart
// After receiving a payment reference from your backend:
popup.resumeTransaction(
  context,
  'pyr_abc123',
  ResumeTransactionOptions(
    onSuccess: (tx) => debugPrint('Completed: ${tx.refId}'),
    onError:   (err) => debugPrint('Failed: ${err.message}'),
  ),
);
```

### With metadata

```dart
await popup.newTransaction(
  context,
  NewTransactionOptions(
    key: 'Bearer YOUR_API_TOKEN',
    amount: 25000,
    msisdn: '2348012345678',
    currency: 'NGN',
    test: true,
    product: VendyProduct.retail,
    meta: VendyMeta(
      narration: 'Order #5001',
      transactionId: 'order_5001',
      extra: {
        'customerId': 'cust_xyz',
        'items': ['shirt', 'shoes'],
      },
    ),
    onSuccess: (tx) => debugPrint('Paid'),
  ),
);
```

---

## Development

```bash
flutter pub get
flutter test          # run all unit tests
flutter analyze       # static analysis
```

## Requirements

- Flutter >= 3.10
- Dart >= 3.11
