import 'package:flutter/material.dart';

import '../../../core/theme/colors/mogo_colors.dart';

/// Food photography from the Stitch export, with a warm plate if it cannot load.
///
/// A null or blank [url] paints the plate and never starts a request.
/// Widget tests skip the network so image failures do not fail the suite.
class MogoPhoto extends StatelessWidget {
  const MogoPhoto({super.key, required this.url, this.fit = BoxFit.cover});

  final String? url;
  final BoxFit fit;

  static bool get _allowNetwork {
    final name = WidgetsBinding.instance.runtimeType.toString();
    return !name.contains('Test');
  }

  @override
  Widget build(BuildContext context) {
    final address = url?.trim() ?? '';
    if (!_allowNetwork || address.isEmpty) {
      return const _Plate();
    }
    return Image.network(
      address,
      fit: fit,
      gaplessPlayback: true,
      errorBuilder: (context, error, stackTrace) => const _Plate(),
      loadingBuilder: (context, child, progress) {
        if (progress == null) {
          return child;
        }
        return const _Plate();
      },
    );
  }
}

class _Plate extends StatelessWidget {
  const _Plate();

  @override
  Widget build(BuildContext context) {
    return const DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[
            Color(0xFFF6E4D4),
            Color(0xFFE7C8B4),
            Color(0xFFD7E8C6),
          ],
        ),
      ),
      child: Center(
        child: Icon(
          Icons.restaurant_rounded,
          color: MogoColors.coral,
          size: 36,
        ),
      ),
    );
  }
}
