import 'package:flutter/material.dart';

import '../../../app/navigation/mogo_router.dart';
import '../../../core/state/mogo_store.dart';
import '../../../core/theme/colors/mogo_palette.dart';
import '../../../core/theme/radius/mogo_radius.dart';
import '../../../core/theme/typography/mogo_typography.dart';
import '../../../shared/widgets/chrome/mogo_chrome.dart';
import '../../../shared/widgets/media/mogo_photo.dart';

class AssistantScreen extends StatefulWidget {
  const AssistantScreen({super.key});

  @override
  State<AssistantScreen> createState() => _AssistantScreenState();
}

class _AssistantScreenState extends State<AssistantScreen> {
  final TextEditingController _input = TextEditingController();
  final List<_Bubble> _extra = <_Bubble>[];

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  void _send(String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) {
      return;
    }
    setState(() {
      _extra.add(_Bubble(trimmed, mine: true));
      _extra.add(
        const _Bubble(
          'За, тэмдэглэлээ. Хөргөгчинд байгаа орц, цаг, төсөвт чинь тааруулсан дараагийн санааг энд харууллаа.',
        ),
      );
      _input.clear();
    });
  }

  String _suggestionId(BuildContext context) {
    final store = MogoStoreScope.of(context);
    return store.tryRecipeById('pasta')?.id ?? store.recipes.first.id;
  }

  @override
  Widget build(BuildContext context) {
    final router = MogoScope.of(context);
    final suggestionId = _suggestionId(context);
    final palette = MogoPalette.of(context);
    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          const MogoBackBar(title: 'MOGO туслах'),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              children: [
                Row(
                  children: [
                    MogoIconDisc(
                      icon: Icons.soup_kitchen_rounded,
                      background: palette.mint,
                      foreground: palette.sage,
                    ),
                    SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'MOGO туслах · Онлайн',
                            style: MogoTypography.label,
                          ),
                          Text(
                            'Хамтдаа амттай зүйл бодъё.',
                            style: MogoTypography.caption,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final chip in const <String>[
                      '20 минутанд хийх хоол',
                      'Хөргөгчинд байгаа орцоор',
                      'Хямд төсөр оройн хоол',
                    ])
                      ActionChip(
                        label: Text(chip),
                        onPressed: () => _send(chip),
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                const _Bubble(
                  'Сайн байна уу, Анударь! Өнөө орой таны хөргөгчинд тахианы цээж мах, 33% цөцгий, пармезан бяслаг байна. 25 минутын дотор бэлэн болох хөнгөн Итали паста хийвэл ямар вэ?',
                ),
                const _Bubble(
                  'Тийм ээ, гоймонтой хялбар хоол хиймээр байна. Гэхдээ хэт тослог биш байвал сайн байна.',
                  mine: true,
                ),
                const _Bubble(
                  'Тэгвэл энэ жор яг тохирно! Цөцгийн тосоо багасгаж, сармис болон бууцайгаар баяжуулсан хөнгөн хувилбарыг бэлтгэлээ.',
                ),
                const SizedBox(height: 8),
                MogoSoftCard(
                  padding: EdgeInsets.zero,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ClipRRect(
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(20),
                        ),
                        child: const SizedBox(
                          height: 160,
                          width: double.infinity,
                          child: MogoPhoto(url: MogoImages.assistant),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '90% орц бэлэн · Итали жор',
                              style: MogoTypography.caption.copyWith(
                                color: palette.sage,
                              ),
                            ),
                            const Text(
                              'Сармис, бууцайтай хөнгөн тахианы паста',
                              style: MogoTypography.h3,
                            ),
                            Text(
                              '20 мин · Хялбар · 480 ккал',
                              style: MogoTypography.caption,
                            ),
                            const SizedBox(height: 8),
                            MogoWideButton(
                              label: 'Жор дэлгэрэнгүй үзэх',
                              onPressed: () => router.open(
                                MogoPlace.recipe,
                                recipeId: suggestionId,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                const _Bubble(
                  'Энэ жорын орцуудыг шууд таны худалдан авах жагсаалтад нэмэх үү, эсвэл шууд хоол хийх алхамт горим руу орох уу?',
                ),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => router.open(
                          MogoPlace.cooking,
                          recipeId: suggestionId,
                        ),
                        child: const Text('Алхамт горим'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: FilledButton(
                        onPressed: () => router.selectTab(MogoTabIndex.grocery),
                        child: const Text('Жагсаалтад'),
                      ),
                    ),
                  ],
                ),
                for (final bubble in _extra) bubble,
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _input,
                    decoration: const InputDecoration(
                      hintText: 'Юу хийхээ хамтдаа бодъё...',
                    ),
                    onSubmitted: _send,
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  tooltip: 'Илгээх',
                  onPressed: () => _send(_input.text),
                  icon: const Icon(Icons.send_rounded),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble(this.text, {this.mine = false});

  final String text;
  final bool mine;

  @override
  Widget build(BuildContext context) {
    final palette = MogoPalette.of(context);
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(12),
        constraints: const BoxConstraints(maxWidth: 320),
        decoration: BoxDecoration(
          color: mine ? palette.coral : palette.card,
          borderRadius: MogoRadius.cardAll,
          border: mine ? null : Border.all(color: palette.border),
        ),
        child: Text(
          text,
          style: MogoTypography.body.copyWith(
            color: mine ? palette.onAccent : palette.text,
          ),
        ),
      ),
    );
  }
}
