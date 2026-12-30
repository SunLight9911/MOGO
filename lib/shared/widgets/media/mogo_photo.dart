import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'mogo_recipe_art.dart';

/// Recipe or editorial image.
///
/// A null or blank [url] paints cuisine and meal art and never starts a
/// request. Asset paths such as `assets/images/recipes/<id>.webp` load from
/// the bundle. Network addresses load only outside widget tests. Any load
/// failure falls back to the same art.
class MogoPhoto extends StatelessWidget {
  const MogoPhoto({
    super.key,
    required this.url,
    this.fit = BoxFit.cover,
    this.recipeId,
    this.cuisine,
    this.meal,
  });

  final String? url;
  final BoxFit fit;
  final String? recipeId;
  final String? cuisine;
  final String? meal;

  static bool get _allowNetwork {
    final name = WidgetsBinding.instance.runtimeType.toString();
    return !name.contains('Test');
  }

  @override
  Widget build(BuildContext context) {
    final address = url?.trim() ?? '';
    final fallback = _RecipeFallback(
      recipeId: recipeId,
      cuisine: cuisine,
      meal: meal,
    );
    if (address.isEmpty) {
      return fallback;
    }
    if (MogoRecipeArt.isAssetPath(address)) {
      return _CoverAssetPhoto(address: address, fit: fit, fallback: fallback);
    }
    if (!_allowNetwork || !MogoRecipeArt.isNetworkPath(address)) {
      return fallback;
    }
    return Image.network(
      address,
      fit: fit,
      gaplessPlayback: true,
      errorBuilder: (context, error, stackTrace) => fallback,
      loadingBuilder: (context, child, progress) {
        if (progress == null) {
          return child;
        }
        return fallback;
      },
    );
  }
}

/// Decode size for an asset photo, in physical pixels.
///
/// Only [width] is set so the bitmap keeps its aspect ratio. When the
/// intrinsic size is known, the width is large enough for [BoxFit.cover]
/// so both decoded sides are at least the laid-out size × DPR. Unbounded
/// sides are left unset.
({int? width, int? height}) mogoPhotoDecodeCache({
  required double width,
  required double height,
  required double devicePixelRatio,
  int? imageWidth,
  int? imageHeight,
}) {
  final widthPx = _cachePx(width, devicePixelRatio);
  final heightPx = _cachePx(height, devicePixelRatio);
  if (widthPx != null &&
      heightPx != null &&
      imageWidth != null &&
      imageHeight != null &&
      imageWidth > 0 &&
      imageHeight > 0) {
    final coverWidth = math.max(
      widthPx,
      (heightPx * imageWidth / imageHeight).ceil(),
    );
    return (width: coverWidth, height: null);
  }
  if (widthPx != null && heightPx != null) {
    if (widthPx >= heightPx) {
      return (width: widthPx, height: null);
    }
    return (width: null, height: heightPx);
  }
  return (width: widthPx, height: heightPx);
}

int? _cachePx(double logical, double devicePixelRatio) {
  if (!logical.isFinite || logical <= 0) {
    return null;
  }
  final ratio = devicePixelRatio.isFinite && devicePixelRatio > 0
      ? devicePixelRatio
      : 1.0;
  final pixels = (logical * ratio).ceil();
  if (pixels < 1) {
    return 1;
  }
  return pixels;
}

class _CoverAssetPhoto extends StatefulWidget {
  const _CoverAssetPhoto({
    required this.address,
    required this.fit,
    required this.fallback,
  });

  final String address;
  final BoxFit fit;
  final Widget fallback;

  @override
  State<_CoverAssetPhoto> createState() => _CoverAssetPhotoState();
}

class _CoverAssetPhotoState extends State<_CoverAssetPhoto> {
  int? _imageWidth;
  int? _imageHeight;
  bool _failed = false;
  int _loadId = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _loadHeader();
  }

  @override
  void didUpdateWidget(covariant _CoverAssetPhoto oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.address != widget.address) {
      _loadHeader();
    }
  }

  Future<void> _loadHeader() async {
    final loadId = ++_loadId;
    final address = widget.address;
    try {
      final data = await DefaultAssetBundle.of(context).load(address);
      final bytes = data.buffer.asUint8List(
        data.offsetInBytes,
        data.lengthInBytes,
      );
      final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
      final descriptor = await ui.ImageDescriptor.encoded(buffer);
      final width = descriptor.width;
      final height = descriptor.height;
      descriptor.dispose();
      buffer.dispose();
      if (!mounted || loadId != _loadId) {
        return;
      }
      setState(() {
        _imageWidth = width;
        _imageHeight = height;
        _failed = false;
      });
    } catch (_) {
      if (!mounted || loadId != _loadId) {
        return;
      }
      setState(() {
        _failed = true;
        _imageWidth = null;
        _imageHeight = null;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_failed) {
      return widget.fallback;
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        final dpr = MediaQuery.devicePixelRatioOf(context);
        final cache = mogoPhotoDecodeCache(
          width: constraints.maxWidth,
          height: constraints.maxHeight,
          devicePixelRatio: dpr,
          imageWidth: _imageWidth,
          imageHeight: _imageHeight,
        );
        return Image.asset(
          widget.address,
          fit: widget.fit,
          gaplessPlayback: true,
          cacheWidth: cache.width,
          cacheHeight: cache.height,
          errorBuilder: (context, error, stackTrace) => widget.fallback,
        );
      },
    );
  }
}

class _RecipeFallback extends StatelessWidget {
  const _RecipeFallback({this.recipeId, this.cuisine, this.meal});

  final String? recipeId;
  final String? cuisine;
  final String? meal;

  @override
  Widget build(BuildContext context) {
    final look = MogoRecipeArt.look(
      recipeId: recipeId,
      cuisine: cuisine,
      meal: meal,
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: look.colors,
        ),
      ),
      child: Center(child: Icon(look.icon, color: look.iconColor, size: 36)),
    );
  }
}
