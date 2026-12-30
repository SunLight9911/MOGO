import 'package:flutter/material.dart';

import '../state/mogo_sync_repository.dart';
import 'mogo_auth_controller.dart';

/// Session for a build that has [MogoApiConfig] enabled.
class MogoAuthScope extends InheritedNotifier<MogoAuthController> {
  const MogoAuthScope({
    required MogoAuthController auth,
    required super.child,
    super.key,
  }) : super(notifier: auth);

  static MogoAuthController? maybeOf(BuildContext context) {
    return context
        .dependOnInheritedWidgetOfExactType<MogoAuthScope>()
        ?.notifier;
  }

  static MogoAuthController of(BuildContext context) {
    final auth = maybeOf(context);
    assert(auth != null, 'MogoAuthScope is missing above this widget.');
    return auth!;
  }
}

/// Sync status for offline banners.
class MogoSyncScope extends InheritedNotifier<MogoSyncRepository> {
  const MogoSyncScope({
    required MogoSyncRepository sync,
    required super.child,
    super.key,
  }) : super(notifier: sync);

  static MogoSyncRepository? maybeOf(BuildContext context) {
    return context
        .dependOnInheritedWidgetOfExactType<MogoSyncScope>()
        ?.notifier;
  }
}
