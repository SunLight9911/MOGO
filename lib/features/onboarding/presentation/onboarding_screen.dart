import 'package:flutter/material.dart';

import '../../../core/constants/mogo_features.dart';
import '../../../core/theme/colors/mogo_colors.dart';
import '../../../core/theme/colors/mogo_palette.dart';
import '../../../core/theme/radius/mogo_radius.dart';
import '../../../core/theme/typography/mogo_typography.dart';
import '../../../shared/widgets/chrome/mogo_chrome.dart';
import '../../../shared/widgets/media/mogo_photo.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key, required this.onFinished});

  final VoidCallback onFinished;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pages = PageController();
  int _index = 0;

  static const _slides = <(String, String, String)>[
    (
      'Хоол хийхийг илүү хялбар, баяр баясгалантай болгоё.',
      'Өнөөдөр юу хийх вэ гэж толгойгоо гашилгах хэрэггүй. MOGO таны гал тогоог ухаалгаар чиглүүлнэ.',
      MogoImages.welcome,
    ),
    (
      'Гэрт байгаа орцоо бүртгэж, хоолны шинэ санаа олоорой.',
      'Хөргөгч, шүүгээнийхээ нөөцөөр юу хийж болохыг MOGO хэлж өгнө.',
      MogoImages.eggs,
    ),
    (
      '7 хоногийн амттай, эрүүл цэсээ төлөвлөөрэй.',
      'Өглөө, өдөр, оройн хоол нэг дор цэгцтэй харагдана.',
      MogoImages.salmon,
    ),
    (
      'MOGO AI тогоочоос хүссэн үедээ зөвлөгөө аваарай.',
      'Цаг, төсөв, орцоо хэлэхэд тохирох жороо санал болгоно.',
      MogoImages.assistant,
    ),
  ];

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _next() {
    if (_index == _slides.length - 1) {
      widget.onFinished();
      return;
    }
    _pages.nextPage(
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    final slide = _slides[_index];
    final palette = MogoPalette.of(context);
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
          children: [
            Row(
              children: [
                MogoIconDisc(
                  icon: Icons.soup_kitchen_rounded,
                  background: palette.coral,
                  foreground: palette.onAccent,
                  size: 36,
                  iconSize: 18,
                ),
                const SizedBox(width: 8),
                Text(
                  'MOGO',
                  style: MogoTypography.h3.copyWith(color: palette.text),
                ),
                const Spacer(),
                TextButton(
                  onPressed: widget.onFinished,
                  child: const Text('Алгасах'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 230,
              child: PageView.builder(
                controller: _pages,
                itemCount: _slides.length,
                onPageChanged: (value) => setState(() => _index = value),
                itemBuilder: (context, index) {
                  return ClipRRect(
                    borderRadius: MogoRadius.heroAll,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        MogoPhoto(url: _slides[index].$3),
                        const DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: <Color>[
                                Color(0x00000000),
                                Color(0xCC1C1C18),
                              ],
                            ),
                          ),
                        ),
                        Positioned(
                          left: 16,
                          right: 16,
                          bottom: 16,
                          child: Row(
                            children: [
                              Text(
                                index == 0 ? 'ТАВТАЙ МОРИЛ' : 'MOGO',
                                style: MogoTypography.label.copyWith(
                                  color: MogoColors.white,
                                ),
                              ),
                              const Spacer(),
                              Text(
                                '${index + 1} / ${_slides.length}',
                                style: MogoTypography.label.copyWith(
                                  color: MogoColors.white,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 16),
            Text(
              slide.$1,
              style: MogoTypography.h2.copyWith(color: palette.text),
            ),
            const SizedBox(height: 8),
            Text(
              slide.$2,
              style: MogoTypography.body.copyWith(color: palette.textSecondary),
            ),
            if (_index == 0) ...[
              const SizedBox(height: 12),
              const _Point(
                icon: Icons.eco_rounded,
                title: 'Орцын зохицол',
                detail: 'Гэрт байгаа орцоо бүртгэж, хоолны шинэ санаа олох',
                badge: 'Шинэ',
              ),
              const _Point(
                icon: Icons.calendar_month_rounded,
                title: 'Төлөвлөлт',
                detail: '7 хоногийн амттай, эрүүл цэсээ төлөвлөх',
                badge: 'Эрүүл',
              ),
              const _Point(
                icon: Icons.auto_awesome_rounded,
                title: 'MOGO AI',
                detail: 'MOGO AI тогоочоос хүссэн үедээ зөвлөгөө авах',
                badge: 'Үргэлж',
              ),
            ],
            const SizedBox(height: 16),
            MogoWideButton(
              label: _index == _slides.length - 1 ? 'Эхлэх' : 'Эхлэх (Дараах)',
              icon: Icons.arrow_forward_rounded,
              onPressed: _next,
            ),
            if (MogoFeatures.showOnboardingLogin)
              TextButton(
                onPressed: widget.onFinished,
                child: const Text.rich(
                  TextSpan(
                    text: 'Бүртгэлтэй хэрэглэгч үү? ',
                    children: [
                      TextSpan(
                        text: 'Нэвтрэх',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Point extends StatelessWidget {
  const _Point({
    required this.icon,
    required this.title,
    required this.detail,
    required this.badge,
  });

  final IconData icon;
  final String title;
  final String detail;
  final String badge;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: MogoSoftCard(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            MogoIconDisc(icon: icon, size: 36, iconSize: 18),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: MogoTypography.label),
                  Text(detail, style: MogoTypography.caption),
                ],
              ),
            ),
            Text(badge, style: MogoTypography.caption),
          ],
        ),
      ),
    );
  }
}
