import 'package:flutter/material.dart';

import '../../../app/navigation/mogo_router.dart';
import '../../../core/theme/colors/mogo_colors.dart';
import '../../../core/theme/colors/mogo_palette.dart';
import '../../../core/theme/radius/mogo_radius.dart';
import '../../../core/theme/shadows/mogo_shadows.dart';
import '../../../core/theme/spacing/mogo_spacing.dart';
import '../../../core/theme/typography/mogo_typography.dart';
import '../media/mogo_photo.dart';

void mogoToast(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

class MogoIconDisc extends StatelessWidget {
  const MogoIconDisc({
    super.key,
    required this.icon,
    this.background,
    this.foreground,
    this.size = 40,
    this.iconSize = 20,
  });

  final IconData icon;
  final Color? background;
  final Color? foreground;
  final double size;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final palette = MogoPalette.of(context);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: background ?? palette.coralSoft,
        shape: BoxShape.circle,
      ),
      child: Icon(icon, size: iconSize, color: foreground ?? palette.coral),
    );
  }
}

class MogoSoftCard extends StatelessWidget {
  const MogoSoftCard({
    super.key,
    required this.child,
    this.color,
    this.padding = const EdgeInsets.all(16),
    this.radius = 20,
    this.onTap,
    this.elevated = false,
  });

  final Widget child;
  final Color? color;
  final EdgeInsets padding;
  final double radius;
  final VoidCallback? onTap;
  final bool elevated;

  @override
  Widget build(BuildContext context) {
    final palette = MogoPalette.of(context);
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(radius),
      side: BorderSide(color: palette.border),
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        boxShadow: elevated ? MogoShadows.cardOf(palette) : const <BoxShadow>[],
      ),
      child: Material(
        color: color ?? palette.card,
        shape: shape,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          customBorder: shape,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

class MogoWideButton extends StatelessWidget {
  const MogoWideButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.color,
    this.foreground,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final Color? color;
  final Color? foreground;

  @override
  Widget build(BuildContext context) {
    final palette = MogoPalette.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: FilledButton(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          backgroundColor:
              color ?? (dark ? MogoColors.terracotta : MogoColors.coral),
          foregroundColor: foreground ?? palette.onAccent,
          disabledBackgroundColor: palette.sand,
          shape: const RoundedRectangleBorder(borderRadius: MogoRadius.cardAll),
          textStyle: MogoTypography.button,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 20),
              const SizedBox(width: 8),
            ],
            Flexible(
              child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
          ],
        ),
      ),
    );
  }
}

class MogoTopBar extends StatelessWidget {
  const MogoTopBar({super.key, this.pill});

  final String? pill;

  @override
  Widget build(BuildContext context) {
    final router = MogoScope.of(context);
    final palette = MogoPalette.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
      child: Row(
        children: [
          MogoIconDisc(
            icon: Icons.soup_kitchen_rounded,
            background: palette.coral,
            foreground: palette.onAccent,
            size: 32,
            iconSize: 18,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Row(
              children: [
                Text(
                  'MOGO',
                  style: MogoTypography.h3.copyWith(
                    fontSize: 18,
                    color: palette.text,
                  ),
                ),
                if (pill != null) ...[
                  const SizedBox(width: 8),
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: palette.coralSoft,
                        borderRadius: MogoRadius.pillAll,
                      ),
                      child: Text(
                        pill!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: MogoTypography.caption.copyWith(
                          color: palette.coral,
                          fontWeight: FontWeight.w700,
                          fontSize: 11,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          IconButton(
            tooltip: 'Хайх',
            style: IconButton.styleFrom(
              minimumSize: const Size(
                MogoSpacing.tapTarget,
                MogoSpacing.tapTarget,
              ),
              fixedSize: const Size(
                MogoSpacing.tapTarget,
                MogoSpacing.tapTarget,
              ),
              tapTargetSize: MaterialTapTargetSize.padded,
            ),
            onPressed: () => router.open(MogoPlace.search, showNav: true),
            icon: const Icon(Icons.search_rounded),
          ),
          Semantics(
            button: true,
            label: 'Профайл',
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: () => router.selectTab(MogoTabIndex.profile),
              child: SizedBox(
                width: MogoSpacing.tapTarget,
                height: MogoSpacing.tapTarget,
                child: Center(
                  child: CircleAvatar(
                    radius: 16,
                    backgroundColor: palette.sand,
                    child: const ClipOval(
                      child: SizedBox(
                        width: 32,
                        height: 32,
                        child: MogoPhoto(url: MogoImages.profile),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class MogoBackBar extends StatelessWidget {
  const MogoBackBar({super.key, required this.title, this.trailing});

  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final palette = MogoPalette.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 4, 8, 4),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Буцах',
            onPressed: () => MogoScope.of(context).pop(),
            icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
          ),
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: MogoTypography.label.copyWith(
                fontWeight: FontWeight.w700,
                color: palette.text,
              ),
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

class MogoScreenScroll extends StatelessWidget {
  const MogoScreenScroll({
    super.key,
    required this.header,
    required this.children,
    this.bottom = 96,
  });

  final Widget header;
  final List<Widget> children;
  final double bottom;

  @override
  Widget build(BuildContext context) {
    final horizontal = MogoSpacing.screenOf(context);
    return SafeArea(
      bottom: false,
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: MogoSpacing.contentMax),
          child: Column(
            children: [
              header,
              Expanded(
                child: ListView(
                  padding: EdgeInsets.fromLTRB(
                    horizontal,
                    4,
                    horizontal,
                    bottom,
                  ),
                  children: children,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class MogoAiButton extends StatelessWidget {
  const MogoAiButton({super.key});

  @override
  Widget build(BuildContext context) {
    final palette = MogoPalette.of(context);
    return Material(
      color: palette.coral,
      elevation: 6,
      shadowColor: palette.shadow,
      borderRadius: MogoRadius.pillAll,
      child: InkWell(
        onTap: () => MogoScope.of(context).open(MogoPlace.assistant),
        borderRadius: MogoRadius.pillAll,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.auto_awesome, color: palette.onAccent, size: 18),
              const SizedBox(width: 8),
              Text(
                'MOGO AI',
                style: MogoTypography.label.copyWith(color: palette.onAccent),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Image addresses exported with the Stitch screens.
abstract final class MogoImages {
  static const String profile =
      'https://lh3.googleusercontent.com/aida-public/AB6AXuDY-pQ9o_K0eqHiVd813q78_qv849sipDJihaICHpGElDncGuFQkQ7aQwcg19ekoqQ-8tQR6h0ZeGkcdsQv9a1jEbL4ztrysh5ftCnZTSjl3kDxH81dl6VoYqPVgrikTfXU0H2uNDa2m3oi3rMyox6KYX9sAWPLgD9MFFEN5C1Aylq3JAdDxg81oZmBfLV6Sva6v2yv_nvJLk-VWh3cLQH6zw5CcE7C2-Hfup6Uia0';
  static const String pasta =
      'https://lh3.googleusercontent.com/aida-public/AB6AXuD2Gb_Vg1GvyUgpwDrk3h8duZB633BVvYzoa6NfadgQEXORhPJxjwgCJ1F0UJyQsmrR96vZnP8txd6_f3iMqSX9ZJWrIx39U6up4R37twQvZqVUwyT2Ic5J4joFxDWyoQLn0XaSZI_bAlHNSeJBTPLAB_-WzTs3PyitnSOfnqy3teavIlPQwRsQtwE6PRA3sOCba5QzdT9gMUDomIzoak1EVzTkeQa5cJLecmUsT84';
  static const String khuushuur =
      'https://lh3.googleusercontent.com/aida-public/AB6AXuCAIxyyfuaVD4GFjzNLFklL9KN-M1AAYr4lF86sCz37qv_mUaBZhM6-KY7xNDvb8-hnuW-bqeihj_onwaP_cR2sYIlxiuXSj3406TqmWuDEZITkWWqplCmTCsxnmEqmIxGokXfahuu5qI1Ei62cpVh67B9ftzHMG91CTUW5gs23NgpxUi1QE3tRVa2vGs6buD7fGol9uDuLj9Sq4cEUdlNQtwtSWmYRjJVMwwKbrtI';
  static const String noodles =
      'https://lh3.googleusercontent.com/aida-public/AB6AXuAiZdanVzyBnz115mfjzRgUv8vyg5M_diFhQKCz9GdCQN_-TH3uGkNbcJw2HK9UKxwNukZmo4osHMPjze_QkGLDQYMHaWlMc7Yr5tBthxoos2lszOV7_lz5JfG6-GmGetZNFZ7x2jaaFIJJ3N1xscHGFVflGAkNv0y-ts2ZDZitc3qCyGw67-KDj4cHsBbJAZDvxyrDHS7Y3En-WUYkTqZGWcMay3bF4I8Ut6ZM2bg';
  static const String avocado =
      'https://lh3.googleusercontent.com/aida-public/AB6AXuASagbLt91bFfGo8nZkGQ0kdEXK1BtZbAvkFqlqZsAz8GErqU9jE39KdLOehfz4D1zrfJ9CMZeTzzAGFql4EUatuiFCTqLrazOR_uCtgiKHA4fn5bmPTdm3x0zw7Q_3O58BgZF5Zlek2oHvhqo-4t6AUDvOLTsVYJaFoAcMFCzkd1S1xqV7cE90R3Uk3L6UaR_AOHUJHVb_RfBQ4aSspV0-5NuBNpr1HG762ipHOP4';
  static const String teriyaki =
      'https://lh3.googleusercontent.com/aida-public/AB6AXuCxKJOA5_YKdLib68fIMQr3YgGJwDgJaASdjT6P038ollZ8oOvbWpuriknFeOIcf3iZuFd23C8EEW2yuYveTJV-CwRvXMjklrf60UsjBu7MY0yhAmpdDWzQqE1nNl14mQdshyi6252eGyE7ffwA2KOrtH0woC7x5ZcEo3KF5TS-aSIre-lD7AM5zFc7l10oMotHlEdCUVW_MG-t-C_gnvxZcu9aIWjoJEbv9r6moqE';
  static const String salmon =
      'https://lh3.googleusercontent.com/aida-public/AB6AXuDPhY1roEOCWiudxVK8notqqux9_eJ5yKpnmwKzp_oADSrHFquexWwrUX7TIUw10JYjygJWgg_HAHzUo1tmKTFu-MxvZQIJfJXtQ4ML7o1HSGdkakK4EgpkhpyITonHue59CoNDyajvZSjPyTmDKn3Xog2h6WQBQmD0BK_6HreXxbIJY1226WGNRnqHT1EBPc0_EnXr8mOBlb0341fz3qZ4XbfrsD9CgXj90GdkY2U';
  static const String buuz =
      'https://lh3.googleusercontent.com/aida-public/AB6AXuCwXiCqfJvpSEQgX8Y14S3bZEaCRoJHfeO_oGcXZoMKM0K0sdZQpbtNmf4Q5b9_n-raD3npOH-IiwmIqTaXfN5FwN8oBdMz5FaBKKTbeUbXGaHwQIfh1Wr_BAPdBlQlyFg-FZouxksFyJ1UoeTIlyUAR3WeekdSnNe6F2UXu61wqALHJ0R3-nyMWFfeAP49zmiDeRNqLV9sgGBV38P-6ZJcrEMp3Sg6YOlTziWyHmc';
  static const String cake =
      'https://lh3.googleusercontent.com/aida-public/AB6AXuBWv82Fpto3CSD_SILjUvfii4ZcHsEfx-3B6qxOCFM9FGR-iziG1UvvmsqdvakWxyGOD168xjTNEy53nB7OvBgSUIlnkHLYnMnPOpk1gfRvj3EK_pyelS-7o8VSup4qw3DjW25D5MgwJfwNhrN6VQfCoHbymUGeplFOyEFhGn5iGLoH3tANBYHvHX9kVaef1kXz9y7JWdYSvueCybFca4HmT4YdD3GwuTBo7Yr_wYs';
  static const String eggs =
      'https://lh3.googleusercontent.com/aida-public/AB6AXuB0z2SCOA0KPfhs5BMZH33Pv0rcQlzHd7Hz2dg9vuxcapdVjJ_a_LQmls89l1FSBHfYMNQNF5rE_d2xvGj9VLKOeb84XL5n2v3RSm80D1hO2c311aIWTluXHoJoLYf9tXd6fPVMIQYx8E7IL2TeSwN0KfMVrYsRcV0pROXI1afJGi6-352EdMmiYLpaGIj8V4uwdwENn3056Vlby2wVzOTKbtsxR9Hm-QP4RAUzwQs';
  static const String soup =
      'https://lh3.googleusercontent.com/aida-public/AB6AXuBsVBaBTaIolWpkznBkbleWG7AOl27NTAX3pqIOaGcvcFjvbETZvyG_6u6ffV_jX_iuQBEU6SR1uN-qSXOnnwq36O38Dj9mPAdisY0sSK2o1EFsa40Og-oVBrK2sY0SWn2dAHVX6MZ4MO3FS_X3XjrCwB4raCDkrzYEQC62Uei7BD3JGKnJKNGExK634Jw3MXfMJdnyGrVubmaw6oVT9Bp3NNp04PrOnznmyqKuJwg';
  static const String garlic =
      'https://lh3.googleusercontent.com/aida-public/AB6AXuBUKAdsgYhFfOOwgbzjdkEk9lpmasGI1vJG3kafmNAVGFgYHL8M7KcY0vDpJvXOlZeHQrjISjl6ceaRbbzEzHwk26f1ISRciqF4UOnuur4i06uH1Nc5KOSFE0GCBS7lJvNdPZxqxz1CqXoX54_qk87UiaoYd_YDmvxC6iPb-87HsARVz4iP5qu1u8XSWnYzcgryww1EDmqjUSty2vGXr1FYhU42r_yXMkMf-D4C9Bg';
  static const String welcome =
      'https://lh3.googleusercontent.com/aida-public/AB6AXuBoNsz7EL0Yge4umo7iOMFLB0yZL_N_PYtvdFQpT6SR-38fFwxlhHU-7YlwDYAeYZdjSR2MtJhMu19MRerJjlU6OOAvMXpPjsxUDOgIauCXZiuH-cNUFBi56YhT3ICfMskpb9XA7hyqNsdnIhF9d-hm4XRns5xEPcg04k7vbvt8tKGLblJEBKg-pjQoiw9wtg8lBbVKM8psMS8opc2wVc4S6FL6YeTQfsBUvI3ssfY';
  static const String premium =
      'https://lh3.googleusercontent.com/aida-public/AB6AXuB31rucXzShik-mjA_OIFG-bdQyfxuGmuhK07MAQtZdyOuk0LB1HgX8fPH6BXK3p_Aa4PoX0pdDb8-_LhgY6vNKYLwyXjz1b3pdwOK9xhlBCqh-S2DJTyMinJ7pjd5k32CU1Wzlr6o--Aeh7jt6G78aa8pt_q-gmynKrsgNMTmGTf5sDPu53ZRlpa0EpKRx7CaEfZdE9-wVl3UP2LHgzO7xVAYUkx4u8wF0Z8ijHUo';
  static const String assistant =
      'https://lh3.googleusercontent.com/aida-public/AB6AXuDQm9nBfpUds6PtnGdc6wPCcrkmnuduZXGkA-bo4ypxis5Wv566kYPqM4XSJGx03j7HOAjdEM_iF1GQ0uG6bsi7jPu6eLeq2zU8d_Blqbiy0evWHcgygvuJdNHhnjmDPUFjS0258Ix7E4WwPzSRPgisR5cBYhk6boKeIMOQbXhyTtl-UYOP7OLm9LUrGiy4pGPUv-kwbsgd0kGmfobpCYPpRZWR-NRn9DHFbZvL57Y';
  static const String pesto =
      'https://lh3.googleusercontent.com/aida-public/AB6AXuA-mF57pFmNZvzawyROyHAzEi2B-rPGHmNTGUGSnQtUm9Z_NwD2ARJ00ePhixshc6aKcHv5isZ7uZcxvpk7cEaSKJAKPitxz2C_TyIKfBUe6w98E_qQWhFthfE3Fw32g7BaLJtrYfNNCUqXdjtYGjAy1Q9YPYp9r4O4xk3yGvX5yaZdbW5VXfGB8cvJzXuJzxiCvCLu0QBXO74RtSe14_Fi9UO6zPpNM60dmQHrWBs';
  static const String seafood =
      'https://lh3.googleusercontent.com/aida-public/AB6AXuDk5xQbIiYmKWltlDswFkiZPR1yK7gtSbUBUzBmucdOjkv6OE5EYW5jea6D7cYDuDbIvS0J9o85okObRprn1YjfGO8DflEfg-gR5Qw1PGDR5YQOS6VO7HgRt4XTAfnZadc280FRJlskFeVRuivWnz6WupngKViA33x37oVYVvT3G_Ciu3gQCh3RbYRsnu8w5l4LzlR8Of1bahPjQeWKFFtP-qcZufMzchch0QuvAJY';
  static const String mushroom =
      'https://lh3.googleusercontent.com/aida-public/AB6AXuChqANTwdoCQ8kIv8SH99IEUPSceAPnYKkzrtUV2zhFIznTt6m-8YjaXOGbSTwMVVj1DfEoMkdZZPzkBzvoBgCG0dq9YGPHQjWgxTvllqLQiaPyR6t6KjaJQxQFmhXdNP8IuhA_yaesS4FKIdprhHMN4fVW7zB23FEpOGXLuY2U4eMkHK3pHLF1vmGKS6hJMCW8s2iFQFny2FXmj9Z-MrLDXrJc1k6A2g3tF7M6rxA';
}
