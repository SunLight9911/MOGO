import 'package:flutter_test/flutter_test.dart';
import 'package:mogo/core/api/mogo_api_limits.dart';
import 'package:mogo/core/api/mogo_api_mapping.dart';
import 'package:mogo/core/state/mogo_user_state.dart';

void main() {
  test(
    'pantry, grocery, preferences, and meal plan writes follow OpenAPI limits',
    () {
      expect(
        mogoPantryWriteError(
          MogoPantryItem(id: 'p', name: 'а' * 81, label: 'Урт', detail: '1 ш'),
        ),
        contains('80'),
      );
      expect(
        mogoPantryWriteError(
          const MogoPantryItem(
            id: 'p',
            name: 'гурил',
            label: 'Гурил',
            detail: '500 г · Шүүгээ',
          ),
        ),
        isNull,
      );
      expect(
        mogoGroceryWriteError(
          const MogoGroceryItem(
            id: 'g',
            name: '',
            note: '',
            amount: '1 ш',
            checked: false,
            group: 'Ногоо',
            ingredientName: 'сонгино',
          ),
        ),
        isNotNull,
      );
      expect(
        mogoPreferencesWriteError(MogoPreferences(avoid: <String>['а' * 81])),
        contains('80'),
      );
      expect(
        mogoMealPlanWriteError(
          const MogoMealPlan(
            weekStart: '2026-12-28',
            slots: <MogoMealSlot>[
              MogoMealSlot(
                id: 's',
                date: '2026-12-28',
                meal: 'lunch',
                time: '12:30',
                recipeId: 'bansh',
              ),
            ],
          ),
        ),
        isNotNull,
      );
      expect(
        mogoMealPlanWriteError(
          const MogoMealPlan(
            weekStart: '2026-12-28',
            slots: <MogoMealSlot>[
              MogoMealSlot(
                id: 's',
                date: '2026-12-28',
                meal: 'Өдрийн хоол',
                time: '12:30',
                recipeId: 'bansh',
              ),
            ],
          ),
        ),
        isNull,
      );
    },
  );

  test('pantry amount comes from detail, not from digits in the name', () {
    final flour = pantryWriteBody(
      const MogoPantryItem(
        id: 'p',
        name: 'гурил 200000',
        label: 'Гурил 200000',
        detail: '500 г · Шүүгээ · +7 хоног',
      ),
    );
    expect(flour['amount'], 500);
    expect(flour['unit'], 'г');
    expect(flour['place'], 'Шүүгээ');

    final milk = pantryWriteBody(
      const MogoPantryItem(
        id: 'p',
        name: 'сүү 3,2',
        label: 'Сүү 3,2',
        detail: '1 л · Хөргөгч',
      ),
    );
    expect(milk['amount'], 1);
    expect(milk['unit'], 'л');
  });

  test(
    'write limits cover amount, avoid count, favorites, and auth fields',
    () {
      expect(
        mogoPantryWriteError(
          const MogoPantryItem(
            id: 'p',
            name: 'гурил',
            label: 'Гурил',
            detail: '100001 г · Шүүгээ',
          ),
        ),
        contains('100000'),
      );
      expect(
        mogoPreferencesWriteError(
          MogoPreferences(
            avoid: <String>[for (var i = 0; i < 51; i++) 'орц$i'],
          ),
        ),
        contains('50'),
      );
      expect(mogoFavoriteWriteError('Bansh'), isNotNull);
      expect(mogoFavoriteWriteError('bansh'), isNull);
      expect(mogoEmailWriteError('a@b'), isNull);
      expect(mogoEmailWriteError('ab'), isNotNull);
      expect(mogoRegisterPasswordWriteError('short'), isNotNull);
      expect(mogoRegisterPasswordWriteError('password1'), isNull);
      expect(mogoDisplayNameWriteError('а' * 81), contains('80'));
      expect(mogoLoginPasswordWriteError(''), isNotNull);
    },
  );
}
