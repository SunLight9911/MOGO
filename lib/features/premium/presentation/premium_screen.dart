import 'package:flutter/material.dart';

import '../../../core/theme/colors/mogo_colors.dart';
import '../../../core/theme/radius/mogo_radius.dart';
import '../../../core/theme/typography/mogo_typography.dart';
import '../../../shared/widgets/chrome/mogo_chrome.dart';
import '../../../shared/widgets/media/mogo_photo.dart';

class PremiumScreen extends StatefulWidget {
  const PremiumScreen({super.key});

  @override
  State<PremiumScreen> createState() => _PremiumScreenState();
}

class _PremiumScreenState extends State<PremiumScreen> {
  bool _yearly = true;

  @override
  Widget build(BuildContext context) {
    const perks = <(IconData, String, String)>[
      (
        Icons.auto_fix_high_rounded,
        'Хязгааргүй AI тогооч',
        'Хөргөгчинд буй орцоор секундын дотор жор зохионо.',
      ),
      (
        Icons.calendar_month_rounded,
        '7 хоногийн ухаалаг төлөвлөгөө',
        'Гэр бүлийн дуршилд нийцсэн авто-цэс.',
      ),
      (
        Icons.shopping_cart_checkout_rounded,
        'Худалдан авалтын автоматжуулалт',
        'Орцыг сагс руу ганц товшилтоор хуулна.',
      ),
      (
        Icons.eco_rounded,
        'Шим тэжээл & калори',
        'Өдрийн зорилгоо алдахгүй хянаарай.',
      ),
      (
        Icons.menu_book_rounded,
        'Мастер тогоочийн жорууд',
        '500+ алхамчилсан онцгой жор.',
      ),
      (
        Icons.diversity_1_rounded,
        'Гэр бүлийн 4 төхөөрөмж',
        'Нэг эрхээр хамтдаа холбогдоно.',
      ),
    ];

    return MogoScreenScroll(
      bottom: 28,
      header: const MogoBackBar(title: 'MOGO Premium'),
      children: [
        Center(
          child: Text(
            'MOGO PREMIUM',
            style: MogoTypography.caption.copyWith(
              color: MogoColors.coral,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.8,
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Өдөр бүр юу хийхээ бодохоо боль.',
          textAlign: TextAlign.center,
          style: MogoTypography.h1,
        ),
        const SizedBox(height: 6),
        Text(
          'Ухаалаг хиймэл оюун ухаан, хувийн тогооч, цаг хэмнэх төлөвлөгөөг нэг дор мэдрээрэй.',
          textAlign: TextAlign.center,
          style: MogoTypography.body.copyWith(color: MogoColors.textSecondary),
        ),
        const SizedBox(height: 14),
        ClipRRect(
          borderRadius: MogoRadius.heroAll,
          child: const SizedBox(
            height: 180,
            width: double.infinity,
            child: MogoPhoto(url: MogoImages.premium),
          ),
        ),
        const SizedBox(height: 16),
        const Text('Танд очих үнэ цэн', style: MogoTypography.h3),
        const SizedBox(height: 8),
        for (final perk in perks)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: MogoSoftCard(
              child: Row(
                children: [
                  MogoIconDisc(icon: perk.$1, size: 36, iconSize: 18),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(perk.$2, style: MogoTypography.label),
                        Text(perk.$3, style: MogoTypography.caption),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        const SizedBox(height: 8),
        const Text('Багцаа сонгох · 7 хоног үнэгүй', style: MogoTypography.h3),
        const SizedBox(height: 8),
        _Plan(
          selected: _yearly,
          kicker: 'ХАМГИЙН АШИГТАЙ · 40% ХЭМНЭЛТ',
          title: 'Жилийн эрх',
          detail: 'Эхний 7 хоног үнэгүй туршина',
          price: '₮119,000',
          note: 'Сард ₮9,900',
          onTap: () => setState(() => _yearly = true),
        ),
        const SizedBox(height: 8),
        _Plan(
          selected: !_yearly,
          kicker: 'УЯН ХАТАН',
          title: 'Сарын эрх',
          detail: 'Хүссэн үедээ цуцлах боломжтой',
          price: '₮19,900',
          note: 'сар бүр',
          onTap: () => setState(() => _yearly = false),
        ),
        const SizedBox(height: 14),
        Text(
          '"Хоол хийх нь цаг алдах биш, гэр бүлдээ хайраа илэрхийлэх өдөр тутмын бясалгал юм."',
          textAlign: TextAlign.center,
          style: MogoTypography.body.copyWith(fontStyle: FontStyle.italic),
        ),
        const SizedBox(height: 12),
        MogoWideButton(
          label: '7 хоног үнэгүй турших',
          icon: Icons.arrow_forward_rounded,
          onPressed: () => mogoToast(
            context,
            _yearly
                ? 'Жилийн эрхээр 7 хоногийн туршилт эхэллээ.'
                : 'Сарын эрхээр 7 хоногийн туршилт эхэллээ.',
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Хүссэн үедээ цуцалж болно. Нууц төлбөргүй.',
          textAlign: TextAlign.center,
          style: MogoTypography.caption,
        ),
      ],
    );
  }
}

class _Plan extends StatelessWidget {
  const _Plan({
    required this.selected,
    required this.kicker,
    required this.title,
    required this.detail,
    required this.price,
    required this.note,
    required this.onTap,
  });

  final bool selected;
  final String kicker;
  final String title;
  final String detail;
  final String price;
  final String note;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return MogoSoftCard(
      onTap: onTap,
      color: selected ? MogoColors.coralSoft : MogoColors.white,
      child: Row(
        children: [
          Icon(
            selected
                ? Icons.radio_button_checked_rounded
                : Icons.radio_button_off_rounded,
            color: MogoColors.coral,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  kicker,
                  style: MogoTypography.caption.copyWith(
                    color: MogoColors.coral,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(title, style: MogoTypography.h3),
                Text(detail, style: MogoTypography.caption),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(price, style: MogoTypography.label),
              Text(note, style: MogoTypography.caption),
            ],
          ),
        ],
      ),
    );
  }
}
