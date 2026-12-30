import 'package:flutter/material.dart';

import '../../../app/navigation/mogo_router.dart';
import '../../../core/api/mogo_api_limits.dart';
import '../../../core/constants/mogo_copy.dart';
import '../../../core/constants/mogo_features.dart';
import '../../../core/state/mogo_store.dart';
import '../../../core/state/mogo_user_state.dart';
import '../../../core/theme/colors/mogo_palette.dart';
import '../../../core/theme/typography/mogo_typography.dart';
import '../../../shared/widgets/chrome/mogo_chrome.dart';

class AddIngredientScreen extends StatefulWidget {
  const AddIngredientScreen({super.key});

  @override
  State<AddIngredientScreen> createState() => _AddIngredientScreenState();
}

class _AddIngredientScreenState extends State<AddIngredientScreen> {
  static const _suggestions = <String>[
    'Сүү',
    'Өндөг',
    'Тахианы мах',
    'Лууван',
    'Төмс',
    'Бяслаг',
  ];
  static const _categories = <String>[
    'Мах, уураг',
    'Ногоо, жимс',
    'Сүү, өндөг',
    'Үр тариа',
  ];
  static const _units = <String>['г', 'кг', 'мл', 'л', 'ш', 'боодол'];
  static const _places = <String>['Хөргөгч', 'Хөлдөөгч', 'Шүүгээ'];
  static const _expiry = <String>['+3 хоног', '+7 хоног', '+1 сар'];

  final TextEditingController _name = TextEditingController(
    text: 'Тахианы цээж мах',
  );
  String? _nameError;
  String? _amountError;
  int _amount = 500;
  int _category = 0;
  int _unit = 0;
  int _place = 0;
  int _expiryIndex = 1;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = MogoPalette.of(context);
    return MogoScreenScroll(
      bottom: 24,
      header: const MogoBackBar(title: 'Орц нэмэх'),
      children: [
        Text(
          'Орц нэмэх',
          style: MogoTypography.h1.copyWith(color: palette.text),
        ),
        Text(
          'Хөргөгч эсвэл шүүгээндээ шинэ хүнс, амтлагч нэмэх.',
          style: MogoTypography.body.copyWith(color: palette.textSecondary),
        ),
        if (MogoFeatures.showIngredientAiCard) ...[
          const SizedBox(height: 12),
          MogoSoftCard(
            color: palette.mint,
            child: Row(
              children: [
                MogoIconDisc(
                  icon: Icons.auto_awesome_rounded,
                  background: palette.card,
                ),
                SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Ухаалаг таних AI', style: MogoTypography.label),
                      Text(
                        'Баримт эсвэл баркод уншуулахад орц, хэмжээ автоматаар бөглөгдөнө.',
                        style: MogoTypography.caption,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 14),
        TextField(
          controller: _name,
          maxLength: 80,
          onChanged: (_) {
            if (_nameError != null) {
              setState(() => _nameError = null);
            }
          },
          decoration: InputDecoration(
            labelText: 'Орцын нэр',
            prefixIcon: const Icon(Icons.restaurant_rounded),
            errorText: _nameError,
            errorMaxLines: 6,
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          children: [
            for (final item in _suggestions)
              ActionChip(
                label: Text(item),
                onPressed: () => setState(() => _name.text = item),
              ),
          ],
        ),
        const SizedBox(height: 16),
        const Text('Ангилал сонгох', style: MogoTypography.h3),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (var i = 0; i < _categories.length; i++)
              ChoiceChip(
                label: Text(_categories[i]),
                selected: _category == i,
                onSelected: (_) => setState(() => _category = i),
              ),
          ],
        ),
        const SizedBox(height: 16),
        const Text('Тоо хэмжээ ба нэгж', style: MogoTypography.h3),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            IconButton.filledTonal(
              onPressed: () => setState(() {
                _amount = (_amount - 50).clamp(0, 5000);
                _amountError = null;
              }),
              icon: const Icon(Icons.remove_rounded),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: Text('$_amount', style: MogoTypography.display),
            ),
            IconButton.filledTonal(
              onPressed: () => setState(() {
                _amount = (_amount + 50).clamp(0, 5000);
                _amountError = null;
              }),
              icon: const Icon(Icons.add_rounded),
            ),
          ],
        ),
        if (_amountError != null) ...[
          const SizedBox(height: 8),
          Text(
            _amountError!,
            key: const Key('pantry-amount-error'),
            style: MogoTypography.caption.copyWith(color: palette.error),
          ),
        ],
        Wrap(
          spacing: 8,
          children: [
            for (var i = 0; i < _units.length; i++)
              ChoiceChip(
                label: Text(_units[i]),
                selected: _unit == i,
                showCheckmark: false,
                onSelected: (_) => setState(() => _unit = i),
              ),
          ],
        ),
        const SizedBox(height: 16),
        const Text('Хадгалах байршил', style: MogoTypography.h3),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: [
            for (var i = 0; i < _places.length; i++)
              ChoiceChip(
                label: Text(_places[i]),
                selected: _place == i,
                onSelected: (_) => setState(() => _place = i),
              ),
          ],
        ),
        const SizedBox(height: 16),
        const Text('Дуусах хугацаа', style: MogoTypography.h3),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: [
            for (var i = 0; i < _expiry.length; i++)
              ChoiceChip(
                label: Text(_expiry[i]),
                selected: _expiryIndex == i,
                onSelected: (_) => setState(() => _expiryIndex = i),
              ),
          ],
        ),
        const SizedBox(height: 18),
        MogoWideButton(
          label: 'Гал тогоонд нэмэх',
          icon: Icons.add_circle_outline_rounded,
          onPressed: () async {
            final name = _name.text.trim();
            final detail =
                '$_amount ${_units[_unit]} · ${_places[_place]} · ${_expiry[_expiryIndex]}';
            final draft = MogoPantryItem(
              id: 'draft',
              name: name,
              label: name,
              detail: detail,
            );
            final writeError = mogoPantryWriteError(draft);
            if (writeError != null) {
              setState(() {
                if (writeError.contains('Хэмжээ')) {
                  _amountError = writeError;
                  _nameError = null;
                } else {
                  _nameError = writeError;
                  _amountError = null;
                }
              });
              return;
            }
            if (name.length > MogoApiLimits.pantryNameMax) {
              setState(() => _nameError = MogoCopy.pantryNameTooLong);
              return;
            }
            final added = await MogoStoreScope.read(context)
                .addPantryItem(name: name, label: name, detail: detail);
            if (!context.mounted) {
              return;
            }
            if (!added) {
              mogoToast(context, 'Энэ орц аль хэдийн бүртгэлтэй');
              return;
            }
            mogoToast(
              context,
              '$name · $_amount ${_units[_unit]} · ${_places[_place]} нэмэгдлээ.',
            );
            MogoScope.of(context).pop();
          },
        ),
        TextButton(
          onPressed: () => MogoScope.of(context).pop(),
          child: const Text('Цуцлах'),
        ),
      ],
    );
  }
}
