import 'package:flutter/material.dart';

import '../core/constants/mogo_copy.dart';
import '../core/state/mogo_memory_repository.dart';
import '../core/state/mogo_prefs_repository.dart';
import '../core/state/mogo_repository.dart';
import '../core/state/mogo_store.dart';
import '../core/theme/colors/mogo_colors.dart';
import '../core/theme/theme/mogo_theme.dart';
import '../features/catalog/mogo_recipe_catalog.dart';
import '../features/onboarding/presentation/onboarding_screen.dart';
import 'navigation/mogo_router.dart';
import 'navigation/mogo_shell.dart';

class MogoApp extends StatefulWidget {
  const MogoApp({super.key, this.skipOnboarding = false, this.repository});

  final bool skipOnboarding;

  /// When null, user state is stored with [MogoPrefsRepository] and the
  /// recipe catalog is loaded from [MogoRecipeCatalog]. Tests pass a
  /// [MogoMemoryRepository] to keep a fixture catalog.
  final MogoRepository? repository;

  @override
  State<MogoApp> createState() => _MogoAppState();
}

class _MogoAppState extends State<MogoApp> {
  final MogoRouter _router = MogoRouter();
  MogoStore? _store;
  Object? _loadError;
  late bool _showHome = widget.skipOnboarding;

  @override
  void initState() {
    super.initState();
    _loadStore();
  }

  Future<void> _loadStore() async {
    final repository = widget.repository ?? await MogoPrefsRepository.open();
    final recipes = repository is MogoMemoryRepository
        ? repository.catalog
        : await MogoRecipeCatalog.load();
    try {
      final store = await MogoStore.open(
        repository: repository,
        recipes: recipes,
      );
      if (!mounted) {
        store.dispose();
        return;
      }
      setState(() {
        _store = store;
        _loadError = null;
      });
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() => _loadError = error);
    }
  }

  @override
  void dispose() {
    _store?.dispose();
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = _store;
    if (store == null) {
      return MaterialApp(
        title: MogoCopy.appName,
        debugShowCheckedModeBanner: false,
        theme: MogoTheme.light,
        color: MogoColors.cream,
        home: Scaffold(
          body: Center(
            child: _loadError == null
                ? const CircularProgressIndicator()
                : Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(MogoCopy.loadingFailed),
                      const SizedBox(height: 12),
                      TextButton(
                        onPressed: () {
                          setState(() => _loadError = null);
                          _loadStore();
                        },
                        child: const Text(MogoCopy.retry),
                      ),
                    ],
                  ),
          ),
        ),
      );
    }
    return MogoStoreScope(
      store: store,
      child: MaterialApp(
        title: MogoCopy.appName,
        debugShowCheckedModeBanner: false,
        theme: MogoTheme.light,
        color: MogoColors.cream,
        home: MogoScope(
          router: _router,
          child: _showHome
              ? const MogoShell()
              : OnboardingScreen(
                  onFinished: () => setState(() => _showHome = true),
                ),
        ),
      ),
    );
  }
}
