import { Injectable } from "@nestjs/common";
import { Prisma } from "../generated/prisma/client";
import { apiException } from "../common/api-error";
import { PrismaService } from "../prisma/prisma.service";
import { presentRecipe, type RecipeBody } from "./recipe.presenter";
import type { ListRecipesQuery } from "./recipes.dto";

export const recipeInclude = {
  ingredients: { orderBy: { position: "asc" as const } },
  steps: { orderBy: { position: "asc" as const } },
  tags: { orderBy: { tag: "asc" as const } },
} satisfies Prisma.RecipeInclude;

type RecipeRow = Prisma.RecipeGetPayload<{ include: typeof recipeInclude }>;

@Injectable()
export class RecipesService {
  constructor(private readonly prisma: PrismaService) {}

  async list(
    query: ListRecipesQuery,
    userId: string | undefined,
  ): Promise<{ items: RecipeBody[]; page: number; limit: number; total: number }> {
    if (query.favorite === true && !userId) {
      throw apiException(401, "unauthorized", "Authentication is required.");
    }
    const page = query.page ?? 1;
    const limit = query.limit ?? 20;
    const where = this.where(query, userId);
    const rows = await this.prisma.recipe.findMany({
      where,
      include: recipeInclude,
      orderBy: { id: "asc" },
    });
    const maxMinutes = query.maxMinutes;
    const filtered =
      maxMinutes === undefined
        ? rows
        : rows.filter((row) => presentRecipe(row, false).minutes <= maxMinutes);
    const pageRows = filtered.slice((page - 1) * limit, page * limit);
    const favorites = await this.favoriteIds(
      userId,
      pageRows.map((row) => row.id),
    );
    return {
      items: pageRows.map((row) =>
        presentRecipe(row, favorites.has(row.id)),
      ),
      page,
      limit,
      total: filtered.length,
    };
  }

  async getOne(recipeId: string, userId: string | undefined): Promise<RecipeBody> {
    if (!/^[a-z][a-z0-9]*$/.test(recipeId) || recipeId.length > 64) {
      throw apiException(400, "validation_error", "Request validation failed.", [
        { field: "recipeId", message: "Must match the catalog id pattern." },
      ]);
    }
    const row = await this.prisma.recipe.findUnique({
      where: { id: recipeId },
      include: recipeInclude,
    });
    if (!row) {
      throw apiException(404, "recipe_not_found", "Recipe was not found.");
    }
    const favorites = await this.favoriteIds(userId, [row.id]);
    return presentRecipe(row, favorites.has(row.id));
  }

  private where(
    query: ListRecipesQuery,
    userId: string | undefined,
  ): Prisma.RecipeWhereInput {
    const and: Prisma.RecipeWhereInput[] = [];
    if (query.q) {
      and.push({
        OR: [
          { title: { contains: query.q, mode: "insensitive" } },
          { blurb: { contains: query.q, mode: "insensitive" } },
          { cuisine: { contains: query.q, mode: "insensitive" } },
          { meal: { contains: query.q, mode: "insensitive" } },
          {
            ingredients: {
              some: {
                OR: [
                  { name: { contains: query.q, mode: "insensitive" } },
                  { label: { contains: query.q, mode: "insensitive" } },
                ],
              },
            },
          },
        ],
      });
    }
    for (const tag of query.tags ?? []) {
      and.push({ tags: { some: { tag } } });
    }
    const names = query.ingredients ?? [];
    if (names.length > 0 && (query.ingredientMatch ?? "any") === "all") {
      for (const name of names) {
        and.push({ ingredients: { some: { name } } });
      }
    } else if (names.length > 0) {
      and.push({ ingredients: { some: { name: { in: names } } } });
    }
    if (query.meal) {
      and.push({ meal: query.meal });
    }
    if (query.cuisine) {
      and.push({ cuisine: query.cuisine });
    }
    if (query.level) {
      and.push({ level: query.level });
    }
    if (query.favorite === true && userId) {
      and.push({ favorites: { some: { userId } } });
    }
    return and.length === 0 ? {} : { AND: and };
  }

  private async favoriteIds(
    userId: string | undefined,
    recipeIds: string[],
  ): Promise<Set<string>> {
    if (!userId || recipeIds.length === 0) {
      return new Set();
    }
    const rows = await this.prisma.favorite.findMany({
      where: { userId, recipeId: { in: recipeIds } },
      select: { recipeId: true },
    });
    return new Set(rows.map((row) => row.recipeId));
  }
}

export type { RecipeRow };
