import 'package:flutter/material.dart';

import '../../../core/constants/mogo_features.dart';
import '../../../core/theme/colors/mogo_colors.dart';
import '../../../core/theme/typography/mogo_typography.dart';
import '../../../shared/widgets/chrome/mogo_chrome.dart';
import '../../catalog/mogo_demo.dart';

class GroceryScreen extends StatefulWidget {
  const GroceryScreen({super.key});

  @override
  State<GroceryScreen> createState() => _GroceryScreenState();
}

class _GroceryScreenState extends State<GroceryScreen> {
  late final List<bool> _checked = MogoDemo.grocery
      .map((item) => item.checked)
      .toList();

  @override
  Widget build(BuildContext context) {
    final done = _checked.where((value) => value).length;
    final total = _checked.length;
    final groups = <String>[];
    for (final item in MogoDemo.grocery) {
      if (!groups.contains(item.group)) {
        groups.add(item.group);
      }
    }

    return MogoScreenScroll(
      header: const MogoTopBar(pill: 'Сагс'),
      children: [
        Text(
          'УХААЛАГ ХУДАЛДАН АВАЛТ',
          style: MogoTypography.caption.copyWith(
            color: MogoColors.coral,
            fontWeight: FontWeight.w800,
          ),
        ),
        const Text('Худалдаж авах зүйлс', style: MogoTypography.h1),
        Text('Өнөөдөр, 18:45', style: MogoTypography.caption),
        const SizedBox(height: 12),
        MogoSoftCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '$done / $total бүтээгдэхүүн цуглуулсан',
                style: MogoTypography.label,
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(99),
                child: LinearProgressIndicator(
                  minHeight: 8,
                  value: total == 0 ? 0 : done / total,
                  backgroundColor: MogoColors.sand,
                  color: MogoColors.sageDark,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                done == total
                    ? 'Жагсаалт дууслаа.'
                    : 'Цуглуулалт сайн явж байна, амжилт хүсье!',
                style: MogoTypography.caption,
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            onPressed: () => setState(() {
              for (var i = 0; i < _checked.length; i++) {
                _checked[i] = false;
              }
            }),
            child: const Text('Дууссаныг арилгах'),
          ),
        ),
        for (final group in groups) ...[
          Text(group, style: MogoTypography.h3),
          const SizedBox(height: 8),
          for (var i = 0; i < MogoDemo.grocery.length; i++)
            if (MogoDemo.grocery[i].group == group)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: MogoSoftCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  child: CheckboxListTile(
                    value: _checked[i],
                    onChanged: (value) =>
                        setState(() => _checked[i] = value ?? false),
                    activeColor: MogoColors.sageDark,
                    checkboxShape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(6),
                    ),
                    title: Text(
                      MogoDemo.grocery[i].name,
                      style: MogoTypography.label.copyWith(
                        decoration: _checked[i]
                            ? TextDecoration.lineThrough
                            : null,
                      ),
                    ),
                    subtitle: Text(
                      MogoDemo.grocery[i].note,
                      style: MogoTypography.caption,
                    ),
                    secondary: Text(
                      MogoDemo.grocery[i].amount,
                      style: MogoTypography.caption,
                    ),
                    controlAffinity: ListTileControlAffinity.leading,
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
              ),
          const SizedBox(height: 8),
        ],
        if (MogoFeatures.showStoreMode)
          MogoWideButton(
            label: 'Дэлгүүрийн горим эхлүүлэх',
            icon: Icons.shopping_cart_checkout_rounded,
            color: const Color(0xFF2C2824),
            onPressed: () => mogoToast(
              context,
              'Үлдсэн ${total - done} зүйлийг томруулан харуулна.',
            ),
          ),
      ],
    );
  }
}
