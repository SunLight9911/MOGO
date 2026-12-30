import 'package:flutter/material.dart';

import '../../../app/navigation/mogo_router.dart';
import '../../../core/api/mogo_auth_controller.dart';
import '../../../core/api/mogo_auth_scope.dart';
import '../../../core/constants/mogo_copy.dart';
import '../../../core/constants/mogo_features.dart';
import '../../../core/state/mogo_store.dart';
import '../../../shared/widgets/buttons/mogo_button.dart';
import '../../../core/theme/colors/mogo_colors.dart';
import '../../../core/theme/colors/mogo_palette.dart';
import '../../../core/theme/radius/mogo_radius.dart';
import '../../../core/theme/typography/mogo_typography.dart';
import '../../../shared/widgets/chrome/mogo_chrome.dart';
import '../../../shared/widgets/media/mogo_photo.dart';
import '../../recipe/recipe_attribution.dart';
import 'recipe_sources_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final router = MogoScope.of(context);
    final store = MogoStoreScope.of(context);
    final savedCount = store.favorites.length;
    final pantryCount = store.pantry.length;
    final missingGrocery = store.grocery.where((item) => !item.checked).length;
    final palette = MogoPalette.of(context);
    final auth = MogoAuthScope.maybeOf(context);
    final sync = MogoSyncScope.maybeOf(context);
    return MogoScreenScroll(
      header: const MogoTopBar(pill: 'Профайл'),
      children: [
        if (sync?.offlineMessage != null) ...[
          MogoSoftCard(
            key: const Key('offline-banner'),
            color: palette.oat,
            child: Text(
              sync!.offlineMessage!,
              style: MogoTypography.caption.copyWith(color: palette.text),
            ),
          ),
          const SizedBox(height: 12),
        ],
        if (sync != null && sync.deadLetterCount > 0) ...[
          MogoSoftCard(
            key: const Key('sync-skipped-banner'),
            color: palette.oat,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  MogoCopy.syncSkippedCount(sync.deadLetterCount),
                  style: MogoTypography.label.copyWith(color: palette.text),
                ),
                const SizedBox(height: 6),
                for (final label in sync.deadLetterLabels.take(3))
                  Text(
                    label,
                    style: MogoTypography.caption.copyWith(
                      color: palette.textSecondary,
                    ),
                  ),
                if (sync.deadLetterCount > 3)
                  Text(
                    MogoCopy.syncSkippedMore(sync.deadLetterCount - 3),
                    key: const Key('sync-skipped-more'),
                    style: MogoTypography.caption.copyWith(
                      color: palette.textSecondary,
                    ),
                  ),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    key: const Key('sync-skipped-dismiss'),
                    style: TextButton.styleFrom(
                      minimumSize: const Size(48, 48),
                      foregroundColor: palette.text,
                    ),
                    onPressed: sync.dismissDeadLetters,
                    child: const Text(MogoCopy.syncSkippedDismiss),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],
        Center(
          child: CircleAvatar(
            radius: 64,
            backgroundColor: palette.sand,
            child: const ClipOval(
              child: SizedBox(
                width: 128,
                height: 128,
                child: MogoPhoto(url: MogoImages.profile),
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Center(
          child: Text(
            MogoFeatures.showFakeProfile
                ? 'Анударь Батбаяр'
                : MogoCopy.profileTitle,
            style: MogoTypography.h2,
          ),
        ),
        if (MogoFeatures.showFakeProfile)
          Center(
            child: Text(
              MogoFeatures.showFakeCookedCount
                  ? '@anudari.b · Гэрийн тогооч · 142 жор туршсан'
                  : '@anudari.b · Гэрийн тогооч',
              textAlign: TextAlign.center,
              style: MogoTypography.caption,
            ),
          ),
        const SizedBox(height: 8),
        Center(
          child: OutlinedButton.icon(
            onPressed: () => router.open(MogoPlace.preferences),
            icon: const Icon(Icons.edit_note_rounded),
            label: const Text('Профайл засах'),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _Stat(value: '$savedCount', label: 'Хадгалсан'),
            ),
            if (MogoFeatures.showFakeProfile) ...[
              const Expanded(
                child: _Stat(value: '35', label: 'Хийсэн хоол'),
              ),
              const Expanded(
                child: _Stat(value: '8', label: 'Цуглуулга'),
              ),
            ],
          ],
        ),
        const SizedBox(height: 14),
        Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () => router.open(MogoPlace.premium),
            borderRadius: MogoRadius.cardAll,
            child: Ink(
              decoration: BoxDecoration(
                borderRadius: MogoRadius.cardAll,
                gradient: const LinearGradient(
                  colors: <Color>[Color(0xFFE77961), Color(0xFF9E412E)],
                ),
              ),
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      'MOGO Премиум тун удахгүй · Дэлгэрэнгүй',
                      style: TextStyle(
                        color: MogoColors.white,
                        fontFamily: 'Nunito Sans',
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                        height: 1.35,
                      ),
                    ),
                  ),
                  const Icon(
                    Icons.arrow_forward_rounded,
                    color: MogoColors.white,
                  ),
                ],
              ),
            ),
          ),
        ),
        if (MogoFeatures.showStreak) ...[
          const SizedBox(height: 16),
          const Text('Энэ сарын тойм', style: MogoTypography.h3),
          const SizedBox(height: 8),
          const MogoSoftCard(
            child: Row(
              children: [
                MogoIconDisc(icon: Icons.local_fire_department_rounded),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('12 өдөр дараалсан', style: MogoTypography.label),
                      Text(
                        'Энэ сард нийт 24 өдөр эрүүл хооллосон',
                        style: MogoTypography.caption,
                      ),
                    ],
                  ),
                ),
                Text('80%', style: MogoTypography.h3),
              ],
            ),
          ),
        ],
        const SizedBox(height: 16),
        const Text('Миний гал тогоо & хооллолт', style: MogoTypography.h3),
        const SizedBox(height: 8),
        _Link(
          icon: Icons.tune_rounded,
          title: 'Хоолны сонголт & хориглох орц',
          subtitle: 'Цавуулаггүй, 20 мин түргэн хоол',
          onTap: () => router.open(MogoPlace.preferences),
        ),
        _Link(
          icon: Icons.favorite_rounded,
          title: 'Миний дуртай жорууд',
          subtitle: '$savedCount хадгалсан жор',
          onTap: () => router.selectTab(MogoTabIndex.discover),
        ),
        _Link(
          icon: Icons.calendar_month_rounded,
          title: 'Долоо хоногийн хоолны төлөвлөгөө',
          subtitle: 'Энэ 7 хоног бүрэн төлөвлөгдсөн',
          onTap: () => router.selectTab(MogoTabIndex.plan),
        ),
        _Link(
          icon: Icons.checklist_rounded,
          title: 'Худалдан авах жагсаалт',
          subtitle: '$missingGrocery дутуу орц байна',
          onTap: () => router.selectTab(MogoTabIndex.grocery),
        ),
        _Link(
          icon: Icons.kitchen_rounded,
          title: 'Миний гал тогооны нөөц',
          subtitle: '$pantryCount бэлэн орц бүртгэлтэй',
          onTap: () => router.open(MogoPlace.pantry, showNav: true),
        ),
        if (auth != null) ...[
          const SizedBox(height: 8),
          const Text(MogoCopy.accountSection, style: MogoTypography.h3),
          const SizedBox(height: 8),
          if (!auth.isLoggedIn)
            _Link(
              key: const Key('profile-login'),
              icon: Icons.login_rounded,
              title: MogoCopy.loginTitle,
              subtitle: MogoCopy.registerTitle,
              onTap: () => router.open(MogoPlace.login),
            )
          else ...[
            _Link(
              icon: Icons.person_outline_rounded,
              title: auth.user?.displayName?.trim().isNotEmpty == true
                  ? auth.user!.displayName!
                  : MogoCopy.signedInAs,
              subtitle: auth.user?.email,
              onTap: () {},
            ),
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: MogoOutlinedButton(
                key: const Key('profile-logout'),
                label: MogoCopy.logoutAction,
                expanded: true,
                onPressed: () async {
                  await auth.logout();
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: MogoOutlinedButton(
                key: const Key('profile-delete'),
                label: MogoCopy.deleteAccountAction,
                expanded: true,
                onPressed: () => _confirmDelete(context, auth, store),
              ),
            ),
          ],
        ],
        const SizedBox(height: 8),
        const Text('Тохиргоо & систем', style: MogoTypography.h3),
        _Link(
          icon: Icons.menu_book_outlined,
          title: mogoSourcesTitle,
          subtitle: 'CC BY-SA орчуулга',
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (context) => const RecipeSourcesScreen(),
              ),
            );
          },
        ),
        if (MogoFeatures.showProfileAccountActions)
          _Link(
            icon: Icons.notifications_none_rounded,
            title: 'Мэдэгдэл тохируулах',
            onTap: () =>
                mogoToast(context, 'Мэдэгдлийн тохиргоо хадгалагдана.'),
          ),
        _Link(
          icon: Icons.language_rounded,
          title: 'Хэлний сонголт',
          subtitle: 'Монгол хэл',
          onTap: () => mogoToast(context, 'Одоогоор монгол хэл идэвхтэй.'),
        ),
        if (MogoFeatures.showProfileAccountActions) ...[
          _Link(
            icon: Icons.shield_outlined,
            title: 'Нууцлал & аюулгүй байдал',
            onTap: () => mogoToast(context, 'Нууцлалын хуудас дараа нээгдэнэ.'),
          ),
          _Link(
            icon: Icons.logout_rounded,
            title: 'Системээс гарах',
            onTap: () => mogoToast(context, 'Зочин горимд үлдлээ.'),
          ),
        ],
        const SizedBox(height: 8),
        Text(
          'MOGO · Монгол гэрийн тогоочдод зориулав',
          textAlign: TextAlign.center,
          style: MogoTypography.caption,
        ),
      ],
    );
  }
}

Future<void> _confirmDelete(
  BuildContext context,
  MogoAuthController auth,
  MogoStore store,
) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) {
      return AlertDialog(
        title: const Text(MogoCopy.deleteAccountTitle),
        content: const Text(MogoCopy.deleteAccountMessage),
        actions: [
          TextButton(
            key: const Key('delete-cancel'),
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text(MogoCopy.cancel),
          ),
          TextButton(
            key: const Key('delete-confirm'),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text(MogoCopy.deleteAccountConfirm),
          ),
        ],
      );
    },
  );
  if (confirmed != true || !context.mounted) {
    return;
  }
  final deleted = await auth.deleteAccount();
  if (!context.mounted) {
    return;
  }
  if (!deleted && context.mounted && auth.message != null) {
    mogoToast(context, auth.message!);
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(value, style: MogoTypography.h2),
        Text(label, style: MogoTypography.caption),
      ],
    );
  }
}

class _Link extends StatelessWidget {
  const _Link({
    super.key,
    required this.icon,
    required this.title,
    required this.onTap,
    this.subtitle,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: MogoSoftCard(
        onTap: onTap,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        child: Row(
          children: [
            MogoIconDisc(icon: icon, size: 36, iconSize: 18),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: MogoTypography.label),
                  if (subtitle != null)
                    Text(subtitle!, style: MogoTypography.caption),
                ],
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              color: MogoPalette.of(context).textMuted,
            ),
          ],
        ),
      ),
    );
  }
}
