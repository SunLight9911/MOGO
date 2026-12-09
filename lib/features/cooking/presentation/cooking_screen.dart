import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/theme/colors/mogo_colors.dart';
import '../../../core/theme/radius/mogo_radius.dart';
import '../../../core/theme/typography/mogo_typography.dart';
import '../../../shared/widgets/chrome/mogo_chrome.dart';
import '../../../shared/widgets/media/mogo_photo.dart';

class CookingScreen extends StatefulWidget {
  const CookingScreen({super.key});

  @override
  State<CookingScreen> createState() => _CookingScreenState();
}

class _CookingScreenState extends State<CookingScreen> {
  static const _steps = <(String, String)>[
    ('Орцоо бэлдэж, тавгаа халаана.', '1 мин'),
    ('Гоймоны усыг буцалгаж, давс хийнэ.', '2 мин'),
    (
      'Сармисаа жижиглэн хэрчиж, хайруулын тавганд цөцгийн тос хийж зөөлөн галаар шаргал өнгөтэй болтол хуурна.',
      '2 мин',
    ),
    ('Цөцгий болон пармезан бяслаг нэмж өтгөн соус болгоно.', '3 мин'),
    ('Чанасан гоймон, тахиагаа соустай нэгтгэнэ.', '2 мин'),
    ('Ногоогоор чимэглэж, амталж таваглана.', '1 мин'),
  ];

  int _index = 2;
  int _seconds = 120;
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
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
      setState(() {
        if (_seconds <= 1) {
          _seconds = 0;
          _timer?.cancel();
          _timer = null;
        } else {
          _seconds -= 1;
        }
      });
    });
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final minutes = (_seconds ~/ 60).toString().padLeft(2, '0');
    final seconds = (_seconds % 60).toString().padLeft(2, '0');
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
                  value: (_index + 1) / _steps.length,
                  color: MogoColors.coral,
                  backgroundColor: MogoColors.sand,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Text(
              '${((_index + 1) / _steps.length * 100).round()}% биелсэн',
              style: MogoTypography.caption,
            ),
          ],
        ),
        const SizedBox(height: 14),
        Text(
          '${_index + 1} / ${_steps.length} АЛХАМ · ${_steps[_index].$2}',
          style: MogoTypography.caption.copyWith(
            color: MogoColors.coral,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 8),
        Text(_steps[_index].$1, style: MogoTypography.h2),
        const SizedBox(height: 12),
        ClipRRect(
          borderRadius: MogoRadius.heroAll,
          child: const SizedBox(
            height: 220,
            width: double.infinity,
            child: MogoPhoto(url: MogoImages.garlic),
          ),
        ),
        const SizedBox(height: 8),
        Text('Зөөлөн гал · Дунд зэрэг', style: MogoTypography.caption),
        const SizedBox(height: 14),
        MogoSoftCard(
          child: Column(
            children: [
              const Text('Сармисны таймер', style: MogoTypography.label),
              Text('$minutes:$seconds', style: MogoTypography.display),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: MogoWideButton(
                      label: _timer == null ? 'Эхлүүлэх' : 'Зогсоох',
                      icon: _timer == null
                          ? Icons.play_arrow_rounded
                          : Icons.pause_rounded,
                      onPressed: _toggle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filledTonal(
                    tooltip: 'Дахин тохируулах',
                    onPressed: () {
                      _timer?.cancel();
                      setState(() {
                        _timer = null;
                        _seconds = 120;
                      });
                    },
                    icon: const Icon(Icons.restart_alt_rounded),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        const MogoSoftCard(
          color: MogoColors.oat,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Ахлах тогоочийн зөвлөгөө', style: MogoTypography.label),
              SizedBox(height: 4),
              Text(
                'Сармисыг түлэхгүй тулд галаа багасгаж, 1 минутаас илүү шарахгүй байх нь чухал.',
                style: MogoTypography.body,
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            IconButton.outlined(
              tooltip: 'Өмнөх',
              onPressed: _index == 0 ? null : () => setState(() => _index -= 1),
              icon: const Icon(Icons.arrow_back_rounded),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: MogoWideButton(
                label: _index == _steps.length - 1
                    ? 'Дуусгах'
                    : 'Дараагийн алхам (${_index + 2}/${_steps.length})',
                onPressed: () {
                  if (_index == _steps.length - 1) {
                    mogoToast(context, 'Хоол бэлэн. Сайхан зооглоорой.');
                    return;
                  }
                  setState(() => _index += 1);
                },
              ),
            ),
          ],
        ),
      ],
    );
  }
}
