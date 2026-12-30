import 'package:flutter/material.dart';

import '../../../core/constants/mogo_copy.dart';
import '../../../core/constants/mogo_features.dart';
import '../../../core/state/mogo_store.dart';
import '../../../core/theme/colors/mogo_palette.dart';
import '../../../core/theme/typography/mogo_typography.dart';
import '../../../shared/widgets/chrome/mogo_chrome.dart';
import '../../../shared/widgets/feedback/mogo_empty_state.dart';

class GroceryScreen extends StatelessWidget {
  const GroceryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final palette = MogoPalette.of(context);
    final store = MogoStoreScope.of(context);
    final items = store.grocery;
    final done = items.where((item) => item.checked).length;
    final total = items.length;
    final groups = <String>[];
    for (final item in items) {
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
            color: palette.coral,
            fontWeight: FontWeight.w800,
          ),
        ),
        Text(
          'Худалдаж авах зүйлс',
          style: MogoTypography.h1.copyWith(color: palette.text),
        ),
        Text(
          MogoCopy.groceryListCaption,
          style: MogoTypography.caption.copyWith(color: palette.textSecondary),
        ),
        const SizedBox(height: 12),
        if (items.isEmpty)
          const MogoEmptyState(
            title: MogoCopy.groceryEmptyTitle,
            message: MogoCopy.groceryEmptyMessage,
            icon: Icons.shopping_basket_outlined,
          )
        else ...[
          MogoSoftCard(
            elevated: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$done / $total бүтээгдэхүүн цуглуулсан',
                  style: MogoTypography.label.copyWith(color: palette.text),
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(99),
                  child: LinearProgressIndicator(
                    minHeight: 8,
                    value: total == 0 ? 0 : done / total,
                    backgroundColor: palette.sand,
                    color: palette.sage,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  done == total
                      ? 'Жагсаалт дууслаа.'
                      : 'Цуглуулалт сайн явж байна, амжилт хүсье!',
                  style: MogoTypography.caption.copyWith(
                    color: palette.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: store.uncheckAllGrocery,
              child: const Text('Дууссаныг арилгах'),
            ),
          ),
          for (final group in groups) ...[
            Text(group, style: MogoTypography.h3.copyWith(color: palette.text)),
            const SizedBox(height: 8),
            for (var i = 0; i < items.length; i++)
              if (items[i].group == group)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: MogoSoftCard(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    child: CheckboxListTile(
                      value: items[i].checked,
                      onChanged: (value) =>
                          store.setGroceryChecked(i, checked: value ?? false),
                      activeColor: palette.sage,
                      checkboxShape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(6),
                      ),
                      title: Text(
                        items[i].name,
                        style: MogoTypography.label.copyWith(
                          color: palette.text,
                          decoration: items[i].checked
                              ? TextDecoration.lineThrough
                              : null,
                        ),
                      ),
                      subtitle: Text(
                        items[i].note,
                        style: MogoTypography.caption.copyWith(
                          color: palette.textSecondary,
                        ),
                      ),
                      secondary: Text(
                        items[i].amount,
                        style: MogoTypography.caption.copyWith(
                          color: palette.textSecondary,
                        ),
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
              color: palette.text,
              foreground: palette.background,
              onPressed: () => mogoToast(
                context,
                'Үлдсэн ${total - done} зүйлийг томруулан харуулна.',
              ),
            ),
        ],
      ],
    );
  }
}
