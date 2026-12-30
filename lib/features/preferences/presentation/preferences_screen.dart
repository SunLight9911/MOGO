import 'package:flutter/material.dart';

import '../../../app/navigation/mogo_router.dart';
import '../../../core/api/mogo_api_limits.dart';
import '../../../core/constants/mogo_copy.dart';
import '../../../core/state/mogo_store.dart';
import '../../../core/state/mogo_user_state.dart';
import '../../../core/theme/colors/mogo_palette.dart';
import '../../../core/theme/typography/mogo_typography.dart';
import '../../../shared/widgets/chrome/mogo_chrome.dart';

class PreferencesScreen extends StatefulWidget {
  const PreferencesScreen({super.key});

  @override
  State<PreferencesScreen> createState() => _PreferencesScreenState();
}

class _PreferencesScreenState extends State<PreferencesScreen> {
  static const _cuisines = <(String, String)>[
    ('Монгол уламжлалт', 'Шөл, мах, гурил'),
    ('Итали & Газар дундын', 'Паста, бяслаг'),
    ('Ази', 'Рамэн, кимчи'),
    ('Франц & Европ', 'Нарийн боов, соус'),
    ('Мексик & Латин', 'Тако, хурц халуун'),
    ('Энэтхэг', 'Карри, тандури'),
  ];
  static const _diets = <String>[
    'Тэнцвэртэй эрүүл хоол',
    'Өндөр уураг',
    'Бага нүүрс ус',
    'Цагаан хоолтон',
    'Кето',
  ];
  static const _times = <(String, String)>[
    ('15–20 мин', 'Хурдан, хялбар'),
    ('30–45 мин', 'Өдөр тутмын халуун хоол'),
    ('60+ мин', 'Амралтын өдрийн зоог'),
  ];

  final Set<int> _cuisine = <int>{};
  final Set<int> _diet = <int>{};
  final List<String> _avoid = <String>[];
  int _time = 0;
  int _people = 2;
  bool _hydrated = false;
  final TextEditingController _avoidInput = TextEditingController();
  String? _avoidError;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_hydrated) {
      return;
    }
    _hydrated = true;
    final preferences = MogoStoreScope.of(context).preferences;
    _cuisine.addAll(preferences.cuisineIndexes);
    _diet.addAll(preferences.dietIndexes);
    _avoid.addAll(preferences.avoid);
    _time = preferences.timeIndex;
    _people = preferences.people;
  }

  @override
  void dispose() {
    _avoidInput.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = MogoPalette.of(context);
    return MogoScreenScroll(
      bottom: 24,
      header: const MogoBackBar(title: 'Хоолны сонголт'),
      children: [
        Text(
          'УХААЛАГ ТОХИРУУЛГА',
          style: MogoTypography.caption.copyWith(
            color: palette.coral,
            fontWeight: FontWeight.w800,
          ),
        ),
        Text(
          'Таны амтлах мэдрэмж, бидний ухаалаг зөвлөмж',
          style: MogoTypography.h1.copyWith(color: palette.text),
        ),
        Text(
          'Таны өдөр тутмын хоолны сонирхолд нийцүүлэн MOGO төгс жор, цэсийг санал болгоно.',
          style: MogoTypography.body.copyWith(color: palette.textSecondary),
        ),
        const SizedBox(height: 16),
        Text(
          'Дуртай гал тогоо · ${_cuisine.length} сонгосон',
          style: MogoTypography.h3,
        ),
        const SizedBox(height: 8),
        for (var i = 0; i < _cuisines.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: MogoSoftCard(
              color: _cuisine.contains(i) ? palette.coralSoft : palette.card,
              onTap: () => setState(() {
                if (!_cuisine.add(i)) {
                  _cuisine.remove(i);
                }
              }),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _cuisines[i].$1,
                          style: MogoTypography.label.copyWith(
                            color: palette.text,
                          ),
                        ),
                        Text(
                          _cuisines[i].$2,
                          style: MogoTypography.caption.copyWith(
                            color: palette.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (_cuisine.contains(i))
                    Icon(Icons.check_circle_rounded, color: palette.coral),
                ],
              ),
            ),
          ),
        const SizedBox(height: 8),
        const Text('Хооллолтын дэглэм', style: MogoTypography.h3),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (var i = 0; i < _diets.length; i++)
              FilterChip(
                label: Text(_diets[i]),
                selected: _diet.contains(i),
                onSelected: (selected) => setState(() {
                  if (selected) {
                    _diet.add(i);
                  } else {
                    _diet.remove(i);
                  }
                }),
              ),
          ],
        ),
        const SizedBox(height: 16),
        const Text('Үл зохих & харшилтай орцууд', style: MogoTypography.h3),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: [
            for (final item in _avoid)
              InputChip(
                label: Text(item),
                onDeleted: () => setState(() => _avoid.remove(item)),
              ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _avoidInput,
                maxLength: MogoApiLimits.avoidMax,
                enabled: _avoid.length < MogoApiLimits.avoidItemsMax,
                decoration: const InputDecoration(
                  hintText: 'Орц эсвэл амтлагч бичих...',
                ),
                onSubmitted: _addAvoid,
              ),
            ),
            const SizedBox(width: 8),
            IconButton.filledTonal(
              key: const Key('avoid-add'),
              tooltip: 'Нэмэх',
              onPressed: _avoid.length >= MogoApiLimits.avoidItemsMax
                  ? null
                  : () => _addAvoid(_avoidInput.text),
              icon: const Icon(Icons.add_rounded),
            ),
          ],
        ),
        if (_avoidError != null) ...[
          const SizedBox(height: 6),
          Text(
            _avoidError!,
            key: const Key('avoid-error'),
            style: MogoTypography.caption.copyWith(color: palette.error),
          ),
        ] else if (_avoid.length >= MogoApiLimits.avoidItemsMax) ...[
          const SizedBox(height: 6),
          Text(
            MogoCopy.avoidLimitHint,
            key: const Key('avoid-limit-hint'),
            style: MogoTypography.caption.copyWith(
              color: palette.textSecondary,
            ),
          ),
        ],
        const SizedBox(height: 16),
        const Text('Хоол хийх дундаж хугацаа', style: MogoTypography.h3),
        const SizedBox(height: 8),
        for (var i = 0; i < _times.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: MogoSoftCard(
              color: _time == i ? palette.oat : palette.card,
              onTap: () => setState(() => _time = i),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _times[i].$1,
                    style: MogoTypography.label.copyWith(color: palette.text),
                  ),
                  Text(
                    _times[i].$2,
                    style: MogoTypography.caption.copyWith(
                      color: palette.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        const SizedBox(height: 8),
        Row(
          children: [
            const Expanded(
              child: Text('Порцын үндсэн хэмжээ', style: MogoTypography.h3),
            ),
            IconButton(
              onPressed: () =>
                  setState(() => _people = (_people - 1).clamp(1, 10)),
              icon: const Icon(Icons.remove_rounded),
            ),
            Text('$_people хүн', style: MogoTypography.h3),
            IconButton(
              onPressed: () =>
                  setState(() => _people = (_people + 1).clamp(1, 10)),
              icon: const Icon(Icons.add_rounded),
            ),
          ],
        ),
        const SizedBox(height: 12),
        MogoWideButton(
          label: 'Сонголтыг хадгалах',
          onPressed: () async {
            final next = MogoPreferences(
              cuisineIndexes: (_cuisine.toList()..sort()),
              dietIndexes: (_diet.toList()..sort()),
              avoid: List<String>.of(_avoid),
              timeIndex: _time,
              people: _people,
            );
            final writeError = mogoPreferencesWriteError(next);
            if (writeError != null) {
              setState(() => _avoidError = writeError);
              return;
            }
            final saved = await MogoStoreScope.read(context)
                .replacePreferences(next);
            if (!context.mounted) {
              return;
            }
            if (!saved) {
              setState(
                () => _avoidError =
                    mogoPreferencesWriteError(next) ?? MogoCopy.avoidLimitHint,
              );
              return;
            }
            mogoToast(context, 'Хоолны сонголт хадгалагдлаа.');
            MogoScope.of(context).pop();
          },
        ),
      ],
    );
  }

  void _addAvoid(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) {
      return;
    }
    if (trimmed.length > MogoApiLimits.avoidMax) {
      setState(() => _avoidError = 'Зайлсхийх орц 1-ээс 80 тэмдэгт байна.');
      return;
    }
    if (_avoid.length >= MogoApiLimits.avoidItemsMax &&
        !_avoid.contains(trimmed)) {
      setState(() => _avoidError = MogoCopy.avoidLimitHint);
      return;
    }
    setState(() {
      _avoidError = null;
      if (!_avoid.contains(trimmed)) {
        _avoid.add(trimmed);
      }
      _avoidInput.clear();
    });
  }
}
