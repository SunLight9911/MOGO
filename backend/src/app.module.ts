import { Module } from "@nestjs/common";
import { AuthModule } from "./auth/auth.module";
import { FavoritesModule } from "./favorites/favorites.module";
import { GroceryModule } from "./grocery/grocery.module";
import { HealthModule } from "./health/health.module";
import { MealPlansModule } from "./meal-plans/meal-plans.module";
import { PantryModule } from "./pantry/pantry.module";
import { PreferencesModule } from "./preferences/preferences.module";
import { PrismaModule } from "./prisma/prisma.module";
import { RecipesModule } from "./recipes/recipes.module";
import { UsersModule } from "./users/users.module";

@Module({
  imports: [
    PrismaModule,
    HealthModule,
    AuthModule,
    UsersModule,
    RecipesModule,
    FavoritesModule,
    MealPlansModule,
    GroceryModule,
    PantryModule,
    PreferencesModule,
  ],
})
export class AppModule {}
