import 'package:flutter_test/flutter_test.dart';
import 'package:mogo/core/api/mogo_api_limits.dart';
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
}
