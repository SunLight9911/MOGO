import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mogo/core/constants/mogo_copy.dart';
import 'package:mogo/core/state/mogo_memory_repository.dart';
import 'package:mogo/core/state/mogo_store.dart';
import 'package:mogo/features/catalog/mogo_demo.dart';
import 'package:mogo/features/catalog/recipe_tile.dart';

void main() {
  testWidgets('a failed heart save shows a snackbar and rolls back', (
    tester,
  ) async {
    final repository = _FailingFavorites();
    final store = await MogoStore.open(
      repository: repository,
      recipes: MogoDemo.recipes,
    );
    addTearDown(store.dispose);

    await tester.pumpWidget(_HeartHarness(store: store));
    await tester.pumpAndSettle();

    expect(store.isFavorite('khuushuur'), isFalse);
    await tester.tap(find.bySemanticsLabel(MogoCopy.addFavorite));
    await tester.pump();

    expect(find.text(favoriteSaveFailedMessage), findsOneWidget);
    expect(store.isFavorite('khuushuur'), isFalse);
    expect(find.bySemanticsLabel(MogoCopy.addFavorite), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('two quick heart taps do not race the saved favorite', (
    tester,
  ) async {
    final repository = _SlowFavorites();
    final store = await MogoStore.open(
      repository: repository,
      recipes: MogoDemo.recipes,
    );
    addTearDown(store.dispose);

    await tester.pumpWidget(_HeartHarness(store: store));
    await tester.pumpAndSettle();

    final heart = find.bySemanticsLabel(MogoCopy.addFavorite);
    await tester.tap(heart);
    await tester.pump();
    await tester.tap(heart);
    await tester.pump();
    repository.release();
    await tester.pump();
    repository.release();
    await tester.pump();
    await tester.pump();

    expect(store.isFavorite('khuushuur'), isFalse);
    expect(repository.saves, 2);
    expect(await repository.loadFavorites(), isNot(contains('khuushuur')));
    expect(find.bySemanticsLabel(MogoCopy.addFavorite), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

class _HeartHarness extends StatelessWidget {
  const _HeartHarness({required this.store});

  final MogoStore store;

  @override
  Widget build(BuildContext context) {
    return MogoStoreScope(
      store: store,
      child: const MaterialApp(
        home: Scaffold(body: RecipeFavoriteButton(recipeId: 'khuushuur')),
      ),
    );
  }
}

class _FailingFavorites extends MogoMemoryRepository {
  @override
  Future<void> saveFavorites(Set<String> ids) async {
    throw StateError('disk');
  }
}

class _SlowFavorites extends MogoMemoryRepository {
  final List<Completer<void>> _gates = <Completer<void>>[];
  int saves = 0;

  void release() {
    _gates.firstWhere((gate) => !gate.isCompleted).complete();
  }

  @override
  Future<void> saveFavorites(Set<String> ids) async {
    saves++;
    final gate = Completer<void>();
    _gates.add(gate);
    await gate.future;
    await super.saveFavorites(ids);
  }
}
