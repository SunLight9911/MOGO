import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mogo/app/mogo_app.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:mogo/app/navigation/mogo_tab.dart';
import 'package:mogo/features/premium/presentation/premium_screen.dart';
import 'package:mogo/features/profile/presentation/profile_screen.dart';

void main() {
  const premiumTexts = <String>[
    'MOGO ПРЕМИУМ · ТУН УДАХГҮЙ',
    'Өдөр бүр хоол сонгох, төлөвлөхөд илүү амар.',
    'MOGO Премиум нь таны амт, цаг, гэрт байгаа орцод тохирсон хоолны санаа, төлөвлөгөөг санал болгох зорилготой.',
    'Премиумд төлөвлөж буй боломжууд',
    'Хувийн хоолны санал',
    'Цаг, орц, төсөвтөө тохирсон хоол сонгоход тусална.',
    '7 хоногийн төлөвлөгөө',
    'Гэр бүлийнхээ долоо хоногийн цэсийг нэг дор төлөвлөнө.',
    'Ухаалаг худалдан авах жагсаалт',
    'Төлөвлөсөн хоолныхоо орцыг жагсаалт болгон нэгтгэнэ.',
    'Алхамчилсан хоол хийх горим',
    'Таймертай алхмаар хоолоо бэлтгэнэ.',
    'MOGO Премиум тун удахгүй',
    'Премиум одоогоор бэлэн болоогүй байна. Боломжууд бэлэн болмогц эндээс мэдэгдэнэ.',
    '"Хоол хийх нь цаг алдах биш, гэр бүлдээ хайраа илэрхийлэх өдөр тутмын бясалгал юм."',
    'Ойлголоо',
    'Энэ бол прототип хуудас. Төлбөр, захиалга хийгдэхгүй.',
  ];

  const removedClaims = <String>[
    '500+ жор',
    '500+',
    'Хязгааргүй AI тогооч',
    'Хязгааргүй AI туслах',
    'Гэр бүлийн 4 төхөөрөмж',
    '7 хоног үнэгүй',
    'Шим тэжээл & калори',
    '₮119,000',
    '₮19,900',
    '₮9,900',
    'Жилийн эрх',
    'Сарын эрх',
    '7 хоног үнэгүй турших',
    'туршилт эхэллээ',
  ];

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  testWidgets(
    'premium prototype copy drops prices and the CTA pops without a toast',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(const MogoApp(skipOnboarding: true));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(MogoTab.profile.navKey));
      await tester.pumpAndSettle();

      const banner = 'MOGO Премиум тун удахгүй · Дэлгэрэнгүй';
      final profileScroll = find.descendant(
        of: find.byType(ProfileScreen),
        matching: find.byType(Scrollable),
      );
      await tester.scrollUntilVisible(
        find.text(banner),
        300,
        scrollable: profileScroll,
      );
      expect(find.text(banner), findsOneWidget);

      await tester.tap(find.text(banner));
      await tester.pumpAndSettle();

      final premiumScroll = find.descendant(
        of: find.byType(PremiumScreen),
        matching: find.byType(Scrollable),
      );
      expect(find.byKey(MogoTab.profile.navKey), findsNothing);

      for (final text in premiumTexts) {
        await tester.scrollUntilVisible(
          find.text(text),
          280,
          scrollable: premiumScroll,
        );
        expect(find.text(text), findsOneWidget, reason: text);
        for (final claim in removedClaims) {
          expect(find.textContaining(claim), findsNothing, reason: claim);
        }
      }

      await tester.scrollUntilVisible(
        find.text('Ойлголоо'),
        280,
        scrollable: premiumScroll,
      );
      expect(find.byType(SnackBar), findsNothing);

      await tester.tap(find.text('Ойлголоо'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text('Ойлголоо'), findsNothing);
      expect(find.text('MOGO ПРЕМИУМ · ТУН УДАХГҮЙ'), findsNothing);
      expect(
        find.text(
          'Премиум одоогоор бэлэн болоогүй байна. Боломжууд бэлэн болмогц эндээс мэдэгдэнэ.',
        ),
        findsNothing,
      );
      expect(find.text(banner), findsOneWidget);
      expect(find.byType(SnackBar), findsNothing);
      expect(find.byKey(MogoTab.profile.navKey), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
