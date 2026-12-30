import 'dart:async';

import 'package:flutter/material.dart';

import '../../../app/navigation/mogo_router.dart';
import '../../../core/state/mogo_store.dart';
import '../../../core/theme/colors/mogo_palette.dart';
import '../../../core/theme/radius/mogo_radius.dart';
import '../../../core/theme/typography/mogo_typography.dart';
import '../../../shared/widgets/chrome/mogo_chrome.dart';
import '../../../shared/widgets/media/mogo_photo.dart';
import '../../catalog/mogo_demo.dart';

class CookingScreen extends StatefulWidget {
  const CookingScreen({super.key, required this.recipeId});

  final String recipeId;

  @override
  State<CookingScreen> createState() => _CookingScreenState();
}

class _CookingScreenState extends State<CookingScreen> {
  int _index = 0;
  late int _seconds;
  Timer? _timer;

  MogoRecipe get _recipe =>
      MogoStoreScope.read(context).recipeById(widget.recipeId);

  MogoRecipeStep get _step => _recipe.steps[_index];

  @override
  void initState() {
    super.initState();
    _seconds = _recipe.steps.first.timerSeconds ?? 0;
  }

  @override
  void didUpdateWidget(CookingScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.recipeId != widget.recipeId) {
      _timer?.cancel();
      _timer = null;
      _index = 0;
      _seconds = _recipe.steps.first.timerSeconds ?? 0;
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _moveTo(int index) {
    _timer?.cancel();
    _timer = null;
    _index = index;
    _seconds = _recipe.steps[index].timerSeconds ?? 0;
  }

  void _toggle() {
    if (_timer != null) {
      _timer?.cancel();
      setState(() => _timer = null);
      return;
    }
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) {
        return;
      }
      var finished = false;
      setState(() {
        if (_seconds <= 1) {
          _seconds = 0;
          _timer?.cancel();
          _timer = null;
          finished = true;
        } else {
          _seconds -= 1;
        }
      });
      if (finished) {
        mogoToast(context, 'Хугацаа дууслаа.');
      }
    });
    setState(() {});
  }

  String _clock(int total) {
    final minutes = (total ~/ 60).toString().padLeft(2, '0');
    final seconds = (total % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    final recipe = _recipe;
    final steps = recipe.steps;
    final step = _step;
    final timerSeconds = step.timerSeconds;
    final palette = MogoPalette.of(context);
    return MogoScreenScroll(
      bottom: 24,
      header: const MogoBackBar(title: 'Хоол хийх горим'),
      children: [
        Row(
          children: [
            Expanded(
              child: ClipRRect(
                borderRadius: MogoRadius.pillAll,
                child: LinearProgressIndicator(
                  minHeight: 6,
                  value: (_index + 1) / steps.length,
                  color: palette.coral,
                  backgroundColor: palette.sand,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Text(
              '${((_index + 1) / steps.length * 100).round()}% биелсэн',
              style: MogoTypography.caption,
            ),
          ],
        ),
        const SizedBox(height: 14),
        Text(
          '${_index + 1} / ${steps.length} АЛХАМ · ${step.timeLabel}',
          style: MogoTypography.caption.copyWith(
            color: palette.coral,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 8),
        Text(step.title, style: MogoTypography.h2),
        const SizedBox(height: 6),
        Text(
          step.body,
          style: MogoTypography.body.copyWith(color: palette.textSecondary),
        ),
        const SizedBox(height: 12),
        ClipRRect(
          borderRadius: MogoRadius.heroAll,
          child: SizedBox(
            height: 220,
            width: double.infinity,
            child: MogoPhoto(
              url: recipe.image,
              recipeId: recipe.id,
              cuisine: recipe.cuisine,
              meal: recipe.meal,
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          recipe.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: MogoTypography.caption,
        ),
        if (timerSeconds != null) ...[
          const SizedBox(height: 14),
          MogoSoftCard(
            child: Column(
              children: [
                Text('${step.title} · таймер', style: MogoTypography.label),
                Text(_clock(_seconds), style: MogoTypography.display),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: MogoWideButton(
                        label: _seconds == 0
                            ? 'Дууссан'
                            : _timer == null
                            ? 'Эхлүүлэх'
                            : 'Зогсоох',
                        icon: _seconds == 0
                            ? Icons.check_rounded
                            : _timer == null
                            ? Icons.play_arrow_rounded
                            : Icons.pause_rounded,
                        onPressed: _seconds == 0 ? null : _toggle,
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.filledTonal(
                      tooltip: 'Дахин тохируулах',
                      onPressed: () {
                        _timer?.cancel();
                        setState(() {
                          _timer = null;
                          _seconds = timerSeconds;
                        });
                      },
                      icon: const Icon(Icons.restart_alt_rounded),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
        if (step.tip != null) ...[
          const SizedBox(height: 12),
          MogoSoftCard(
            color: palette.oat,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Ахлах тогоочийн зөвлөгөө',
                  style: MogoTypography.label,
                ),
                const SizedBox(height: 4),
                Text(step.tip!, style: MogoTypography.body),
              ],
            ),
          ),
        ],
        const SizedBox(height: 16),
        Row(
          children: [
            IconButton.outlined(
              tooltip: 'Өмнөх',
              onPressed: _index == 0
                  ? null
                  : () => setState(() => _moveTo(_index - 1)),
              icon: const Icon(Icons.arrow_back_rounded),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: MogoWideButton(
                label: _index == steps.length - 1
                    ? 'Дуусгах'
                    : 'Дараагийн алхам (${_index + 2}/${steps.length})',
                onPressed: () {
                  if (_index == steps.length - 1) {
                    _timer?.cancel();
                    mogoToast(context, 'Хоол бэлэн. Сайхан зооглоорой.');
                    MogoScope.of(context).pop();
                    return;
                  }
                  setState(() => _moveTo(_index + 1));
                },
              ),
            ),
          ],
        ),
      ],
    );
  }
}
