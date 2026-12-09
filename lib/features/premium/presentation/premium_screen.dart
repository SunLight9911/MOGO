import 'package:flutter/material.dart';

import '../../../app/navigation/mogo_router.dart';
import '../../../core/theme/colors/mogo_colors.dart';
import '../../../core/theme/radius/mogo_radius.dart';
import '../../../core/theme/typography/mogo_typography.dart';
import '../../../shared/widgets/chrome/mogo_chrome.dart';
import '../../../shared/widgets/media/mogo_photo.dart';

class PremiumScreen extends StatelessWidget {
  const PremiumScreen({super.key});

  @override
  Widget build(BuildContext context) {
    const perks = <(IconData, String, String)>[
      (
        Icons.restaurant_menu_rounded,
        'Хувийн хоолны санал',
        'Цаг, орц, төсөвтөө тохирсон хоол сонгоход тусална.',
      ),
      (
        Icons.calendar_month_rounded,
        '7 хоногийн төлөвлөгөө',
        'Гэр бүлийнхээ долоо хоногийн цэсийг нэг дор төлөвлөнө.',
      ),
      (
        Icons.checklist_rounded,
        'Ухаалаг худалдан авах жагсаалт',
        'Төлөвлөсөн хоолныхоо орцыг жагсаалт болгон нэгтгэнэ.',
      ),
      (
        Icons.timer_rounded,
        'Алхамчилсан хоол хийх горим',
        'Таймертай алхмаар хоолоо бэлтгэнэ.',
      ),
    ];

    return MogoScreenScroll(
      bottom: 28,
      header: const MogoBackBar(title: 'MOGO Premium'),
      children: [
        Center(
          child: Text(
            'MOGO PREMIUM · ТУН УДАХГҮЙ',
            textAlign: TextAlign.center,
            style: MogoTypography.caption.copyWith(
              color: MogoColors.coral,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.8,
            ),
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'Өдөр бүр хоол сонгох, төлөвлөхөд илүү амар.',
          textAlign: TextAlign.center,
          style: MogoTypography.h1,
        ),
        const SizedBox(height: 6),
        Text(
          'MOGO Premium нь таны амт, цаг, гэрт байгаа орцод тохирсон хоолны санаа, төлөвлөгөөг санал болгох зорилготой.',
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
        const Text(
          'Premium-д төлөвлөж буй боломжууд',
          style: MogoTypography.h3,
        ),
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
        const Text('MOGO Premium тун удахгүй', style: MogoTypography.h3),
        const SizedBox(height: 8),
        Text(
          'Premium одоогоор бэлэн болоогүй байна. Боломжууд бэлэн болмогц эндээс мэдэгдэнэ.',
          style: MogoTypography.body.copyWith(color: MogoColors.textSecondary),
        ),
        const SizedBox(height: 14),
        Text(
          '"Хоол хийх нь цаг алдах биш, гэр бүлдээ хайраа илэрхийлэх өдөр тутмын бясалгал юм."',
          textAlign: TextAlign.center,
          style: MogoTypography.body.copyWith(fontStyle: FontStyle.italic),
        ),
        const SizedBox(height: 12),
        MogoWideButton(
          label: 'Ойлголоо',
          onPressed: () => MogoScope.of(context).pop(),
        ),
        const SizedBox(height: 8),
        const Text(
          'Энэ бол прототип хуудас. Төлбөр, захиалга хийгдэхгүй.',
          textAlign: TextAlign.center,
          style: MogoTypography.caption,
        ),
      ],
    );
  }
}
