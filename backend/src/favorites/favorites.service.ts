import { Injectable } from "@nestjs/common";
import { apiException } from "../common/api-error";
import { isPrismaCode } from "../common/prisma-errors";
import { PrismaService } from "../prisma/prisma.service";
import {
  presentRecipe,
  type RecipeBody,
} from "../recipes/recipe.presenter";
import { recipeInclude } from "../recipes/recipes.service";

@Injectable()
export class FavoritesService {
  constructor(private readonly prisma: PrismaService) {}

  async list(
    userId: string,
    page = 1,
    limit = 20,
  ): Promise<{ items: RecipeBody[]; page: number; limit: number; total: number }> {
    const where = { userId };
    const total = await this.prisma.favorite.count({ where });
    const rows = await this.prisma.favorite.findMany({
      where,
      orderBy: { createdAt: "desc" },
      skip: (page - 1) * limit,
      take: limit,
      include: { recipe: { include: recipeInclude } },
    });
    return {
      items: rows.map((row) => presentRecipe(row.recipe, true)),
      page,
      limit,
      total,
    };
  }

  async add(userId: string, recipeId: string): Promise<RecipeBody> {
    await this.requireRecipe(recipeId);
    try {
      await this.prisma.favorite.upsert({
        where: { userId_recipeId: { userId, recipeId } },
        create: { userId, recipeId },
        update: {},
      });
    } catch (error) {
      if (!isPrismaCode(error, "P2002")) {
        throw error;
      }
      await this.prisma.favorite.findUniqueOrThrow({
        where: { userId_recipeId: { userId, recipeId } },
      });
    }
    return this.present(userId, recipeId);
  }

  async remove(userId: string, recipeId: string): Promise<void> {
    await this.requireRecipe(recipeId);
    await this.prisma.favorite.deleteMany({ where: { userId, recipeId } });
  }

  private async requireRecipe(recipeId: string): Promise<void> {
    const recipe = await this.prisma.recipe.findUnique({
      where: { id: recipeId },
      select: { id: true },
    });
    if (!recipe) {
      throw apiException(404, "recipe_not_found", "Recipe was not found.");
    }
  }

  private async present(userId: string, recipeId: string): Promise<RecipeBody> {
    const recipe = await this.prisma.recipe.findUniqueOrThrow({
      where: { id: recipeId },
      include: recipeInclude,
    });
    const favorite = await this.prisma.favorite.findUnique({
      where: { userId_recipeId: { userId, recipeId } },
    });
    return presentRecipe(recipe, favorite !== null);
  }
}
