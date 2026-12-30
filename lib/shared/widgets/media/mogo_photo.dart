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
      return Image.asset(
        address,
        fit: fit,
        gaplessPlayback: true,
        errorBuilder: (context, error, stackTrace) => fallback,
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
