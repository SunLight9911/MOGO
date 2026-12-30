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
      return LayoutBuilder(
        builder: (context, constraints) {
          final dpr = MediaQuery.devicePixelRatioOf(context);
          final cache = mogoPhotoDecodeCache(
            width: constraints.maxWidth,
            height: constraints.maxHeight,
            devicePixelRatio: dpr,
          );
          return Image.asset(
            address,
            fit: fit,
            gaplessPlayback: true,
            cacheWidth: cache.width,
            cacheHeight: cache.height,
            errorBuilder: (context, error, stackTrace) => fallback,
          );
        },
      );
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
/// Only one of [width] or [height] is set so the bitmap keeps its aspect
/// ratio. The longer laid-out side is used so [BoxFit.cover] still has
/// enough pixels after the crop. Unbounded sides are left unset.
({int? width, int? height}) mogoPhotoDecodeCache({
  required double width,
  required double height,
  required double devicePixelRatio,
}) {
  final widthPx = _cachePx(width, devicePixelRatio);
  final heightPx = _cachePx(height, devicePixelRatio);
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
