import 'package:flutter/material.dart';

/// Shows [child] as an iOS-style bottom sheet occupying 90 % of screen height.
Future<void> showVendyModal(BuildContext context, Widget child) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    enableDrag: false,
    backgroundColor: Colors.transparent,
    builder: (_) => SizedBox(
      height: MediaQuery.of(context).size.height * 0.9,
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
        child: child,
      ),
    ),
  );
}
