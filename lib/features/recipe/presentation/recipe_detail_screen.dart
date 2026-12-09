import 'package:flutter/material.dart';

import '../../../app/navigation/mogo_router.dart';
import '../../../core/theme/colors/mogo_colors.dart';
import '../../../core/theme/radius/mogo_radius.dart';
import '../../../core/theme/typography/mogo_typography.dart';
import '../../../shared/widgets/chrome/mogo_chrome.dart';
import '../../../shared/widgets/media/mogo_photo.dart';
import '../../catalog/mogo_demo.dart';

class RecipeDetailScreen extends StatefulWidget {
  const RecipeDetailScreen({super.key});

  @override
  State<RecipeDetailScreen> createState() => _RecipeDetailScreenState();
}

class _RecipeDetailScreenState extends State<RecipeDetailScreen> {
  int _servings = 2;
  bool _saved = false;
  final Set<int> _have = <int>{0, 1};

  static const _base = <(String, String, double, String)>[
    ('Тахианы цээж мах', 'жижиг шоо дөрвөлжин хэрчсэн', 250, 'г'),
    ('Pasta (Fettuccine)', 'өндөгтэй паста байвал сайн', 200, 'г'),
    ('Cream (33% цөцгий)', 'өтгөн амт өгнө', 150, 'мл'),
    ('Сармис', 'маш нарийн хэрчсэн', 2, 'хумс'),
    ('Пармезан бяслаг', 'шинэхэн үрсэн', 30, 'г'),
  ];

  @override
  Widget build(BuildContext context) {
    final recipe = MogoDemo.byId(MogoScope.of(context).recipeId);
    final factor = _servings / 2;
    return MogoScreenScroll(
      bottom: 28,
      header: MogoBackBar(
        title: 'Жор',
        trailing: IconButton(
          tooltip: _saved ? 'Хадгалснаас хасах' : 'Хадгалах',
          onPressed: () => setState(() => _saved = !_saved),
          icon: Icon(
            _saved ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
          ),
        ),
      ),
      children: [
        ClipRRect(
          borderRadius: MogoRadius.heroAll,
          child: SizedBox(
            height: 240,
            width: double.infinity,
            child: MogoPhoto(url: recipe.image),
          ),
        ),
        const SizedBox(height: 14),
        Text(
          '${recipe.cuisine} · ${recipe.meal}',
          style: MogoTypography.caption.copyWith(
            color: MogoColors.sageDark,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 4),
        Text(recipe.title, style: MogoTypography.h1),
        const SizedBox(height: 6),
        Text(
          recipe.blurb,
          style: MogoTypography.body.copyWith(color: MogoColors.textSecondary),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            _Fact(
              icon: Icons.timer_outlined,
              title: '${recipe.minutes} мин',
              detail: 'Хугацаа',
            ),
            _Fact(
              icon: Icons.soup_kitchen_outlined,
              title: recipe.level,
              detail: 'Түвшин',
            ),
            _Fact(
              icon: Icons.local_fire_department_outlined,
              title: '${recipe.kcal} ккал',
              detail: 'Илчлэг',
            ),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            const Expanded(
              child: Text('Орц найрлага', style: MogoTypography.h3),
            ),
            Text('$_servings хүний порц', style: MogoTypography.caption),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            _RoundIcon(
              icon: Icons.remove_rounded,
              onTap: () =>
                  setState(() => _servings = (_servings - 1).clamp(1, 8)),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Text('$_servings', style: MogoTypography.h2),
            ),
            _RoundIcon(
              icon: Icons.add_rounded,
              onTap: () =>
                  setState(() => _servings = (_servings + 1).clamp(1, 8)),
            ),
            const Spacer(),
            Text(
              '${_have.length} / ${_base.length} бэлэн',
              style: MogoTypography.caption.copyWith(
                color: MogoColors.sageDark,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        for (var i = 0; i < _base.length; i++)
          CheckboxListTile(
            value: _have.contains(i),
            onChanged: (value) => setState(() {
              if (value ?? false) {
                _have.add(i);
              } else {
                _have.remove(i);
              }
            }),
            activeColor: MogoColors.sageDark,
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            title: Text(_base[i].$1, style: MogoTypography.label),
            subtitle: Text(_base[i].$2, style: MogoTypography.caption),
            secondary: Text(
              '${(_base[i].$3 * factor).round()} ${_base[i].$4}',
              style: MogoTypography.caption,
            ),
          ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: () => mogoToast(
            context,
            'Дутуу ${_base.length - _have.length} орцыг сагсанд нэмлээ.',
          ),
          icon: const Icon(Icons.add_shopping_cart_rounded),
          label: Text(
            'Дутуу ${_base.length - _have.length} орцыг сагсанд нэмэх',
          ),
        ),
        const SizedBox(height: 18),
        const Text('Хийх дараалал', style: MogoTypography.h3),
        const SizedBox(height: 8),
        const _Step(
          index: '1',
          title: 'Гоймон чанах',
          time: '8-9 мин',
          body:
              'Буцалж буй давстай усанд пастагаа al dente болтол чанаж шүүнэ.',
        ),
        const _Step(
          index: '2',
          title: 'Тахианы мах шарах',
          time: '6-7 мин',
          body: 'Халуун тавганд тахиагаа алтан шаргал болтол шарж амтална.',
        ),
        const _Step(
          index: '3',
          title: 'Соус бэлтгэх',
          time: '3-4 мин',
          body: 'Сармис, цөцгий, пармезанаар өтгөн соус бэлдэнэ.',
        ),
        const _Step(
          index: '4',
          title: 'Нэгтгэх & таваглах',
          time: 'Бэлэн',
          body: 'Гоймон, тахиа, соусыг нэгтгэж ногоогоор чимж өгнө.',
        ),
        const SizedBox(height: 16),
        MogoWideButton(
          label: 'Хоол хийж эхлэх',
          icon: Icons.soup_kitchen_rounded,
          onPressed: () => MogoScope.of(context).open(MogoPlace.cooking),
        ),
      ],
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact({required this.icon, required this.title, required this.detail});

  final IconData icon;
  final String title;
  final String detail;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.only(right: 8),
        child: MogoSoftCard(
          padding: const EdgeInsets.all(10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: MogoColors.coral, size: 18),
              const SizedBox(height: 6),
              Text(title, style: MogoTypography.label),
              Text(detail, style: MogoTypography.caption),
            ],
          ),
        ),
      ),
    );
  }
}

class _RoundIcon extends StatelessWidget {
  const _RoundIcon({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: MogoColors.sand,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Icon(icon, size: 18),
        ),
      ),
    );
  }
}

class _Step extends StatelessWidget {
  const _Step({
    required this.index,
    required this.title,
    required this.time,
    required this.body,
  });

  final String index;
  final String title;
  final String time;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 16,
            backgroundColor: MogoColors.coralSoft,
            child: Text(
              index,
              style: MogoTypography.label.copyWith(color: MogoColors.coral),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('$title · $time', style: MogoTypography.label),
                Text(
                  body,
                  style: MogoTypography.body.copyWith(
                    color: MogoColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
