-- DropIndex
DROP INDEX "GroceryItem_userId_ingredientName_unit_key";

-- CreateIndex
CREATE UNIQUE INDEX "GroceryItem_manual_userId_ingredientName_unit_key" ON "GroceryItem"("userId", "ingredientName", "unit") WHERE (origin = 'manual' AND "ingredientName" IS NOT NULL AND "unit" IS NOT NULL);

-- CreateIndex
CREATE UNIQUE INDEX "GroceryItem_meal_plan_userId_planWeek_ingredientName_unit_key" ON "GroceryItem"("userId", "planWeek", "ingredientName", "unit") WHERE (origin = 'meal-plan');
