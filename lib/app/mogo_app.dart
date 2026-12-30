import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../core/api/mogo_api_client.dart';
import '../core/api/mogo_api_config.dart';
import '../core/api/mogo_auth_controller.dart';
import '../core/api/mogo_auth_scope.dart';
import '../core/api/mogo_token_store.dart';
import '../core/constants/mogo_copy.dart';
import '../core/state/mogo_memory_repository.dart';
import '../core/state/mogo_namespaced_repository.dart';
import '../core/state/mogo_prefs_repository.dart';
import '../core/state/mogo_repository.dart';
import '../core/state/mogo_store.dart';
import '../core/state/mogo_sync_repository.dart';
import '../core/theme/colors/mogo_palette.dart';
import '../core/theme/spacing/mogo_spacing.dart';
import '../core/theme/theme/mogo_theme.dart';
import '../core/theme/typography/mogo_typography.dart';
import '../features/catalog/mogo_recipe.dart';
import '../features/catalog/mogo_recipe_catalog.dart';
import '../features/onboarding/presentation/onboarding_screen.dart';
import '../shared/widgets/feedback/mogo_error_state.dart';
import '../shared/widgets/feedback/mogo_loading_skeleton.dart';
import 'navigation/mogo_router.dart';
import 'navigation/mogo_shell.dart';

class MogoApp extends StatefulWidget {
  const MogoApp({
    super.key,
    this.skipOnboarding = false,
    this.repository,
    this.catalogLoader,
    this.apiBaseUrl,
    this.httpClient,
    this.tokenStore,
  });

  final bool skipOnboarding;

  /// When null, user state is stored with [MogoPrefsRepository] and the
  /// recipe catalog is loaded from [MogoRecipeCatalog]. Tests pass a
  /// [MogoMemoryRepository] to keep a fixture catalog.
  final MogoRepository? repository;

  /// Optional catalog reader. Production uses [MogoRecipeCatalog.load].
  final Future<List<MogoRecipe>> Function()? catalogLoader;

  /// Overrides `--dart-define=MOGO_API_BASE_URL`. Empty keeps local mode.
  final String? apiBaseUrl;

  /// Test double for the HTTP stack. Production uses the default client.
  final http.Client? httpClient;

  /// Test double for token storage. Production uses secure storage.
  final MogoTokenStore? tokenStore;

  @override
  State<MogoApp> createState() => _MogoAppState();
}

class _MogoAppState extends State<MogoApp> {
  final MogoRouter _router = MogoRouter();
  MogoStore? _store;
  MogoAuthController? _auth;
  MogoSyncRepository? _sync;
  MogoApiClient? _client;
  Object? _loadError;
  late bool _showHome = widget.skipOnboarding;

  @override
  void initState() {
    super.initState();
    _loadStore();
  }

  Future<void> _loadStore() async {
    try {
      final local = widget.repository ?? await MogoPrefsRepository.open();
      final recipes = local is MogoMemoryRepository
          ? local.catalog
          : await (widget.catalogLoader ?? MogoRecipeCatalog.load)();
      final baseUrl = (widget.apiBaseUrl ?? MogoApiConfig.baseUrl).trim();
      MogoRepository repository = local;
      MogoAuthController? auth;
      MogoSyncRepository? sync;
      MogoApiClient? client;
      if (MogoApiConfig.isEnabled(baseUrl)) {
        final tokens = widget.tokenStore ?? MogoSecureTokenStore();
        late final MogoAuthController createdAuth;
        late final MogoSyncRepository createdSync;
        final prefs = await SharedPreferences.getInstance();
        final namespaced = MogoNamespacedRepository(prefs);
        client = MogoApiClient(
          baseUrl: baseUrl,
          tokens: tokens,
          httpClient: widget.httpClient,
          onSessionExpired: () {
            createdAuth.handleSessionExpired();
            createdSync.activateGuest().then((_) => _store?.reload());
          },
        );
        createdAuth = MogoAuthController(
          client: client,
          tokens: tokens,
          prefs: prefs,
          onAccountDeleted: (userId) => createdSync.forgetUser(userId),
        );
        auth = createdAuth;
        createdSync = MogoSyncRepository(
          store: namespaced,
          client: client,
          auth: auth,
          prefs: prefs,
        );
        sync = createdSync;
        createdAuth.addListener(() {
          if (!createdAuth.isLoggedIn) {
            createdSync.activateGuest().then((_) => _store?.reload());
          }
        });
        await auth.restore();
        await namespaced.migrateLegacyData(userId: auth.user?.id);
        if (auth.user == null) {
          await namespaced.seedGuestFrom(local);
        }
        repository = sync;
        if (auth.isLoggedIn && auth.user != null) {
          await sync.syncAfterLogin();
        } else {
          await sync.activateGuest();
        }
      }
      final store = await MogoStore.open(
        repository: repository,
        recipes: recipes,
      );
      if (!mounted) {
        store.dispose();
        sync?.dispose();
        auth?.dispose();
        client?.close();
        return;
      }
      _sync?.dispose();
      _auth?.dispose();
      _client?.close();
      setState(() {
        _store = store;
        _auth = auth;
        _sync = sync;
        _client = client;
        _loadError = null;
        _showHome = widget.skipOnboarding || store.onboardingSeen;
      });
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() => _loadError = error);
    }
  }

  Future<void> _finishOnboarding() async {
    final store = _store;
    if (store != null) {
      try {
        await store.markOnboardingSeen();
      } catch (_) {
        // A failed persist must not trap the cook on onboarding.
      }
    }
    if (!mounted) {
      return;
    }
    setState(() => _showHome = true);
  }

  @override
  void dispose() {
    _store?.dispose();
    _sync?.dispose();
    _auth?.dispose();
    _client?.close();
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
        darkTheme: MogoTheme.dark,
        themeMode: ThemeMode.system,
        home: Scaffold(
          body: SafeArea(
            child: _loadError == null
                ? const _StartupSkeleton()
                : MogoErrorState(
                    title: MogoCopy.loadingFailed,
                    message: MogoCopy.loadingFailedDetail,
                    onRetry: () {
                      setState(() => _loadError = null);
                      _loadStore();
                    },
                  ),
          ),
        ),
      );
    }
    Widget tree = MogoStoreScope(
      store: store,
      child: MaterialApp(
        title: MogoCopy.appName,
        debugShowCheckedModeBanner: false,
        theme: MogoTheme.light,
        darkTheme: MogoTheme.dark,
        themeMode: ThemeMode.system,
        home: MogoScope(
          router: _router,
          child: _showHome
              ? const MogoShell()
              : OnboardingScreen(onFinished: _finishOnboarding),
        ),
      ),
    );
    final sync = _sync;
    final auth = _auth;
    if (sync != null) {
      tree = MogoSyncScope(sync: sync, child: tree);
    }
    if (auth != null) {
      tree = MogoAuthScope(auth: auth, child: tree);
    }
    return tree;
  }
}

class _StartupSkeleton extends StatelessWidget {
  const _StartupSkeleton();

  @override
  Widget build(BuildContext context) {
    final palette = MogoPalette.of(context);
    final pad = MogoSpacing.screenOf(context);
    return Semantics(
      label: MogoCopy.loading,
      child: ListView(
        padding: EdgeInsets.fromLTRB(pad, 16, pad, 24),
        children: [
          Row(
            children: [
              const MogoLoadingSkeleton(width: 32, height: 32, radius: 16),
              const SizedBox(width: 8),
              Text(
                MogoCopy.appName,
                style: MogoTypography.h3.copyWith(color: palette.text),
              ),
            ],
          ),
          const SizedBox(height: 20),
          const MogoLoadingSkeleton(width: 88, height: 16),
          const SizedBox(height: 10),
          const MogoLoadingSkeleton(height: 32),
          const SizedBox(height: 8),
          const MogoLoadingSkeleton(width: 180, height: 32),
          const SizedBox(height: 16),
          const MogoLoadingSkeleton(height: 148, radius: 20),
          const SizedBox(height: 12),
          const MogoLoadingSkeleton(height: 72, radius: 20),
          const SizedBox(height: 20),
          const MogoLoadingSkeleton(height: 220, radius: 20),
        ],
      ),
    );
  }
}
